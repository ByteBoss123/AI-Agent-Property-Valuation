-- ═══════════════════════════════════════════════════════════════
--  Patriot Protocol — PostgreSQL Schema
--  Version: 2.0  |  George Mason University — CEC TechConnect DC
--
--  Amara/Quoc  →  write to these tables via pipeline/db/writer.py
--                 or backend/scripts/load_csv.py
--  Ibraheem    →  REST API reads (backend/src/lib/db.ts)
--  Shoe        →  Dashboard reads (dashboard/src/lib/db.ts)
-- ═══════════════════════════════════════════════════════════════

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ─────────────────────────────────────────────────────────────
--  TABLE 1: properties
-- ─────────────────────────────────────────────────────────────
CREATE TABLE properties (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    address             TEXT NOT NULL,
    city                TEXT,
    state               TEXT,
    zip                 TEXT,
    county              TEXT,
    latitude            NUMERIC(9,6),
    longitude           NUMERIC(9,6),

    property_type       TEXT,
    bedrooms            INT,
    bathrooms           NUMERIC(4,1),
    square_footage      NUMERIC(10,2),
    lot_size            NUMERIC(10,2),
    year_built          INT,

    -- CV pipeline output
    condition_score     NUMERIC(4,2),
    condition_label     TEXT,
    cv_confidence       NUMERIC(4,3),
    cv_images_analyzed  INT DEFAULT 0,

    -- Scraper metadata
    sources             TEXT[],
    source_count        INT DEFAULT 0,
    last_scraped_at     TIMESTAMPTZ,
    scrape_run_id       TEXT,

    -- ML anomaly flags
    needs_review        BOOLEAN DEFAULT FALSE,
    anomaly_count       INT DEFAULT 0,

    created_at          TIMESTAMPTZ DEFAULT now(),
    updated_at          TIMESTAMPTZ DEFAULT now()
);

-- Unique constraint: prevents duplicate rows on re-import
CREATE UNIQUE INDEX idx_properties_address_zip ON properties(address, zip);

CREATE INDEX idx_properties_zip       ON properties(zip);
CREATE INDEX idx_properties_city      ON properties(city);
CREATE INDEX idx_properties_needs_rev ON properties(needs_review);
CREATE INDEX idx_properties_geo       ON properties(latitude, longitude);
CREATE INDEX idx_properties_updated   ON properties(updated_at DESC);

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_properties_updated
    BEFORE UPDATE ON properties
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();


-- ─────────────────────────────────────────────────────────────
--  TABLE 2: valuations
--  One row per source per property.
--  Column names: estimated_value / value_low / value_high
-- ─────────────────────────────────────────────────────────────
CREATE TABLE valuations (
    id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id           UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,

    source_type           TEXT NOT NULL,  -- zillow / redfin / appraisal / bpo / avm / county / corelogic
    source_name           TEXT,

    estimated_value       NUMERIC(14,2),
    value_low             NUMERIC(14,2),  -- floor / confidence low
    value_high            NUMERIC(14,2),  -- ceiling / confidence high
    price_per_sqft        NUMERIC(10,2),

    fhfa_hpi              NUMERIC(8,2),
    fhfa_hpi_yoy          NUMERIC(6,2),
    hud_fmr_2br           NUMERIC(10,2),
    hud_fmr_3br           NUMERIC(10,2),

    rf_confidence         NUMERIC(4,3),
    rf_feature_importance JSONB,

    valuation_date        DATE,
    raw_data              JSONB,
    created_at            TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_valuations_property  ON valuations(property_id);
CREATE INDEX idx_valuations_source    ON valuations(source_type);
CREATE INDEX idx_valuations_prop_date ON valuations(property_id, created_at DESC);


-- ─────────────────────────────────────────────────────────────
--  TABLE 3: anomalies
-- ─────────────────────────────────────────────────────────────
CREATE TABLE anomalies (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id      UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,

    flag_type        TEXT NOT NULL,  -- PRICE_DIVERGENCE / CONDITION_MISMATCH / LOW_CONDITION / DARK_IMAGE / BLURRY_IMAGE
    severity         TEXT NOT NULL,  -- HIGH / MEDIUM / LOW
    description      TEXT,

    field_name       TEXT,
    source_a         TEXT,
    value_a          NUMERIC(14,2),
    source_b         TEXT,
    value_b          NUMERIC(14,2),
    pct_difference   NUMERIC(6,2),

    resolved         BOOLEAN DEFAULT FALSE,
    resolved_by      TEXT,
    resolved_at      TIMESTAMPTZ,
    resolution_notes TEXT,

    created_at       TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_anomalies_property ON anomalies(property_id);
CREATE INDEX idx_anomalies_severity ON anomalies(severity);
CREATE INDEX idx_anomalies_resolved ON anomalies(resolved);
CREATE INDEX idx_anomalies_queue    ON anomalies(resolved, severity, created_at DESC);


-- ─────────────────────────────────────────────────────────────
--  TABLE 4: property_images
-- ─────────────────────────────────────────────────────────────
CREATE TABLE property_images (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id        UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,

    source             TEXT,
    url                TEXT,
    image_type         TEXT,

    cv_analyzed        BOOLEAN DEFAULT FALSE,
    cv_condition_score NUMERIC(4,2),
    cv_condition_label TEXT,
    cv_probs           JSONB,
    cv_embeddings      JSONB,
    cv_flags           JSONB,

    brightness         NUMERIC(6,1),
    sharpness          NUMERIC(10,1),
    is_blurry          BOOLEAN,
    is_dark            BOOLEAN,
    width_px           INT,
    height_px          INT,

    created_at         TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_images_property    ON property_images(property_id);
CREATE INDEX idx_images_cv_analyzed ON property_images(cv_analyzed);


-- ─────────────────────────────────────────────────────────────
--  TABLE 5: comparables
-- ─────────────────────────────────────────────────────────────
CREATE TABLE comparables (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    subject_property_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,

    address             TEXT,
    city                TEXT,
    state               TEXT,
    zip                 TEXT,
    latitude            NUMERIC(9,6),
    longitude           NUMERIC(9,6),
    distance_miles      NUMERIC(6,3),

    sale_price          NUMERIC(14,2),
    sale_date           DATE,
    bedrooms            INT,
    bathrooms           NUMERIC(4,1),
    square_footage      NUMERIC(10,2),
    year_built          INT,
    price_per_sqft      NUMERIC(10,2),
    property_type       TEXT,

    source              TEXT,
    raw_data            JSONB,
    created_at          TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_comps_subject   ON comparables(subject_property_id);
CREATE INDEX idx_comps_sale_date ON comparables(sale_date DESC);
CREATE INDEX idx_comps_geo       ON comparables(latitude, longitude);


-- ─────────────────────────────────────────────────────────────
--  TABLE 6: audit_log
-- ─────────────────────────────────────────────────────────────
CREATE TABLE audit_log (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id   UUID REFERENCES properties(id) ON DELETE SET NULL,

    event_type    TEXT NOT NULL,  -- scrape / ml_score / cv_analyze / anomaly_flag / chatbot_query / analyst_review
    event_source  TEXT,           -- amara_pipeline / rf_model / cv_pipeline / chatbot / analyst
    event_data    JSONB,

    user_id       TEXT,
    session_id    TEXT,

    duration_ms   INT,
    success       BOOLEAN DEFAULT TRUE,
    error_message TEXT,

    created_at    TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_audit_property   ON audit_log(property_id);
CREATE INDEX idx_audit_event_type ON audit_log(event_type);
CREATE INDEX idx_audit_created    ON audit_log(created_at DESC);
CREATE INDEX idx_audit_user       ON audit_log(user_id);


-- ─────────────────────────────────────────────────────────────
--  TABLE 7: valuation_history
--  Snapshot per scrape run — powers the timeline chart
-- ─────────────────────────────────────────────────────────────
CREATE TABLE valuation_history (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id     UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    snapshot_date   DATE NOT NULL DEFAULT CURRENT_DATE,
    scrape_run_id   TEXT,

    zillow_estimate  NUMERIC(14,2),
    redfin_estimate  NUMERIC(14,2),
    appraisal_value  NUMERIC(14,2),
    bpo_value        NUMERIC(14,2),
    avm_value        NUMERIC(14,2),
    avm_floor        NUMERIC(14,2),
    avm_ceiling      NUMERIC(14,2),
    rf_confidence    NUMERIC(4,3),

    condition_score  NUMERIC(4,2),
    condition_label  TEXT,

    anomaly_count    INT DEFAULT 0,
    needs_review     BOOLEAN DEFAULT FALSE,

    created_at       TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_vh_property   ON valuation_history(property_id);
CREATE INDEX idx_vh_date       ON valuation_history(property_id, snapshot_date DESC);
CREATE INDEX idx_vh_scrape_run ON valuation_history(scrape_run_id);


-- ─────────────────────────────────────────────────────────────
--  VIEWS
-- ─────────────────────────────────────────────────────────────

-- Pivots all valuation sources into one row per property
CREATE OR REPLACE VIEW property_valuation_summary AS
SELECT
    p.id,
    p.address,
    p.city,
    p.zip,
    p.property_type,
    p.bedrooms,
    p.bathrooms,
    p.square_footage,
    p.year_built,
    p.condition_score,
    p.condition_label,
    p.cv_confidence,
    p.needs_review,
    p.anomaly_count,
    p.sources,
    p.source_count,
    p.latitude,
    p.longitude,
    p.updated_at,
    MAX(CASE WHEN v.source_type = 'zillow'    THEN v.estimated_value END) AS zillow_estimate,
    MAX(CASE WHEN v.source_type = 'redfin'    THEN v.estimated_value END) AS redfin_estimate,
    MAX(CASE WHEN v.source_type = 'appraisal' THEN v.estimated_value END) AS appraisal_value,
    MAX(CASE WHEN v.source_type = 'bpo'       THEN v.estimated_value END) AS bpo_value,
    MAX(CASE WHEN v.source_type = 'avm'       THEN v.estimated_value END) AS avm_value,
    MAX(CASE WHEN v.source_type = 'avm'       THEN v.value_low       END) AS avm_floor,
    MAX(CASE WHEN v.source_type = 'avm'       THEN v.value_high      END) AS avm_ceiling,
    MAX(CASE WHEN v.source_type = 'avm'       THEN v.rf_confidence   END) AS rf_confidence,
    MAX(v.fhfa_hpi)    AS fhfa_hpi,
    MAX(v.hud_fmr_2br) AS hud_fmr_2br
FROM properties p
LEFT JOIN valuations v ON v.property_id = p.id
GROUP BY p.id;


-- Unresolved HIGH/MEDIUM anomalies — analyst review queue
CREATE OR REPLACE VIEW review_queue AS
SELECT
    p.address,
    p.city,
    p.zip,
    a.id          AS anomaly_id,
    a.flag_type,
    a.severity,
    a.description,
    a.pct_difference,
    a.source_a,
    a.value_a,
    a.source_b,
    a.value_b,
    a.created_at,
    p.id          AS property_id
FROM anomalies a
JOIN properties p ON p.id = a.property_id
WHERE a.resolved = FALSE
  AND a.severity IN ('HIGH', 'MEDIUM')
ORDER BY
    CASE a.severity WHEN 'HIGH' THEN 1 WHEN 'MEDIUM' THEN 2 ELSE 3 END,
    a.created_at DESC;


-- KPI header cards for dashboard
CREATE OR REPLACE VIEW dashboard_kpis AS
SELECT
    COUNT(*)                                     AS total_listings,
    COUNT(*) FILTER (WHERE needs_review)         AS needs_review_count,
    COALESCE(SUM(anomaly_count), 0)              AS total_anomalies,
    ROUND(AVG(condition_score)::NUMERIC, 2)      AS avg_condition_score,
    COUNT(*) FILTER (WHERE condition_score < 4)  AS poor_condition_count,
    COUNT(DISTINCT zip)                          AS zip_codes_covered,
    MAX(last_scraped_at)                         AS last_scrape_time
FROM properties;


-- Historical timeline per property — powers line chart
CREATE OR REPLACE VIEW property_timeline AS
SELECT
    vh.property_id,
    p.address,
    p.city,
    p.zip,
    vh.snapshot_date,
    vh.avm_value,
    vh.avm_floor,
    vh.avm_ceiling,
    vh.zillow_estimate,
    vh.redfin_estimate,
    vh.appraisal_value,
    vh.bpo_value,
    vh.condition_score,
    vh.anomaly_count,
    vh.needs_review
FROM valuation_history vh
JOIN properties p ON p.id = vh.property_id
ORDER BY vh.property_id, vh.snapshot_date;
