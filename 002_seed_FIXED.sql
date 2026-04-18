-- ═══════════════════════════════════════════════════════════════
--  002_seed_FIXED.sql — Patriot Protocol demo data
--  Paste into pgAdmin Query Tool and press F5
-- ═══════════════════════════════════════════════════════════════

-- Step 1: Clear existing data
TRUNCATE valuations, anomalies, audit_log, valuation_history, comparables, property_images CASCADE;
DELETE FROM properties;

-- Step 2: Insert 10 Fairfax VA properties
INSERT INTO properties (
    address, city, state, zip, property_type,
    bedrooms, bathrooms, square_footage, year_built,
    condition_score, condition_label, cv_confidence,
    sources, source_count, last_scraped_at,
    needs_review, anomaly_count, latitude, longitude
) VALUES
    ('4210 Roberts Rd','Fairfax','VA','22032','SingleFamily',4,3.0,2150,1988,7.8,'Good',0.82,ARRAY['zillow','redfin','county'],3,now()-interval'1 hour',TRUE,2,38.857,-77.289),
    ('9871 Main St','Fairfax','VA','22031','SingleFamily',3,2.0,1650,1975,5.4,'Average',0.71,ARRAY['zillow','redfin','county'],3,now()-interval'1 hour',FALSE,0,38.850,-77.295),
    ('3302 Cedar Ln','Vienna','VA','22180','SingleFamily',5,3.5,2850,2002,9.1,'Excellent',0.91,ARRAY['zillow','redfin','county','corelogic'],4,now()-interval'1 hour',FALSE,0,38.901,-77.264),
    ('1205 Maple Ave','McLean','VA','22102','SingleFamily',4,4.0,3200,2010,8.6,'Good',0.88,ARRAY['zillow','redfin','county'],3,now()-interval'2 hours',FALSE,0,38.934,-77.184),
    ('7654 Oak Dr','Annandale','VA','22003','SingleFamily',3,2.5,1920,1969,4.2,'Fair',0.67,ARRAY['zillow','county'],2,now()-interval'2 hours',TRUE,3,38.830,-77.197),
    ('2201 Elm Ct','Reston','VA','20190','Condo',3,2.0,1480,1985,6.5,'Average',0.74,ARRAY['zillow','redfin'],2,now()-interval'3 hours',FALSE,0,38.968,-77.341),
    ('5500 Pine Blvd','Burke','VA','22015','SingleFamily',4,2.5,2300,1992,7.2,'Good',0.79,ARRAY['zillow','redfin','county'],3,now()-interval'3 hours',FALSE,0,38.795,-77.270),
    ('8812 Willow Way','Springfield','VA','22150','SingleFamily',3,1.5,1380,1962,3.8,'Fair',0.65,ARRAY['zillow','county'],2,now()-interval'4 hours',TRUE,1,38.789,-77.185),
    ('6601 Birch Rd','Falls Church','VA','22042','SingleFamily',4,3.0,2600,1999,8.1,'Good',0.85,ARRAY['zillow','redfin','county'],3,now()-interval'4 hours',FALSE,0,38.882,-77.171),
    ('1100 Chestnut St','Herndon','VA','20170','SingleFamily',3,2.0,1720,1978,6.8,'Good',0.76,ARRAY['zillow','redfin'],2,now()-interval'5 hours',FALSE,0,38.969,-77.386);


-- Step 3: Valuations — one INSERT per row (no UNION ALL = no type errors)
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',725000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',718000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'appraisal','Fairfax County Assessment',568000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'bpo','Broker Price Opinion',695000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',710000,671000,749000,418.3,2521,0.847 FROM properties WHERE address='4210 Roberts Rd';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',585000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='9871 Main St';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',579000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='9871 Main St';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'appraisal','Fairfax County Assessment',565000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='9871 Main St';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',582000,549000,615000,418.3,2521,0.891 FROM properties WHERE address='9871 Main St';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',975000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='3302 Cedar Ln';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',981000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='3302 Cedar Ln';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'appraisal','Fairfax County Assessment',945000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='3302 Cedar Ln';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',968000,921000,1015000,418.3,2521,0.923 FROM properties WHERE address='3302 Cedar Ln';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',1250000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='1205 Maple Ave';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',1265000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='1205 Maple Ave';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',1242000,1182000,1302000,418.3,2521,0.881 FROM properties WHERE address='1205 Maple Ave';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',615000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='7654 Oak Dr';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'appraisal','Fairfax County Assessment',471000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='7654 Oak Dr';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'bpo','Broker Price Opinion',562000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='7654 Oak Dr';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',580000,541000,619000,418.3,2521,0.712 FROM properties WHERE address='7654 Oak Dr';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',495000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='2201 Elm Ct';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',502000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='2201 Elm Ct';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',498000,464000,532000,418.3,2521,0.856 FROM properties WHERE address='2201 Elm Ct';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',720000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='5500 Pine Blvd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',715000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='5500 Pine Blvd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',718000,682000,754000,418.3,2521,0.872 FROM properties WHERE address='5500 Pine Blvd';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',540000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='8812 Willow Way';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'appraisal','Fairfax County Assessment',512000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='8812 Willow Way';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'bpo','Broker Price Opinion',527000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='8812 Willow Way';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',528000,490000,566000,418.3,2521,0.768 FROM properties WHERE address='8812 Willow Way';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',860000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='6601 Birch Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',855000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='6601 Birch Rd';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',858000,816000,900000,418.3,2521,0.897 FROM properties WHERE address='6601 Birch Rd';

INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'zillow','Zillow Zestimate',560000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='1100 Chestnut St';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'redfin','Redfin Estimate',555000,NULL::NUMERIC,NULL::NUMERIC,418.3,2521,NULL::NUMERIC FROM properties WHERE address='1100 Chestnut St';
INSERT INTO valuations (property_id,source_type,source_name,estimated_value,value_low,value_high,fhfa_hpi,hud_fmr_2br,rf_confidence) SELECT id,'avm','RF Model (Patriot)',558000,521000,595000,418.3,2521,0.841 FROM properties WHERE address='1100 Chestnut St';


-- Step 4: Anomalies — one INSERT per row (no UNION = no type errors)
INSERT INTO anomalies (property_id,flag_type,severity,description,field_name,source_a,value_a,source_b,value_b,pct_difference)
SELECT id,'PRICE_DIVERGENCE','HIGH','Zillow ($725,000) vs Appraisal ($568,000) — 27.6% divergence','estimated_value','zillow',725000,'appraisal',568000,27.6 FROM properties WHERE address='4210 Roberts Rd';

INSERT INTO anomalies (property_id,flag_type,severity,description,field_name,source_a,value_a,source_b,value_b,pct_difference)
SELECT id,'PRICE_DIVERGENCE','HIGH','Zillow ($615,000) vs Appraisal ($471,000) — 30.6% divergence','estimated_value','zillow',615000,'appraisal',471000,30.6 FROM properties WHERE address='7654 Oak Dr';

INSERT INTO anomalies (property_id,flag_type,severity,description,field_name,source_a,value_a,source_b,value_b,pct_difference)
SELECT id,'LOW_CONDITION','HIGH','CV score 4.2/10 (Fair) — property needs repairs','condition_score','cv_model',4.2,NULL,NULL,NULL FROM properties WHERE address='7654 Oak Dr';

INSERT INTO anomalies (property_id,flag_type,severity,description,field_name,source_a,value_a,source_b,value_b,pct_difference)
SELECT id,'LOW_CONDITION','MEDIUM','CV score 3.8/10 (Fair) — recommend inspection','condition_score','cv_model',3.8,NULL,NULL,NULL FROM properties WHERE address='8812 Willow Way';


-- Step 5: Audit log
INSERT INTO audit_log (property_id,event_type,event_source,event_data,success,duration_ms)
SELECT id,'scrape','amara_scraper','{"sources":["zillow","redfin","county"],"records_found":3}'::jsonb,TRUE,4821
FROM properties LIMIT 5;


-- Step 6: Valuation history — 3 runs per property (timeline chart)
INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE-interval'30 days','run_001',710000,705000,560000,680000,695000,658000,732000,0.831,7.6,'Good',2,TRUE FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE-interval'15 days','run_002',718000,712000,565000,688000,703000,665000,741000,0.840,7.7,'Good',2,TRUE FROM properties WHERE address='4210 Roberts Rd';
INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE,'run_003',725000,718000,568000,695000,710000,671000,749000,0.847,7.8,'Good',2,TRUE FROM properties WHERE address='4210 Roberts Rd';

INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE-interval'30 days','run_001',595000,NULL,465000,550000,562000,523000,601000,0.698,4.0,'Fair',3,TRUE FROM properties WHERE address='7654 Oak Dr';
INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE-interval'15 days','run_002',605000,NULL,468000,558000,571000,531000,611000,0.705,4.1,'Fair',3,TRUE FROM properties WHERE address='7654 Oak Dr';
INSERT INTO valuation_history (property_id,snapshot_date,scrape_run_id,zillow_estimate,redfin_estimate,appraisal_value,bpo_value,avm_value,avm_floor,avm_ceiling,rf_confidence,condition_score,condition_label,anomaly_count,needs_review)
SELECT id,CURRENT_DATE,'run_003',615000,NULL,471000,562000,580000,541000,619000,0.712,4.2,'Fair',3,TRUE FROM properties WHERE address='7654 Oak Dr';


-- Step 7: Verify
SELECT total_listings, needs_review_count, total_anomalies FROM dashboard_kpis;
