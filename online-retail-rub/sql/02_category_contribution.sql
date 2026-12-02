WITH bounds AS (
    SELECT MIN(order_date) AS first_day, MAX(order_date) AS last_day FROM retail_sales
),
weekly AS (
    SELECT week_start, SUM(amount_kopecks) AS revenue_units
    FROM retail_sales, bounds
    WHERE week_start >= first_day AND DATE(week_start, '+6 days') <= last_day
    GROUP BY week_start
),
largest_drop AS (
    SELECT current_week.week_start AS affected_week, previous_week.week_start AS base_week
    FROM weekly AS current_week
    JOIN weekly AS previous_week
      ON previous_week.week_start = DATE(current_week.week_start, '-7 days')
    WHERE current_week.revenue_units < previous_week.revenue_units
    ORDER BY current_week.revenue_units - previous_week.revenue_units, current_week.week_start
    LIMIT 1
),
category_totals AS (
    SELECT affected_week, base_week, category,
        SUM(CASE WHEN week_start = base_week THEN amount_kopecks ELSE 0 END) AS base_units,
        SUM(CASE WHEN week_start = affected_week THEN amount_kopecks ELSE 0 END) AS affected_units
    FROM retail_sales, largest_drop
    WHERE week_start IN (base_week, affected_week)
    GROUP BY affected_week, base_week, category
)
SELECT affected_week, base_week, category,
    ROUND(base_units / 100.0, 2) AS previous_revenue_rub,
    ROUND(affected_units / 100.0, 2) AS current_revenue_rub,
    ROUND((affected_units - base_units) / 100.0, 2) AS change_rub,
    ROUND(100.0 * (affected_units - base_units)
        / NULLIF(SUM(affected_units - base_units) OVER (), 0), 2) AS share_of_total_change_pct
FROM category_totals
ORDER BY change_rub, category;
