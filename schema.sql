-- =============================================================
-- E-Commerce Sales Analysis — Schema
-- Engine: MySQL 
-- =============================================================

DROP DATABASE IF EXISTS ecommerce_sales;
CREATE DATABASE ecommerce_sales CHARACTER SET utf8mb4;
USE ecommerce_sales;

-- ------------------------------------------------
-- customers: one row per unique customer
-- ------------------------------------------------
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    country     VARCHAR(60) NOT NULL
);

-- ------------------------------------------------
-- products: catalog of items for sale
-- ------------------------------------------------
CREATE TABLE products (
    stock_code  VARCHAR(10) PRIMARY KEY,
    description VARCHAR(120) NOT NULL,
    category    VARCHAR(60) NOT NULL,
    unit_price  DECIMAL(10,2) NOT NULL   -- catalog / list price
);

-- ------------------------------------------------
-- orders: fact table, one row per invoice line item
-- (a single invoice can have many line items, one per product)
-- ------------------------------------------------
CREATE TABLE orders (
    order_line_id INT AUTO_INCREMENT PRIMARY KEY,
    invoice       VARCHAR(15) NOT NULL,   -- invoice numbers starting with 'C' are cancellations/returns
    stock_code    VARCHAR(10) NOT NULL,
    customer_id   INT NOT NULL,
    quantity      INT NOT NULL,           -- negative quantity = returned item
    unit_price    DECIMAL(10,2) NOT NULL, -- actual price charged at sale time
    invoice_date  DATETIME NOT NULL,
    FOREIGN KEY (stock_code) REFERENCES products(stock_code),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- Helpful indexes for the analytical queries in this project
CREATE INDEX idx_orders_customer ON orders (customer_id);
CREATE INDEX idx_orders_product  ON orders (stock_code);
CREATE INDEX idx_orders_date     ON orders (invoice_date);
