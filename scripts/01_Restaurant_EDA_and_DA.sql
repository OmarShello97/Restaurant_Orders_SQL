-- =============================================
-- Restaurant Database Analysis Script
-- Description: Comprehensive analysis of menu items and order patterns
-- Database: restaurant_db
-- =============================================

USE restaurant_db;
GO

-- =============================================
-- SECTION 1: MENU ITEMS EXPLORATION
-- Analyzing the restaurant's menu structure and pricing
-- =============================================

PRINT '=== MENU ITEMS ANALYSIS ===';
GO

-- Total number of items available on the menu
-- Provides a quick count of all menu offerings
SELECT
    COUNT(1) AS Total_Items
FROM dbo.menu_items;
GO

-- Identify the most and least expensive items
-- Helps understand pricing range and potential outliers
SELECT * FROM (
    SELECT
        'Most Expensive Item' AS Price_Category,
        Category,
        Price
    FROM dbo.menu_items
    WHERE price = (SELECT MAX(price) FROM dbo.menu_items)
) AS highest_item_menu

UNION ALL

SELECT * FROM (
    SELECT
        'Least Expensive Item' AS Price_Category,
        Category,
        Price
    FROM dbo.menu_items
    WHERE price = (SELECT MIN(price) FROM dbo.menu_items)
) AS least_item_menu;
GO

-- Category-level statistics
-- Breakdown of items, pricing by category for strategic insights
SELECT
    category,
    COUNT(menu_item_id) AS Number_of_Items,
    MAX(price) AS Highest_Price,
    MIN(price) AS Lowest_Price,
    CAST(ROUND(AVG(price), 2) AS DECIMAL(10,2)) AS Average_Price,
    CAST(ROUND(SUM(price), 2) AS DECIMAL(10,2)) AS Total_Category_Value
FROM dbo.menu_items
GROUP BY category
ORDER BY Average_Price DESC;
GO

-- =============================================
-- SECTION 2: ORDERS EXPLORATION
-- Understanding order patterns and volume
-- =============================================

PRINT '=== ORDERS ANALYSIS ===';
GO

-- Order date range analysis
-- Shows the time span of available data
SELECT
    MIN(order_date) AS Earliest_Order,
    MAX(order_date) AS Latest_Order,
    DATEDIFF(DAY, MIN(order_date), MAX(order_date)) AS Date_Range_Days,
    DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS Date_Range_Months
FROM dbo.order_details;
GO

-- Total orders and items summary
-- Distinguishes between unique orders and total line items
SELECT
    COUNT(DISTINCT order_id) AS Total_Orders,
    COUNT(1) AS Total_Items_Ordered,
    CAST(COUNT(1) * 1.0 / COUNT(DISTINCT order_id) AS DECIMAL(10,2)) AS Avg_Items_Per_Order
FROM dbo.order_details;
GO

-- Orders with the highest number of items (Method 1: Using RANK)
-- Identifies the largest orders - useful for capacity planning
WITH total_items_per_order AS (
    SELECT
        order_id,
        COUNT(item_id) AS number_of_items,
        RANK() OVER(ORDER BY COUNT(item_id) DESC) AS rank
    FROM dbo.order_details
    GROUP BY order_id
)
SELECT
    order_id,
    number_of_items
FROM total_items_per_order
WHERE rank = 1
ORDER BY order_id;
GO

-- Orders with the highest number of items (Method 2: Using subquery)
-- Alternative approach for finding largest orders
WITH total_items_per_order AS (
    SELECT
        order_id,
        COUNT(item_id) AS number_of_items
    FROM dbo.order_details
    GROUP BY order_id
)
SELECT
    order_id,
    number_of_items
FROM total_items_per_order
WHERE number_of_items = (SELECT MAX(number_of_items) FROM total_items_per_order)
ORDER BY order_id;
GO

-- Count of large orders (more than 12 items)
-- Helps identify bulk or party orders
WITH total_items_per_order AS (
    SELECT
        order_id,
        COUNT(item_id) AS number_of_items
    FROM dbo.order_details
    GROUP BY order_id
)
SELECT
    COUNT(1) AS Orders_With_More_Than_12_Items,
    CAST(COUNT(1) * 100.0 / (SELECT COUNT(DISTINCT order_id) FROM dbo.order_details) AS DECIMAL(5,2)) AS Percentage_Of_Total
FROM total_items_per_order
WHERE number_of_items > 12;
GO

-- =============================================
-- SECTION 3: CUSTOMER BEHAVIOR ANALYTICS
-- Understanding ordering patterns and preferences
-- =============================================

PRINT '=== CUSTOMER BEHAVIOR ANALYSIS ===';
GO

-- Most and least ordered categories
-- Shows customer category preferences
SELECT * FROM (
    SELECT TOP 1
        category,
        'Most Ordered' AS category_type,
        COUNT(order_id) AS total_orders,
        CAST(COUNT(order_id) * 100.0 / (SELECT COUNT(*) FROM dbo.order_details WHERE item_id IS NOT NULL) AS DECIMAL(5,2)) AS percentage
    FROM dbo.order_details o
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    WHERE category IS NOT NULL
    GROUP BY category
    ORDER BY total_orders DESC
) AS most_ordered

UNION ALL

SELECT * FROM (
    SELECT TOP 1
        category,
        'Least Ordered' AS category_type,
        COUNT(order_id) AS total_orders,
        CAST(COUNT(order_id) * 100.0 / (SELECT COUNT(*) FROM dbo.order_details WHERE item_id IS NOT NULL) AS DECIMAL(5,2)) AS percentage
    FROM dbo.order_details o
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    WHERE category IS NOT NULL
    GROUP BY category
    ORDER BY total_orders ASC
) AS least_ordered;
GO

-- Most and least ordered items
-- Identifies star performers and underperformers
SELECT * FROM (
    SELECT TOP 1
        'Most Ordered Item' AS item_description,
        o.item_id,
        m.item_name,
        m.category,
        COUNT(o.item_id) AS total_orders,
        SUM(m.price) AS total_revenue
    FROM dbo.order_details o
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    WHERE o.item_id IS NOT NULL
    GROUP BY o.item_id, m.item_name, m.category
    ORDER BY total_orders DESC
) AS most_ordered_items

UNION ALL

SELECT * FROM (
    SELECT TOP 1
        'Least Ordered Item' AS item_description,
        o.item_id,
        m.item_name,
        m.category,
        COUNT(o.item_id) AS total_orders,
        SUM(m.price) AS total_revenue
    FROM dbo.order_details o
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    WHERE o.item_id IS NOT NULL
    GROUP BY o.item_id, m.item_name, m.category
    ORDER BY total_orders ASC
) AS least_ordered_items;
GO

-- Top 10 most popular items with detailed metrics
-- Comprehensive view of best-selling items
SELECT TOP 10
    o.item_id,
    m.item_name,
    m.category,
    m.price AS unit_price,
    COUNT(o.order_id) AS times_ordered,
    SUM(m.price) AS total_revenue,
    CAST(AVG(m.price) AS DECIMAL(10,2)) AS avg_order_value
FROM dbo.order_details o
INNER JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
GROUP BY o.item_id, m.item_name, m.category, m.price
ORDER BY times_ordered DESC, total_revenue DESC;
GO

-- =============================================
-- SECTION 4: REVENUE ANALYSIS
-- Analyzing order values and revenue patterns
-- =============================================

PRINT '=== REVENUE ANALYSIS ===';
GO

-- Top 5 orders by value
-- Identifies highest-value transactions
SELECT TOP 5
    order_id,
    COUNT(item_id) AS items_count,
    SUM(price) AS order_value
FROM dbo.order_details o
LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
GROUP BY order_id
ORDER BY order_value DESC;
GO

-- Detailed breakdown of the highest-value order
-- Shows exactly what was ordered in the top order
WITH order_items_cte AS (
    SELECT
        order_id,
        SUM(price) OVER(PARTITION BY order_id) AS order_value,
        item_id,
        item_name,
        category,
        price
    FROM dbo.order_details o
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
)
SELECT
    order_id,
    order_value,
    item_id,
    item_name,
    category,
    price
FROM order_items_cte
WHERE order_id = (SELECT TOP 1 order_id FROM order_items_cte ORDER BY order_value DESC)
ORDER BY price DESC;
GO

-- Top 5 orders with complete item details
-- Comprehensive view of highest-value orders and their contents
WITH orders_details AS (
    SELECT
        order_id,
        SUM(price) OVER(PARTITION BY order_id) AS order_value,
        item_id,
        item_name,
        category,
        price
    FROM dbo.order_details o 
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
),
ranked_orders_details AS (
    SELECT
        order_id,
        order_value,
        item_id,
        item_name,
        category,
        price,
        DENSE_RANK() OVER(ORDER BY order_value DESC) AS rank
    FROM orders_details
)
SELECT
    order_id,
    order_value,
    item_id,
    item_name,
    category,
    price,
    rank
FROM ranked_orders_details
WHERE rank BETWEEN 1 AND 5
ORDER BY rank, price DESC;
GO

-- =============================================
-- SECTION 5: CATEGORY ANALYSIS BY ORDER
-- Understanding category preferences in high-value orders
-- =============================================

PRINT '=== CATEGORY ANALYSIS ===';
GO

-- Top order by category composition (optimized performance)
-- Shows which categories appear most in the highest-value order
WITH category_summary AS (
    SELECT 
        order_id,
        category,
        COUNT(category) AS num_of_items,
        SUM(price) AS category_spend
    FROM dbo.order_details o 
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    GROUP BY order_id, category
),
order_totals AS (
    SELECT 
        order_id, 
        category, 
        num_of_items, 
        category_spend,
        SUM(category_spend) OVER(PARTITION BY order_id) AS total_order_spend
    FROM category_summary
),
ranked_orders AS (
    SELECT 
        order_id, 
        category, 
        num_of_items,
        category_spend,
        total_order_spend,
        DENSE_RANK() OVER(ORDER BY total_order_spend DESC) AS rank
    FROM order_totals
)
SELECT 
    order_id, 
    category, 
    num_of_items,
    category_spend,
    total_order_spend,
    CAST(category_spend * 100.0 / total_order_spend AS DECIMAL(5,2)) AS category_percentage
FROM ranked_orders
WHERE rank = 1
ORDER BY category_spend DESC;
GO

-- Top 5 orders category breakdown (optimized with GROUP BY)
-- Category composition for the highest-value orders
WITH category_summary AS (
    SELECT 
        order_id,
        category,
        COUNT(category) AS num_of_items,
        SUM(price) AS category_spend
    FROM dbo.order_details o 
    LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
    GROUP BY order_id, category
),
order_totals AS (
    SELECT 
        order_id, 
        category, 
        num_of_items, 
        category_spend,
        SUM(category_spend) OVER(PARTITION BY order_id) AS total_order_spend
    FROM category_summary
),
ranked_orders AS (
    SELECT 
        order_id, 
        category, 
        num_of_items,
        category_spend,
        total_order_spend,
        DENSE_RANK() OVER(ORDER BY total_order_spend DESC) AS rank
    FROM order_totals
)
SELECT 
    order_id, 
    category, 
    num_of_items,
    category_spend,
    total_order_spend,
    rank,
    CAST(category_spend * 100.0 / total_order_spend AS DECIMAL(5,2)) AS category_percentage
FROM ranked_orders
WHERE rank BETWEEN 1 AND 5
ORDER BY rank ASC, category_spend DESC;
GO

-- =============================================
-- SECTION 6: ADDITIONAL INSIGHTS
-- Extra metrics for business intelligence
-- =============================================

PRINT '=== ADDITIONAL INSIGHTS ===';
GO

-- Revenue by category
-- Total and average revenue generated per category
SELECT
    m.category,
    COUNT(o.order_details_id) AS times_ordered,
    SUM(m.price) AS total_revenue,
    CAST(AVG(m.price) AS DECIMAL(10,2)) AS avg_item_price,
    CAST(SUM(m.price) * 100.0 / (SELECT SUM(price) FROM dbo.order_details od LEFT JOIN dbo.menu_items mi ON od.item_id = mi.menu_item_id) AS DECIMAL(5,2)) AS revenue_percentage
FROM dbo.order_details o
LEFT JOIN dbo.menu_items m ON o.item_id = m.menu_item_id
WHERE m.category IS NOT NULL
GROUP BY m.category
ORDER BY total_revenue DESC;
GO

-- Order distribution by day of week
-- Shows which days are busiest
SELECT
    DATENAME(WEEKDAY, order_date) AS day_of_week,
    DATEPART(WEEKDAY, order_date) AS day_number,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(item_id) AS total_items,
    CAST(AVG(CAST(COUNT(item_id) AS FLOAT)) OVER() AS DECIMAL(10,2)) AS avg_items_per_day
FROM dbo.order_details
GROUP BY DATENAME(WEEKDAY, order_date), DATEPART(WEEKDAY, order_date), order_date
ORDER BY day_number;
GO

-- Order size distribution
-- Understanding how many items are typically in an order
WITH order_sizes AS (
    SELECT
        order_id,
        COUNT(item_id) AS items_count
    FROM dbo.order_details
    GROUP BY order_id
),
size_ranges AS (
    SELECT
        CASE 
            WHEN items_count = 1 THEN '1 item'
            WHEN items_count BETWEEN 2 AND 5 THEN '2-5 items'
            WHEN items_count BETWEEN 6 AND 10 THEN '6-10 items'
            WHEN items_count BETWEEN 11 AND 15 THEN '11-15 items'
            ELSE '16+ items'
        END AS order_size_range,
        CASE 
            WHEN items_count = 1 THEN 1
            WHEN items_count BETWEEN 2 AND 5 THEN 2
            WHEN items_count BETWEEN 6 AND 10 THEN 3
            WHEN items_count BETWEEN 11 AND 15 THEN 4
            ELSE 5
        END AS sort_order
    FROM order_sizes
)
SELECT
    order_size_range,
    COUNT(*) AS number_of_orders,
    CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER() AS DECIMAL(5,2)) AS percentage
FROM size_ranges
GROUP BY order_size_range, sort_order
ORDER BY sort_order;
GO

PRINT '=== ANALYSIS COMPLETE ===';
GO