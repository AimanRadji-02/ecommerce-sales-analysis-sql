-- =============================================================
-- LEVEL 1 (Basics) — SELECT / DISTINCT / WHERE / ORDER BY / LIMIT
-- =============================================================
USE ecommerce_sales;

-- 1.1 See everything in the orders table
SELECT * FROM orders;

-- 1.2 Look at only the columns you need (never SELECT * in real reports)
SELECT invoice, stock_code, quantity, unit_price, invoice_date
FROM orders;

-- 1.3 DISTINCT — list every country we ship to, with no duplicates
SELECT DISTINCT country
FROM customers
ORDER BY country;

-- 1.4 DISTINCT on two columns together — every unique (country) that
-- appears in an order, without listing the same country once per row
SELECT DISTINCT c.country
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id;

-- 1.5 WHERE — filter rows: orders placed in the United Kingdom
SELECT o.invoice, o.stock_code, o.quantity, o.invoice_date
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE c.country = 'United Kingdom';

-- 1.6 WHERE with a numeric condition — large single-line orders (qty >= 10)
SELECT invoice, stock_code, quantity, unit_price
FROM orders
WHERE quantity >= 10;

-- 1.7 WHERE with AND/OR — returns (negative quantity) OR very high unit price
SELECT invoice, stock_code, quantity, unit_price
FROM orders
WHERE quantity < 0 OR unit_price > 40;

-- 1.8 WHERE with BETWEEN — orders placed during the 2024 holiday season
SELECT invoice, stock_code, quantity, invoice_date
FROM orders
WHERE invoice_date BETWEEN '2024-11-01' AND '2024-12-31 23:59:59';

-- 1.9 WHERE with LIKE — every product whose name contains "Mug"
SELECT stock_code, description, unit_price
FROM products
WHERE description LIKE '%Mug%';

-- 1.10 ORDER BY — cheapest to most expensive products
SELECT stock_code, description, unit_price
FROM products
ORDER BY unit_price ASC;

-- 1.11 ORDER BY DESC — most recent orders first
SELECT invoice, invoice_date
FROM orders
ORDER BY invoice_date DESC;

-- 1.12 LIMIT — the 10 most recent orders only
SELECT invoice, stock_code, quantity, invoice_date
FROM orders
ORDER BY invoice_date DESC
LIMIT 10;

-- 1.13 Putting it together: the 5 cheapest products, alphabetically
-- among ties, that are NOT in the "Seasonal" category
SELECT stock_code, description, category, unit_price
FROM products
WHERE category <> 'Seasonal'
ORDER BY unit_price ASC, description ASC
LIMIT 5;

-- =============================================================
-- LEVEL 2 (Aggregation) — GROUP BY / COUNT / SUM / AVG / MIN / MAX 
-- =============================================================
USE ecommerce_sales;

-- 2.1 Business Question: "What is the total revenue?"
-- revenue per line = quantity * unit_price. Returns (negative qty) subtract automatically.
SELECT ROUND(SUM(quantity * unit_price), 2) AS total_revenue
FROM orders;

-- 2.2 Business Question: "How many orders (invoice lines) do we have in total?"
SELECT COUNT(*) AS total_order_lines
FROM orders;

-- 2.3 COUNT DISTINCT — how many unique invoices (real "baskets"), not lines
SELECT COUNT(DISTINCT invoice) AS total_invoices
FROM orders;

-- 2.4 GROUP BY — revenue per country
SELECT c.country,
       ROUND(SUM(o.quantity * o.unit_price), 2) AS revenue
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.country
ORDER BY revenue DESC;

-- 2.5 Business Question: "Which country generates the most revenue?"
SELECT c.country,
       ROUND(SUM(o.quantity * o.unit_price), 2) AS revenue
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.country
ORDER BY revenue DESC
LIMIT 1;

-- 2.6 Business Question: "What are the top 10 best-selling products by quantity?"
SELECT p.stock_code,
       p.description,
       SUM(o.quantity) AS total_units_sold
FROM orders o
JOIN products p ON p.stock_code = o.stock_code
WHERE o.quantity > 0                      -- exclude returns from a "best seller" ranking
GROUP BY p.stock_code, p.description
ORDER BY total_units_sold DESC
LIMIT 10;

-- 2.7 Business Question: "Which customers spend the most?" (Top 10)
SELECT o.customer_id,
       c.country,
       ROUND(SUM(o.quantity * o.unit_price), 2) AS total_spent
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY o.customer_id, c.country
ORDER BY total_spent DESC
LIMIT 10;

-- 2.8 AVG — average order value per invoice
SELECT ROUND(AVG(invoice_total), 2) AS avg_invoice_value
FROM (
    SELECT invoice, SUM(quantity * unit_price) AS invoice_total
    FROM orders
    GROUP BY invoice
) AS invoice_totals;

-- 2.9 MIN / MAX — price range of the catalog
SELECT MIN(unit_price) AS cheapest_product,
       MAX(unit_price) AS most_expensive_product,
       ROUND(AVG(unit_price), 2) AS avg_catalog_price
FROM products;

-- 2.10 Business Question: "Which months are the most profitable?"
-- Note: DATE_FORMAT is MySQL syntax. In SQLite, use strftime('%Y-%m', invoice_date) instead.
SELECT DATE_FORMAT(invoice_date, '%Y-%m') AS sales_month,
       ROUND(SUM(quantity * unit_price), 2) AS revenue,
       COUNT(DISTINCT invoice) AS invoice_count
FROM orders
GROUP BY sales_month
ORDER BY revenue DESC;

-- 2.11 Business Question: "Which products sell rarely?" (bottom 10 by units sold)
SELECT p.stock_code,
       p.description,
       COALESCE(SUM(o.quantity), 0) AS total_units_sold
FROM products p
LEFT JOIN orders o ON o.stock_code = p.stock_code AND o.quantity > 0
GROUP BY p.stock_code, p.description
ORDER BY total_units_sold ASC
LIMIT 10;

-- 2.12 GROUP BY with two dimensions — revenue per category per year
SELECT p.category,
       YEAR(o.invoice_date) AS sales_year,
       ROUND(SUM(o.quantity * o.unit_price), 2) AS revenue
FROM orders o
JOIN products p ON p.stock_code = o.stock_code
GROUP BY p.category, sales_year
ORDER BY sales_year, revenue DESC;

-- =============================================================
-- LEVEL 3 — HAVING / CASE WHEN / JOINS
-- =============================================================
USE ecommerce_sales;

-- 3.1 HAVING — countries with more than 20 invoices
-- WHERE filters rows BEFORE grouping. HAVING filters groups AFTER aggregation.
SELECT c.country,
       COUNT(DISTINCT o.invoice) AS invoice_count
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.country
HAVING COUNT(DISTINCT o.invoice) > 20
ORDER BY invoice_count DESC;

-- 3.2 HAVING — customers who have spent more than 1000 in total
SELECT o.customer_id,
       ROUND(SUM(o.quantity * o.unit_price), 2) AS total_spent
FROM orders o
GROUP BY o.customer_id
HAVING total_spent > 1000
ORDER BY total_spent DESC;

-- 3.3 HAVING — products sold in fewer than 5 distinct invoices ("slow movers")
SELECT p.stock_code,
       p.description,
       COUNT(DISTINCT o.invoice) AS invoices_containing_it
FROM products p
JOIN orders o ON o.stock_code = p.stock_code
WHERE o.quantity > 0
GROUP BY p.stock_code, p.description
HAVING invoices_containing_it < 5
ORDER BY invoices_containing_it ASC;

-- 3.4 CASE WHEN — bucket orders into small / medium / large by revenue
SELECT invoice,
       stock_code,
       quantity,
       unit_price,
       ROUND(quantity * unit_price, 2) AS line_revenue,
       CASE
           WHEN quantity * unit_price >= 100 THEN 'Large'
           WHEN quantity * unit_price >= 30  THEN 'Medium'
           ELSE 'Small'
       END AS order_size
FROM orders
WHERE quantity > 0;

-- 3.5 CASE WHEN inside an aggregate — count how many orders fall in each bucket
SELECT
    SUM(CASE WHEN quantity * unit_price >= 100 THEN 1 ELSE 0 END) AS large_orders,
    SUM(CASE WHEN quantity * unit_price >= 30 AND quantity * unit_price < 100 THEN 1 ELSE 0 END) AS medium_orders,
    SUM(CASE WHEN quantity * unit_price < 30 THEN 1 ELSE 0 END) AS small_orders
FROM orders
WHERE quantity > 0;

-- 3.6 CASE WHEN — label customers as domestic vs international
SELECT customer_id,
       country,
       CASE WHEN country = 'United Kingdom' THEN 'Domestic' ELSE 'International' END AS market
FROM customers;

-- 3.7 INNER JOIN — every order line with its product description and category
SELECT o.invoice, o.invoice_date, p.description, p.category, o.quantity, o.unit_price
FROM orders o
INNER JOIN products p ON p.stock_code = o.stock_code;

-- 3.8 INNER JOIN across 3 tables — order + product + customer country in one row
SELECT o.invoice,
       c.country,
       p.description,
       o.quantity,
       ROUND(o.quantity * o.unit_price, 2) AS line_revenue
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN products p  ON p.stock_code  = o.stock_code;

-- 3.9 LEFT JOIN — every product, and how many times it was ordered (0 if never)
-- LEFT JOIN keeps ALL rows from the left table (products), even with no match on the right
SELECT p.stock_code,
       p.description,
       COUNT(o.order_line_id) AS times_ordered
FROM products p
LEFT JOIN orders o ON o.stock_code = p.stock_code
GROUP BY p.stock_code, p.description
ORDER BY times_ordered ASC;

-- 3.10 LEFT JOIN — find products that were NEVER ordered (if any)
SELECT p.stock_code, p.description
FROM products p
LEFT JOIN orders o ON o.stock_code = p.stock_code
WHERE o.order_line_id IS NULL;

-- 3.11 Combining JOIN + CASE + HAVING:
-- revenue by market (Domestic vs International), only markets with revenue > 5000
SELECT
    CASE WHEN c.country = 'United Kingdom' THEN 'Domestic' ELSE 'International' END AS market,
    ROUND(SUM(o.quantity * o.unit_price), 2) AS revenue
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY market
HAVING revenue > 5000
ORDER BY revenue DESC;

-- =============================================================
-- LEVEL 4 — CTE / SUBQUERIES / WINDOW FUNCTIONS
-- =============================================================
USE ecommerce_sales;

-- 4.1 SUBQUERY in WHERE — customers who spent above the average customer spend
SELECT customer_id, total_spent
FROM (
    SELECT customer_id, SUM(quantity * unit_price) AS total_spent
    FROM orders
    GROUP BY customer_id
) AS customer_totals
WHERE total_spent > (
    SELECT AVG(customer_total)
    FROM (
        SELECT SUM(quantity * unit_price) AS customer_total
        FROM orders
        GROUP BY customer_id
    ) AS avg_calc
)
ORDER BY total_spent DESC;

-- 4.2 CTE — same query as above, rewritten with WITH (much more readable)
WITH customer_totals AS (
    SELECT customer_id,
           SUM(quantity * unit_price) AS total_spent
    FROM orders
    GROUP BY customer_id
)
SELECT customer_id, total_spent
FROM customer_totals
WHERE total_spent > (SELECT AVG(total_spent) FROM customer_totals)
ORDER BY total_spent DESC;

-- 4.3 CTE with multiple steps — monthly revenue, then month-over-month change
WITH monthly_revenue AS (
    SELECT DATE_FORMAT(invoice_date, '%Y-%m') AS sales_month,
           SUM(quantity * unit_price) AS revenue
    FROM orders
    GROUP BY sales_month
)
SELECT sales_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(revenue - LAG(revenue) OVER (ORDER BY sales_month), 2) AS change_vs_prev_month
FROM monthly_revenue
ORDER BY sales_month;

-- 4.4 WINDOW FUNCTION — rank products by revenue within each category
SELECT category, stock_code, description, revenue,
       RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
FROM (
    SELECT p.category, p.stock_code, p.description,
           ROUND(SUM(o.quantity * o.unit_price), 2) AS revenue
    FROM orders o
    JOIN products p ON p.stock_code = o.stock_code
    WHERE o.quantity > 0
    GROUP BY p.category, p.stock_code, p.description
) AS product_revenue
ORDER BY category, rank_in_category;

-- 4.5 WINDOW FUNCTION — top 3 products per category only (using the rank above)
WITH product_revenue AS (
    SELECT p.category, p.stock_code, p.description,
           SUM(o.quantity * o.unit_price) AS revenue
    FROM orders o
    JOIN products p ON p.stock_code = o.stock_code
    WHERE o.quantity > 0
    GROUP BY p.category, p.stock_code, p.description
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rnk
    FROM product_revenue
)
SELECT category, stock_code, description, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rnk <= 3
ORDER BY category, revenue DESC;

-- 4.6 WINDOW FUNCTION — running (cumulative) revenue total by month
WITH monthly_revenue AS (
    SELECT DATE_FORMAT(invoice_date, '%Y-%m') AS sales_month,
           SUM(quantity * unit_price) AS revenue
    FROM orders
    GROUP BY sales_month
)
SELECT sales_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY sales_month), 2) AS cumulative_revenue
FROM monthly_revenue
ORDER BY sales_month;

-- 4.7 WINDOW FUNCTION — each customer's rank by total spend (a "leaderboard")
SELECT customer_id,
       country,
       total_spent,
       ROW_NUMBER() OVER (ORDER BY total_spent DESC) AS spend_rank
FROM (
    SELECT o.customer_id, c.country,
           ROUND(SUM(o.quantity * o.unit_price), 2) AS total_spent
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    GROUP BY o.customer_id, c.country
) AS spend
ORDER BY spend_rank
LIMIT 20;

-- 4.8 CORRELATED SUBQUERY — each customer's most recent order date
SELECT c.customer_id,
       c.country,
       (SELECT MAX(o.invoice_date)
        FROM orders o
        WHERE o.customer_id = c.customer_id) AS last_order_date
FROM customers c
ORDER BY last_order_date DESC;

-- 4.9 Business Question, fully solved with a CTE:
-- "Which products sell rarely?" — bottom 5% by units sold, with their category
WITH product_sales AS (
    SELECT p.stock_code, p.description, p.category,
           COALESCE(SUM(o.quantity), 0) AS units_sold
    FROM products p
    LEFT JOIN orders o ON o.stock_code = p.stock_code AND o.quantity > 0
    GROUP BY p.stock_code, p.description, p.category
)
SELECT *
FROM product_sales
ORDER BY units_sold ASC
LIMIT 5;
