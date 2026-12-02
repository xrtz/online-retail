WITH bounds AS (
    SELECT MIN(order_date) AS first_day, MAX(order_date) AS last_day
    FROM retail_sales
),
weekly AS (
    SELECT
        week_start,
        SUM(amount_kopecks) / 100.0 AS revenue_rub,
        COUNT(DISTINCT order_id) AS orders
    FROM retail_sales, bounds
    WHERE week_start >= first_day
      AND DATE(week_start, '+6 days') <= last_day
    GROUP BY week_start
),
comparison AS (
    SELECT
        current_week.*,
        previous_week.revenue_rub AS previous_revenue_rub,
        previous_week.orders AS previous_orders
    FROM weekly AS current_week
    LEFT JOIN weekly AS previous_week
      ON previous_week.week_start = DATE(current_week.week_start, '-7 days')
)
SELECT
    week_start,
    ROUND(revenue_rub, 2) AS revenue_rub,
    orders,
    ROUND(revenue_rub / NULLIF(orders, 0), 2) AS avg_order_rub,
    ROUND(previous_revenue_rub, 2) AS previous_revenue_rub,
    previous_orders,
    ROUND(previous_revenue_rub / NULLIF(previous_orders, 0), 2) AS previous_avg_order_rub,
    ROUND(revenue_rub - previous_revenue_rub, 2) AS revenue_change_rub,
    ROUND(100 * (revenue_rub / NULLIF(previous_revenue_rub, 0) - 1), 2) AS revenue_change_pct,
    ROUND(100.0 * orders / NULLIF(previous_orders, 0) - 100, 2) AS orders_change_pct,
    ROUND(100 * ((revenue_rub / NULLIF(orders, 0))
        / NULLIF(previous_revenue_rub / NULLIF(previous_orders, 0), 0) - 1), 2) AS avg_order_change_pct
FROM comparison
ORDER BY week_start;
