------ Creating Dimension and Fact Tables ------

-- DimDate
CREATE TABLE DimDate (
    DateKey INT PRIMARY KEY,
    Date DATE,
    Year INT,
    Quarter INT,
    MonthNumber INT,
    MonthName VARCHAR,
    YearMonth VARCHAR);

-- DimPharmacy
CREATE TABLE DimPharmacy (
    PharmacyID VARCHAR PRIMARY KEY,
    PharmacyName VARCHAR,
    Country VARCHAR,
    Region VARCHAR,
    City VARCHAR,
    PharmacyType VARCHAR,
    OpenDate DATE,
    StoreSizeBand VARCHAR,
	Latitude NUMERIC,
	Longitude NUMERIC);

-- DimProduct
CREATE TABLE DimProduct (
    ProductID VARCHAR PRIMARY KEY,
    ProductName VARCHAR,
    Category VARCHAR,
    Brand VARCHAR,
    IsGeneric BOOLEAN,
    PackSize VARCHAR,
    ListPriceEUR NUMERIC,
    StandardCostEUR NUMERIC,
    LaunchDate DATE,
    IsDiscontinued BOOLEAN,
    DiscontinuedDate DATE);

-- FactSales
CREATE TABLE FactSales (
    SalesID VARCHAR PRIMARY KEY,
    DateKey INT,
    PharmacyID VARCHAR,
    ProductID VARCHAR,
    UnitsSold INT,
    RevenueEUR NUMERIC,
    CostEUR NUMERIC,
    MarginEUR NUMERIC,
    PromoFlag BOOLEAN,
    FOREIGN KEY (DateKey) REFERENCES DimDate(DateKey),
    FOREIGN KEY (PharmacyID) REFERENCES DimPharmacy(PharmacyID),
    FOREIGN KEY (ProductID) REFERENCES DimProduct(ProductID));
	
------ ANalytical Questions ------

-- Sales KPIs
CREATE VIEW "Sales KPI" AS
SELECT
-- Total Revenue
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
-- Total Cost
	TO_CHAR(SUM(CostEUR), 'FM€999,999,999') AS "Total Cost",
-- Total Margin
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
-- Profit Margin %
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %",
-- Total Units Sold
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold"
FROM FactSales;

-- Total Revenue, Total Margin, Profit Margin % by Year Month
CREATE VIEW "How has Total revenue trended across months and years?" AS 
SELECT 
	YearMonth as "Year Month",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales
JOIN DimDate ON FactSales.DateKey = DimDate.DateKey
GROUP BY DimDate.YearMonth
ORDER BY SUM(RevenueEUR) DESC;

-- Total Revenue, Total Margin, Profit Margin % by Pharmacy 
CREATE VIEW "Which pharmacies are driving revenue and in what regions?" AS
SELECT 
	DimPharmacy.Pharmacyname AS "Pharmacy",
	DImPharmacy.Region AS "Region", 
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.Pharmacyname, DimPharmacy.Region 
ORDER BY SUM(FactSales.RevenueEUR) DESC;

-- Total Revenue, Total Margin, Profit Margin % by Product Category 
CREATE VIEW "Which product categories contribute most to revenue expansion?" AS
SELECT 
	DimProduct.Category AS "Product Category",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,990.00') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales
JOIN DimProduct ON factSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.Category
ORDER BY SUM(RevenueEUR) DESC;

-- Total Revenue, Total margin, profit Margin % by Brand
CREATE VIEW "Which brands contribute most to revenue expansion?" AS
SELECT 
	DimProduct.brand AS "Brand",
	DimProduct.Category AS "Product Category",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,990.00') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales
JOIN DimProduct ON factSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.brand, DimProduct.Category
ORDER BY SUM(RevenueEUR) DESC;

-- Profit Margin, Total Units Sold by Product
CREATE VIEW "Which products deliver the highest profit margins?" AS
SELECT 
	DimProduct.ProductName AS "Product Category",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %",
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold"
FROM FactSales
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.ProductName
ORDER BY "Profit Margin %" DESC;

-- Profit Margin, Total Units Sold by Pharmacy
CREATE VIEW "Are certain pharmacy types more profitable than others?" AS
SELECT 
	DimPharmacy.PharmacyName AS "Pharmacy", 
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %",
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.PharmacyName
ORDER BY "Profit Margin %" DESC;

--- Units Sold, Total Revenue, Total Margin by Pharmacy
CREATE VIEW "Which pharmacies sell the most units, and does this correlate with revenue or margin?" AS
SELECT 
	DImPharmacy.PharmacyName AS "Pharmacy", TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.PharmacyName
ORDER BY SUM(UnitsSold) DESC;

--- Total Revenue,Promo Revenue, Promo Share % by Category
CREATE VIEW "How effective are promotions in driving sales across different product categories?" AS
SELECT 
    Dimproduct.Category AS "Product category",
	TO_CHAR(SUM(FactSales.RevenueEUR), 'FM€999,999,999.00') AS "Total Revenue",
	TO_CHAR(SUM(CASE WHEN FactSales.PromoFlag THEN FactSales.RevenueEUR ELSE 0 END), 'FM€999,999,999.00') AS "Promo Revenue",
    ROUND((SUM(CASE WHEN FactSales.PromoFlag THEN FactSales.RevenueEUR ELSE 0 END) / NULLIF(SUM(FactSales.RevenueEUR),0)) * 100, 2) || '%' AS "Promo Share %"
FROM FactSales 
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.Category
ORDER BY (SUM(CASE WHEN FactSales.PromoFlag THEN FactSales.RevenueEUR ELSE 0 END) / NULLIF(SUM(FactSales.RevenueEUR),0)) DESC;

-- Total Revenue, Total Margin, Profit Margin % by Country
CREATE VIEW "Which countries show the strongest customer demand and loyalty?" AS
SELECT 
	DImPharmacy.Country AS "Country", 
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.Country
ORDER BY SUM(FactSales.RevenueEUR) DESC;

-- Total Margin, PY Total Margin, Diffrence by Product 
CREATE VIEW "Which products have declining margins that could threaten profitability?" AS
SELECT 
    DimProduct.ProductName AS "Product", 
    TO_CHAR(SUM(FactSales.MarginEUR),'FM€999,999,999') AS "Total Margin",
    TO_CHAR(SUM(CASE WHEN DimDate.Year = EXTRACT(YEAR FROM CURRENT_DATE) - 1 THEN FactSales.MarginEUR ELSE 0 END), 'FM€999,999,999') AS "PY Total Margin",
    TO_CHAR(SUM(FactSales.MarginEUR) - SUM(CASE WHEN DimDate.Year = EXTRACT(YEAR FROM CURRENT_DATE) - 1 THEN FactSales.MarginEUR ELSE 0 END),'FM€999,999,999') AS "Difference"
FROM FactSales 
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
JOIN DimDate ON FactSales.DateKey = DimDate.DateKey
GROUP BY DimProduct.ProductName
HAVING SUM(FactSales.MarginEUR) < SUM(CASE WHEN DimDate.Year = EXTRACT(YEAR FROM CURRENT_DATE) - 1 THEN FactSales.MarginEUR ELSE 0 END)
ORDER BY SUM(FactSales.MarginEUR) DESC;

-- Generic vs Branded products 
CREATE VIEW "Are generic products more profitable than branded ones?" AS
SELECT 
	CASE WHEN DimProduct.IsGeneric = TRUE THEN 'Generic products' ELSE 'Branded products' END AS "Product Type",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
    ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.IsGeneric;

-- Promoted vs Non-Promoted products 
CREATE VIEW "Are promoted products generating more revenue than non-promoted ones?" AS
SELECT 
	CASE WHEN FactSales.PromoFlag = TRUE THEN 'Promoted' ELSE 'Non-Promoted' END AS "Revenue Type",
    TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
GROUP BY FactSales.PromoFlag;

-- Total Revenue, Total Margin by Discountinued product 
CREATE VIEW "What revenue loss is associated with discontinued products?" AS
SELECT 
	DimProduct.ProductName AS "Discountinued product", 
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin"
FROM FactSales
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
WHERE DimProduct.IsDiscontinued = TRUE
GROUP BY DimProduct.ProductName
ORDER BY SUM(RevenueEUR) DESC;

-- Total Revenue, Total Margin from Discontinued Products 
CREATE VIEW "How much revenue is lost to discontinued products?" AS
SELECT 
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin"
FROM FactSales
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
WHERE DimProduct.IsDiscontinued = TRUE;
	
-- Total Revenue, Total Margin, Profit Margin % by Store Size Band
CREATE VIEW "Do larger pharmacies generate proportionally higher revenue and margins?" AS
SELECT 
	DimPharmacy.StoreSizeBand AS "Store Size",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.StoreSizeBand
ORDER BY SUM(RevenueEUR) DESC;

-- Units Sold, Total Revenue, Total Margin, Profit Margin % by Store Size Band
CREATE VIEW "Which pharmacy types drive the most unit sales?" AS 
SELECT 
	DimPharmacy.PharmacyType AS "Pharmacy Type",
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.PharmacyType
ORDER BY SUM(UnitsSold) DESC;