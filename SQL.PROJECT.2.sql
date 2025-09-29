/*
Supply Chain Finance Management - Clean SQL Script
Author: Pranjali Nalawade
Purpose: Full SQL project including database creation, dimension & fact tables,
sample data, UDFs, stored procedures, triggers, analytical queries, and pivot.
Instructions: Paste in SQL Server Management Studio (SSMS) and execute.
*/

--------------------------------------------
-- 0. Database setup
--------------------------------------------
IF DB_ID('SupplyChainFinanceManagement') IS NOT NULL
BEGIN
    PRINT 'Dropping existing database for clean setup...';
    ALTER DATABASE SupplyChainFinanceManagement SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SupplyChainFinanceManagement;
END;
GO

CREATE DATABASE SupplyChainFinanceManagement;
GO
USE SupplyChainFinanceManagement;
GO

--------------------------------------------
-- 1. Dimension tables
--------------------------------------------
CREATE TABLE dim_customer (
    customer_id      INT IDENTITY(1,1) PRIMARY KEY,
    customer_code    VARCHAR(50) NOT NULL UNIQUE,
    customer_name    VARCHAR(200),
    channel          VARCHAR(50),
    market           VARCHAR(50),
    contact_email    VARCHAR(150),
    created_date     DATE DEFAULT GETDATE()
);
GO

CREATE TABLE dim_product (
    product_id       INT IDENTITY(1,1) PRIMARY KEY,
    product_code     VARCHAR(50) NOT NULL UNIQUE,
    product_name     VARCHAR(200),
    variant          VARCHAR(100),
    category         VARCHAR(100),
    uom              VARCHAR(20)
);
GO

--------------------------------------------
-- 2. Fact / Transactional tables
--------------------------------------------
CREATE TABLE fact_sales_monthly (
    sales_id         INT IDENTITY(1,1) PRIMARY KEY,
    transaction_date DATE NOT NULL,
    fiscal_year      VARCHAR(20) NOT NULL,
    fiscal_month     INT NOT NULL,
    product_id       INT NOT NULL,
    customer_id      INT NOT NULL,
    quantity_sold    INT NOT NULL,
    gross_price      DECIMAL(12,2) NOT NULL,
    market           VARCHAR(50),
    channel          VARCHAR(50),
    gross_price_total AS (quantity_sold * gross_price) PERSISTED,
    CONSTRAINT FK_sales_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    CONSTRAINT FK_sales_customer FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id)
);
GO

CREATE TABLE fact_gross_price (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    fiscal_year      VARCHAR(20),
    gross_price      DECIMAL(12,2),
    effective_from   DATE,
    effective_to     DATE,
    CONSTRAINT FK_gross_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

CREATE TABLE fact_pre_invoice_deductions (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    fiscal_year      VARCHAR(20),
    pre_invoice_amount DECIMAL(12,2),
    CONSTRAINT FK_preinv_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

CREATE TABLE fact_post_invoice_deductions (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    fiscal_year      VARCHAR(20),
    post_invoice_amount DECIMAL(12,2),
    CONSTRAINT FK_postinv_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

CREATE TABLE fact_manufacturing_cost (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    fiscal_year      VARCHAR(20),
    manufacturing_cost DECIMAL(12,2),
    freight_cost     DECIMAL(12,2),
    other_cost       DECIMAL(12,2),
    total_cogs       AS (manufacturing_cost + freight_cost + other_cost) PERSISTED,
    CONSTRAINT FK_manuf_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

CREATE TABLE fact_freight_cost (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    fiscal_year      VARCHAR(20),
    market           VARCHAR(50),
    freight_cost     DECIMAL(12,2),
    CONSTRAINT FK_freight_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

CREATE TABLE fact_forecast_monthly (
    forecast_id      INT IDENTITY(1,1) PRIMARY KEY,
    product_id       INT NOT NULL,
    market           VARCHAR(50),
    fiscal_year      VARCHAR(20),
    fiscal_month     INT,
    forecast_qty     INT,
    CONSTRAINT FK_forecast_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);
GO

--------------------------------------------
-- 3. Sample data inserts
--------------------------------------------
-- Customers
INSERT INTO dim_customer (customer_code, customer_name, channel, market, contact_email)
VALUES
('CROMA', 'Croma Electronics', 'Retail', 'India', 'contact@croma.in'),
('AMAZ', 'Amazon India', 'E-Commerce', 'India', 'seller-support@amazon.in'),
('WALM', 'Walmart Pharma', 'Distributor', 'India', 'info@walmart.in');
GO

-- Products
INSERT INTO dim_product (product_code, product_name, variant, category, uom)
VALUES
('MOUSE001', 'AtliQ Optical Mouse', 'Black', 'Peripherals', 'pcs'),
('KEYB001', 'AtliQ Mechanical Keyboard', 'White', 'Peripherals', 'pcs'),
('MON001',  'Vivid 24-inch Monitor', '24-inch', 'Monitors', 'pcs');
GO

-- Gross prices
INSERT INTO fact_gross_price (product_id, fiscal_year, gross_price, effective_from)
VALUES
(1, 'FY2023-24', 25.00, '2023-09-01'),
(2, 'FY2023-24', 45.00, '2023-09-01'),
(3, 'FY2023-24', 120.00, '2023-09-01');
GO

-- Manufacturing cost
INSERT INTO fact_manufacturing_cost (product_id, fiscal_year, manufacturing_cost, freight_cost, other_cost)
VALUES
(1, 'FY2023-24', 10.00, 2.50, 1.00),
(2, 'FY2023-24', 25.00, 3.00, 2.50),
(3, 'FY2023-24', 60.00, 5.00, 3.00);
GO

-- Freight costs
INSERT INTO fact_freight_cost (product_id, fiscal_year, market, freight_cost)
VALUES
(1, 'FY2023-24', 'India', 2.50),
(2, 'FY2023-24', 'India', 3.00),
(3, 'FY2023-24', 'India', 5.00);
GO

-- Pre & Post invoice deductions
INSERT INTO fact_pre_invoice_deductions (product_id, fiscal_year, pre_invoice_amount)
VALUES (1, 'FY2023-24', 100.00), (2, 'FY2023-24', 200.00);
GO

INSERT INTO fact_post_invoice_deductions (product_id, fiscal_year, post_invoice_amount)
VALUES (1, 'FY2023-24', 50.00), (3, 'FY2023-24', 80.00);
GO

-- Forecasts
INSERT INTO fact_forecast_monthly (product_id, market, fiscal_year, fiscal_month, forecast_qty)
VALUES
(1, 'India', 'FY2023-24', 9, 150),
(1, 'India', 'FY2023-24', 10, 180),
(1, 'India', 'FY2023-24', 11, 200),
(2, 'India', 'FY2023-24', 9, 100),
(3, 'India', 'FY2023-24', 9, 50);
GO

-- Sales
INSERT INTO fact_sales_monthly (transaction_date, fiscal_year, fiscal_month, product_id, customer_id, quantity_sold, gross_price, market, channel)
VALUES
('2023-09-05', 'FY2023-24', 9, 1, 1, 120, 25.00, 'India', 'Retail'),
('2023-10-12', 'FY2023-24', 10, 1, 2, 160, 25.00, 'India', 'E-Commerce'),
('2023-11-20', 'FY2023-24', 11, 1, 3, 90, 25.00, 'India', 'Distributor'),
('2023-09-15', 'FY2023-24', 9, 2, 1, 80, 45.00, 'India', 'Retail'),
('2023-09-18', 'FY2023-24', 9, 3, 2, 40, 120.00, 'India', 'E-Commerce');
GO

--------------------------------------------
-- 4. User Defined Functions (UDFs)
--------------------------------------------
-- Fiscal year starting September
CREATE FUNCTION dbo.GetFiscalYear(@d DATE)
RETURNS VARCHAR(12)
AS
BEGIN
    DECLARE @yr INT = YEAR(@d);
    DECLARE @m INT = MONTH(@d);
    DECLARE @fy VARCHAR(12);

    IF @m >= 9
        SET @fy = 'FY' + CAST(@yr AS VARCHAR(4)) + '-' + RIGHT(CAST(@yr + 1 AS VARCHAR(4)), 2);
    ELSE
        SET @fy = 'FY' + CAST(@yr - 1 AS VARCHAR(4)) + '-' + RIGHT(CAST(@yr AS VARCHAR(4)), 2);

    RETURN @fy;
END;
GO


-- Total forecast quantity per product/year
CREATE FUNCTION dbo.ufn_TotalForecastQty(@product_id INT, @fiscal_year VARCHAR(20))
RETURNS INT
AS
BEGIN
    DECLARE @total INT;
    SELECT @total = ISNULL(SUM(forecast_qty),0)
    FROM fact_forecast_monthly
    WHERE product_id = @product_id AND fiscal_year = @fiscal_year;
    RETURN @total;
END;
GO

-- Total manufacturing cost per product
CREATE FUNCTION dbo.ufn_ManufacturingCostTotal(@product_id INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @sum DECIMAL(18,2);
    SELECT @sum = ISNULL(SUM(total_cogs),0)
    FROM fact_manufacturing_cost
    WHERE product_id = @product_id;
    RETURN @sum;
END;
GO

--------------------------------------------
-- 5. Stored Procedures
--------------------------------------------
-- Update gross price with history
CREATE FUNCTION dbo.GetFiscalYear(@d DATE)
RETURNS VARCHAR(12)
AS
BEGIN
    DECLARE @yr INT;
    DECLARE @m INT;
    DECLARE @fy VARCHAR(12);

    SET @yr = YEAR(@d);
    SET @m = MONTH(@d);

    IF @m >= 9
        SET @fy = 'FY' + CAST(@yr AS VARCHAR(4)) + '-' + RIGHT(CAST(@yr + 1 AS VARCHAR(4)), 2);
    ELSE
        SET @fy = 'FY' + CAST(@yr - 1 AS VARCHAR(4)) + '-' + RIGHT(CAST(@yr AS VARCHAR(4)), 2);

    RETURN @fy;
END
GO


    UPDATE fact_gross_price
    SET effective_to = DATEADD(day, -1, GETDATE())
    WHERE product_id = @pid AND effective_to IS NULL;

    INSERT INTO fact_gross_price (product_id, fiscal_year, gross_price, effective_from, effective_to)
    VALUES (@pid, @FiscalYear, @NewPrice, GETDATE(), NULL);
END;
GO

-- Insert sale with basic validation
CREATE PROCEDURE dbo.sp_InsertSale
    @TransactionDate DATE,
    @FiscalYear VARCHAR(20),
    @FiscalMonth INT,
    @ProductCode VARCHAR(50),
    @CustomerCode VARCHAR(50),
    @Qty INT,
    @GrossPrice DECIMAL(12,2)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @pid INT, @cid INT;
    SELECT @pid = product_id FROM dim_product WHERE product_code = @ProductCode;
    SELECT @cid = customer_id FROM dim_customer WHERE customer_code = @CustomerCode;

    IF @pid IS NULL OR @cid IS NULL
    BEGIN
        RAISERROR('Product or Customer code not found', 16, 1);
        RETURN;
    END;

    INSERT INTO fact_sales_monthly (transaction_date, fiscal_year, fiscal_month, product_id, customer_id, quantity_sold, gross_price, market, channel)
    VALUES (@TransactionDate, @FiscalYear, @FiscalMonth, @pid, @cid, @Qty, @GrossPrice, 'India', 'Manual');
END;
GO

--------------------------------------------
-- 6. Triggers
--------------------------------------------
IF OBJECT_ID('sales_audit', 'U') IS NULL
BEGIN
    CREATE TABLE sales_audit (
        audit_id INT IDENTITY(1,1) PRIMARY KEY,
        sales_id INT,
        action_time DATETIME DEFAULT GETDATE(),
        action_type VARCHAR(20),
        quantity_sold INT,
        product_id INT,
        customer_id INT
    );
END;
GO

CREATE TRIGGER trg_after_sales_insert
ON fact_sales_monthly
AFTER INSERT
AS
BEGIN
    INSERT INTO sales_audit (sales_id, action_type, quantity_sold, product_id, customer_id)
    SELECT i.sales_id, 'INSERT', i.quantity_sold, i.product_id, i.customer_id FROM inserted i;
END;
GO

--------------------------------------------
-- 7. Analytical Queries Examples
--------------------------------------------
-- Sales trend & cumulative quantity per product
SELECT
    p.product_code,
    s.fiscal_year,
    s.fiscal_month,
    SUM(s.quantity_sold) AS month_qty,
    SUM(SUM(s.quantity_sold)) OVER (PARTITION BY p.product_code, s.fiscal_year ORDER BY s.fiscal_month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_qty
FROM fact_sales_monthly s
JOIN dim_product p ON s.product_id = p.product_id
GROUP BY p.product_code, s.fiscal_year, s.fiscal_month
ORDER BY p.product_code, s.fiscal_year, s.fiscal_month;
GO

-- Channel revenue
SELECT s.channel, s.fiscal_year, SUM(s.gross_price_total) AS revenue, SUM(s.quantity_sold) AS qty
FROM fact_sales_monthly s
GROUP BY s.channel, s.fiscal_year
ORDER BY s.fiscal_year, revenue DESC;
GO

-- Manufacturing cost vs gross price
SELECT p.product_code,
       m.fiscal_year,
       m.manufacturing_cost,
       fp.gross_price,
       (fp.gross_price - m.manufacturing_cost) AS unit_margin,
       SUM(s.quantity_sold) AS total_qty,
       (fp.gross_price - m.manufacturing_cost) * SUM(s.quantity_sold) AS estimated_total_margin
FROM fact_manufacturing_cost m
JOIN dim_product p ON m.product_id = p.product_id
LEFT JOIN fact_gross_price fp ON fp.product_id = p.product_id AND fp.fiscal_year = m.fiscal_year
LEFT JOIN fact_sales_monthly s ON s.product_id = p.product_id AND s.fiscal_year = m.fiscal_year
GROUP BY p.product_code, m.fiscal_year, m.manufacturing_cost, fp.gross_price;
GO

-- STRING_AGG: Customers per product
SELECT p.product_code,
       STRING_AGG(c.customer_name, ', ') WITHIN GROUP (ORDER BY c.customer_name) AS customers
FROM fact_sales_monthly s
JOIN dim_product p ON s.product_id = p.product_id
JOIN dim_customer c ON s.customer_id = c.customer_id
GROUP BY p.product_code;
GO

--------------------------------------------
-- 8. Forecast vs Actual Pivot (example)
--------------------------------------------
WITH actuals AS (
  SELECT product_id, fiscal_year, fiscal_month, SUM(quantity_sold) AS actual_qty
  FROM fact_sales_monthly
  GROUP BY product_id, fiscal_year, fiscal_month
),
forecasts AS (
  SELECT product_id, fiscal_year, fiscal_month, SUM(forecast_qty) AS forecast_qty
  FROM fact_forecast_monthly
  GROUP BY product_id, fiscal_year, fiscal_month
),
combined AS (
  SELECT
    COALESCE(f.product_id, a.product_id) AS product_id,
    COALESCE(f.fiscal_year, a.fiscal_year) AS fiscal_year,
    COALESCE(f.fiscal_month, a.fiscal_month) AS fiscal_month,
    ISNULL(f.forecast_qty,0) AS forecast_qty,
    ISNULL(a.actual_qty,0) AS actual_qty
  FROM forecasts f
  FULL OUTER JOIN actuals a
    ON f.product_id = a.product_id AND f.fiscal_year = a.fiscal_year AND f.fiscal_month = a.fiscal_month
)
SELECT *
FROM combined
ORDER BY product_id, fiscal_year, fiscal_month;
GO
