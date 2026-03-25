-- Step1 Append all monthly sales tables together

CREATE OR REPLACE TABLE `rfm-analysis-491008.sales.sales2025` AS
SELECT *
FROM `rfm-analysis-491008.sales.sales2025*`;


CREATE OR REPLACE VIEW `rfm-analysis-491008.sales.rfm_metrics` AS
WITH current_date AS (
  SELECT DATE('2026-03-23') AS analysis_date
),
rfm AS (
  SELECT
    CustomerID,
    MAX(OrderDate) AS last_order_date,
    DATE_DIFF((SELECT analysis_date FROM current_date), MAX(OrderDate), DAY) AS recency,
    COUNT(*) AS frequency,
    SUM(OrderValue) AS monetary
  FROM `rfm-analysis-491008.sales.sales2025`
  GROUP BY CustomerID
)
SELECT
  rfm.*,
  ROW_NUMBER() OVER (ORDER BY recency ASC) AS r_rank,
  ROW_NUMBER() OVER (ORDER BY frequency DESC) AS f_rank,
  ROW_NUMBER() OVER (ORDER BY monetary DESC) AS m_rank
FROM rfm;

-- step 3 Assing deciles (10 best 1 worst)
CREATE OR REPLACE VIEW `rfm-analysis-491008.sales.rfm_score`
AS
SELECT *,
NTILE(10) OVER(order by r_rank DESC) as r_score,
NTILE(10) OVER(order by f_rank DESC) as f_score,
NTILE(10) OVER(order by m_rank DESC) as m_score
from `rfm-analysis-491008.sales.rfm_metrics`;
-- STEP 4: total score
CREATE OR REPLACE VIEW `rfm-analysis-491008.sales.rfm_total_score` AS
SELECT
  CustomerID,
  recency,
  monetary,
  frequency,
  r_score,
  f_score,
  m_score,
  (r_score + f_score + m_score) AS rfm_total_score
FROM `rfm-analysis-491008.sales.rfm_score`;

-- STEP 5: BI-ready RFM segments table
CREATE OR REPLACE TABLE `rfm-analysis-491008.sales.rfm_segments_final` AS
SELECT 
  CustomerID,
  recency,
  frequency,
  monetary,
  r_score,
  f_score,
  m_score,
  rfm_total_score,
  CASE
    WHEN rfm_total_score >= 28 THEN 'Champions' -- 28-30
    WHEN rfm_total_score >= 24 THEN 'Loyal VIPs'
    WHEN rfm_total_score >= 20 THEN 'Potential Loyalists'
    WHEN rfm_total_score >= 16 THEN 'Promising'
    WHEN rfm_total_score >= 12 THEN 'Engaged'
    WHEN rfm_total_score >= 8 THEN 'Requires Attention'
    WHEN rfm_total_score >= 4 THEN 'At Risk'
    ELSE 'Lost/Inactive'
  END AS rfm_segment
FROM `rfm-analysis-491008.sales.rfm_total_score`;




