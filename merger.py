"""
ml/merger.py
Patriot Protocol — Amara & Quoc
Merges all 7 source outputs into a single unified DataFrame.
Deduplicates by address + ZIP, cross-validates prices, flags anomalies.
"""
import pandas as pd
import numpy as np
from loguru import logger
from utils.helpers import normalize_address


PRICE_COLS = ["zillow_estimate", "redfin_estimate", "appraisal_value", "avm_value"]
SCALAR_COLS = ["address", "city", "state", "zip_code", "latitude", "longitude",
               "bedrooms", "bathrooms", "sqft", "year_built", "property_type"]


def merge_all(raw: dict, fhfa: dict, hud: dict) -> pd.DataFrame:
    """
    Main entry point.
    raw   = {source_name: [list of property dicts]}
    fhfa  = {"fhfa_hpi": ..., "fhfa_hpi_yoy": ...}
    hud   = {"hud_fmr_2br": ..., "hud_fmr_3br": ...}
    Returns a clean merged DataFrame ready for ML scoring and DB write.
    """
    # Flatten all source records into one list
    all_rows = [r for recs in raw.values() for r in recs if r.get("address")]
    df = pd.DataFrame(all_rows)

    if df.empty:
        logger.warning("Merger: no records to merge")
        return pd.DataFrame()

    # Normalize addresses for matching
    df["addr_norm"] = df["address"].fillna("").apply(normalize_address)
    df["zip_clean"] = df["zip_code"].fillna("").astype(str).str[:5]
    df["group_key"] = df["zip_clean"] + "||" + df["addr_norm"]

    # Merge records that refer to the same property
    merged_rows = []
    for key, group in df.groupby("group_key"):
        row = {}
        # Scalar fields: first non-null value wins
        for col in SCALAR_COLS:
            if col in group.columns:
                vals = group[col].dropna()
                row[col] = vals.iloc[0] if not vals.empty else None
        # Price fields: keep all available values separately
        for col in PRICE_COLS + ["avm_floor", "avm_ceiling", "lot_size"]:
            if col in group.columns:
                vals = group[col].dropna()
                row[col] = vals.iloc[0] if not vals.empty else None
        row["sources"]      = list(group["source"].dropna().unique())
        row["source_count"] = len(row["sources"])
        merged_rows.append(row)

    merged = pd.DataFrame(merged_rows)

    # Broadcast market-level features to every row
    merged["fhfa_hpi"]     = fhfa.get("fhfa_hpi",     418.3)
    merged["fhfa_hpi_yoy"] = fhfa.get("fhfa_hpi_yoy", 4.8)
    merged["hud_fmr_2br"]  = hud.get("hud_fmr_2br",   2521)
    merged["hud_fmr_3br"]  = hud.get("hud_fmr_3br",   3307)

    # Cross-validate price sources → anomaly flags
    anom = merged.apply(_detect_anomalies, axis=1)
    merged = pd.concat([merged, anom], axis=1)

    logger.info(f"Merger: {len(all_rows)} raw → {len(merged)} unique | "
                f"needs_review={merged['needs_review'].sum()}")
    return merged


def _detect_anomalies(row: pd.Series) -> pd.Series:
    """Flag rows where price sources disagree by more than 20%."""
    prices = {
        k: row[k] for k in PRICE_COLS
        if k in row.index and pd.notna(row.get(k)) and row.get(k) and float(row[k]) > 0
    }
    flags = []
    if len(prices) >= 2:
        vals    = list(prices.values())
        pct_gap = (max(vals) - min(vals)) / min(vals)
        if pct_gap > 0.20:
            src_str = ", ".join(f"{k}=${v:,.0f}" for k, v in prices.items())
            flags.append(f"PRICE_DIVERGENCE {pct_gap*100:.1f}% — {src_str}")
    return pd.Series({
        "anomaly_flags": " | ".join(flags),
        "anomaly_count": len(flags),
        "needs_review":  len(flags) > 0,
    })
