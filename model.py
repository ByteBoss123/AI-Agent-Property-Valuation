"""
ml/model.py
Patriot Protocol — Amara & Quoc
Random Forest AVM: train, predict value/floor/ceiling, cross-validate anomalies.
"""
import numpy as np
import pandas as pd
import joblib
from pathlib import Path
from loguru import logger

from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_absolute_error, r2_score
from sklearn.impute import SimpleImputer

MODEL_PATH = Path("ml/avm_model.joblib")

FEATURE_COLS = [
    "sqft", "bedrooms", "bathrooms",
    "age", "age_sq", "bath_per_bed", "sqft_per_room",
    "prop_type_enc", "zip_rank",
    "fhfa_hpi", "hud_fmr_2br",
    "zillow_ppsf", "redfin_ppsf",
]

ZIP_RANK = {
    "22102": 9, "22180": 8, "22042": 7, "22032": 6,
    "22015": 5, "22031": 5, "22003": 4, "20170": 4,
    "22150": 3, "20190": 3, "20191": 3,
}

TYPE_MAP = {
    "SingleFamily":                  0,
    "Single Family Residential":     0,
    "Townhouse":                     1,
    "Condo":                         2,
    "Condo/Co-op":                   2,
}


# ── Feature engineering ───────────────────────────────────────

def engineer_features(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["age"]           = 2024 - df["year_built"].fillna(1985)
    df["age_sq"]        = df["age"] ** 2
    df["bath_per_bed"]  = (
        df["bathrooms"].fillna(2) / df["bedrooms"].fillna(3).replace(0, 1)
    )
    df["sqft_per_room"] = df["sqft"].fillna(1800) / (
        df["bedrooms"].fillna(3) + df["bathrooms"].fillna(2)
    ).replace(0, 1)
    df["prop_type_enc"] = (
        df.get("property_type", pd.Series(dtype=str)).map(TYPE_MAP).fillna(0)
    )
    df["zip_rank"]     = (
        df["zip_code"].astype(str).str.zfill(5).map(ZIP_RANK).fillna(5)
    )
    df["zillow_ppsf"]  = (
        df.get("zillow_estimate", pd.Series(dtype=float)) / df["sqft"].replace(0, 1)
    )
    df["redfin_ppsf"]  = (
        df.get("redfin_estimate", pd.Series(dtype=float)) / df["sqft"].replace(0, 1)
    )
    df["fhfa_hpi"]     = df.get("fhfa_hpi",    pd.Series(dtype=float)).fillna(418.3)
    df["hud_fmr_2br"]  = df.get("hud_fmr_2br", pd.Series(dtype=float)).fillna(2521)
    return df


# ── Training data generator ───────────────────────────────────

def make_training_data(n: int = 600, seed: int = 42) -> pd.DataFrame:
    """Generate realistic synthetic training data for Fairfax VA area."""
    rng = np.random.default_rng(seed)
    zip_profiles = [
        ("22032", 720000), ("22031", 635000), ("22180", 895000),
        ("22102", 1150000), ("22003", 648000), ("20190", 520000),
        ("22015", 710000), ("22150", 545000), ("22042", 820000), ("20170", 570000),
    ]
    rows = []
    for _ in range(n):
        zp, base = zip_profiles[rng.integers(0, len(zip_profiles))]
        sqft  = int(np.clip(rng.normal(2000, 500), 800, 5000))
        beds  = int(rng.integers(2, 6))
        baths = float(rng.choice([1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0]))
        yr    = int(rng.integers(1955, 2023))
        cond  = rng.uniform(4, 10)
        price = int(
            base
            * (sqft / 2000) ** 0.65
            * (1 - min(0.25, (2024 - yr) * 0.003))
            * (0.85 + (cond - 5) * 0.03)
            * rng.normal(1.0, 0.05)
        )
        price = max(200000, min(3000000, price))
        rows.append({
            "zip_code":        zp,
            "sqft":            sqft,
            "bedrooms":        beds,
            "bathrooms":       baths,
            "year_built":      yr,
            "property_type":   "SingleFamily",
            "zillow_estimate": int(price * rng.normal(1.02, 0.04)),
            "redfin_estimate": int(price * rng.normal(0.99, 0.03)),
            "appraisal_value": int(price * rng.normal(0.97, 0.05)),
            "fhfa_hpi":        418.3,
            "hud_fmr_2br":     2521,
            "sale_price":      price,
        })
    return pd.DataFrame(rows)


# ── Train ─────────────────────────────────────────────────────

def train(df_train: pd.DataFrame = None) -> tuple:
    """
    Train RF + GBM ensemble AVM.
    If df_train is None, generates synthetic Fairfax VA training data.
    Returns (rf, gbm, imputer, feature_list).
    """
    if df_train is None:
        logger.info("No training data supplied — generating synthetic Fairfax VA data")
        df_train = make_training_data(600)

    df    = engineer_features(df_train.dropna(subset=["sale_price"]))
    avail = [c for c in FEATURE_COLS if c in df.columns]
    X     = df[avail]
    y     = df["sale_price"]

    imp = SimpleImputer(strategy="median")
    Xi  = pd.DataFrame(imp.fit_transform(X), columns=avail)
    Xtr, Xte, ytr, yte = train_test_split(Xi, y, test_size=0.2, random_state=42)

    rf = RandomForestRegressor(
        n_estimators=400, max_depth=20, min_samples_leaf=2,
        n_jobs=-1, random_state=42, oob_score=True,
    )
    rf.fit(Xtr, ytr)

    gbm = GradientBoostingRegressor(
        n_estimators=200, learning_rate=0.05,
        max_depth=5, subsample=0.8, random_state=42,
    )
    gbm.fit(Xtr, ytr)

    yp  = 0.6 * rf.predict(Xte) + 0.4 * gbm.predict(Xte)
    mae = mean_absolute_error(yte, yp)
    r2  = r2_score(yte, yp)
    logger.info(f"AVM trained | MAE=${mae:,.0f} | R²={r2:.4f} | OOB={rf.oob_score_:.4f}")

    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump({"rf": rf, "gbm": gbm, "imputer": imp, "features": avail}, MODEL_PATH)
    logger.info(f"Model saved → {MODEL_PATH}")
    return rf, gbm, imp, avail


def load() -> tuple:
    """Load trained model from disk."""
    if not MODEL_PATH.exists():
        raise FileNotFoundError(f"No model at {MODEL_PATH} — run train() first")
    p = joblib.load(MODEL_PATH)
    return p["rf"], p["gbm"], p["imputer"], p["features"]


# ── Predict ───────────────────────────────────────────────────

def predict(listing: dict, rf, gbm, imp, features: list) -> dict:
    """
    Predict AVM value + 80% confidence interval (floor/ceiling).
    Uses all individual RF tree predictions to build the interval.
    """
    df  = engineer_features(pd.DataFrame([listing]))
    X   = df.reindex(columns=features, fill_value=0)
    Xi  = pd.DataFrame(imp.transform(X), columns=features)

    rf_val  = float(rf.predict(Xi)[0])
    gbm_val = float(gbm.predict(Xi)[0])
    value   = 0.6 * rf_val + 0.4 * gbm_val

    # Use .values to suppress sklearn feature-name warning on individual trees
    Xi_np = Xi.values
    trees = np.array([t.predict(Xi_np)[0] for t in rf.estimators_])
    floor = float(np.percentile(trees, 10))
    ceil  = float(np.percentile(trees, 90))
    conf  = max(0.0, min(1.0, 1 - trees.std() / value))

    return {
        "avm_value":     round(value),
        "avm_floor":     round(floor),
        "avm_ceiling":   round(ceil),
        "rf_confidence": round(conf, 3),
    }


def score_dataframe(df: pd.DataFrame, rf, gbm, imp, features: list) -> pd.DataFrame:
    """Score every row in a DataFrame. Adds avm_* columns and ML anomaly flags."""
    avm_rows = []
    for _, row in df.iterrows():
        try:
            pred = predict(row.to_dict(), rf, gbm, imp, features)
            avm  = pred["avm_value"]
            flags = []
            for fld, lbl, thr in [
                ("zillow_estimate", "Zillow",    0.20),
                ("redfin_estimate", "Redfin",    0.20),
                ("appraisal_value", "Appraisal", 0.15),
            ]:
                src = row.get(fld)
                if pd.notna(src) and src and float(src) > 0:
                    pct = abs(avm - src) / max(avm, src)
                    if pct > thr:
                        flags.append(f"{lbl} ${src:,.0f} ({pct * 100:.1f}% diff)")
            pred["ml_anomaly_flags"] = " | ".join(flags)
            pred["ml_anomaly_count"] = len(flags)
            pred["needs_review"]     = len(flags) > 0
        except Exception as e:
            logger.warning(f"Score failed for row: {e}")
            pred = {
                "avm_value": None, "avm_floor": None,
                "avm_ceiling": None, "rf_confidence": None,
                "ml_anomaly_flags": "", "ml_anomaly_count": 0,
                "needs_review": False,
            }
        avm_rows.append(pred)

    avm_df = pd.DataFrame(avm_rows).reset_index(drop=True)
    base   = df.reset_index(drop=True)
    overlap = [col for col in avm_df.columns if col in base.columns]
    base = base.drop(columns=overlap)
    return pd.concat([base, avm_df], axis=1)
