# Pharmacy Sales & Profitability SQL Analytics Project

A SQL analytics project using a relational PostgreSQL database designed to store the pharmacy sales dataset and support analysis of sales performance, product profitability, and pharmacy operations across multiple countries and regions.

---

## 📋 Table of Contents

- [Project Overview](#project-overview)
- [Database Schema](#database-schema)
- [Analytical Questions Answered](#analytical-questions-answered)
- [Views Reference](#views-reference)
- [Key Metrics](#key-metrics)
- [How to Use](#how-to-use)
- [Technologies Used](#technologies-used)
- [Project Structure](#project-structure)

---

## Project Overview

This project models and analyses pharmacy sales data using a relational PostgreSQL database with a **star schema** that separates transactional facts from descriptive dimensions. The SQL file covers:

- **Schema Design:** dimension and fact table creation with appropriate primary and foreign keys
- **Analytical Views:** 18 purpose-built views answering real business questions across revenue, margin, promotions, product type, store size, and geography

The project is structured around a central business question: *How can a pharmacy chain understand and grow its revenue while protecting and improving profit margins?*

---

## Database Schema

The schema follows a **star schema** pattern with one central fact table and three dimension tables.

<img width="708" height="826" alt="Untitled" src="https://github.com/user-attachments/assets/2622d980-89c5-44ff-bee0-35ead2c1cc63" />

### Dimension Tables

#### `DimDate`
Stores the date hierarchy used for time-based aggregations.

```
CREATE TABLE DimDate (
    DateKey INT PRIMARY KEY,
    Date DATE,
    Year INT,
    Quarter INT,
    MonthNumber INT,
    MonthName VARCHAR,
    YearMonth VARCHAR);
```

| Column | Type | Description |
|--------|------|-------------|
| `DateKey` | INT | Primary key |
| `Date` | DATE | Full date value |
| `Year` | INT | Calendar year |
| `Quarter` | INT | Quarter number (1–4) |
| `MonthNumber` | INT | Month number (1–12) |
| `MonthName` | VARCHAR | Month name (e.g. January) |
| `YearMonth` | VARCHAR | Combined year-month label (e.g. 2024-01) |

---

#### `DimPharmacy`
Contains descriptive attributes for each pharmacy location.

```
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
```

| Column | Type | Description |
|--------|------|-------------|
| `PharmacyID` | VARCHAR | Primary key |
| `PharmacyName` | VARCHAR | Name of the pharmacy |
| `Country` | VARCHAR | Country of operation |
| `Region` | VARCHAR | Sub-national region |
| `City` | VARCHAR | City location |
| `PharmacyType` | VARCHAR | Type/format of pharmacy (e.g. Chain, Independent) |
| `OpenDate` | DATE | Date the pharmacy opened |
| `StoreSizeBand` | VARCHAR | Size classification (e.g. Small, Medium, Large) |
| `Latitude` | NUMERIC | Geographic latitude |
| `Longitude` | NUMERIC | Geographic longitude |

---

#### `DimProduct`
Holds the product catalogue with pricing and lifecycle information.

```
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
```

| Column | Type | Description |
|--------|------|-------------|
| `ProductID` | VARCHAR | Primary key |
| `ProductName` | VARCHAR | Name of the product |
| `Category` | VARCHAR | Product category (e.g. OTC, Prescription) |
| `Brand` | VARCHAR | Brand name |
| `IsGeneric` | BOOLEAN | Whether the product is generic |
| `PackSize` | VARCHAR | Packaging size |
| `ListPriceEUR` | NUMERIC | Listed retail price in EUR |
| `StandardCostEUR` | NUMERIC | Standard cost price in EUR |
| `LaunchDate` | DATE | Product launch date |
| `IsDiscontinued` | BOOLEAN | Whether the product has been discontinued |
| `DiscontinuedDate` | DATE | Date of discontinuation (if applicable) |

---

#### `FactSales`
The central transactional table recording each sale event.

```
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
```

| Column | Type | Description |
|--------|------|-------------|
| `SalesID` | VARCHAR | Primary key |
| `DateKey` | INT | FK → `DimDate` |
| `PharmacyID` | VARCHAR | FK → `DimPharmacy` |
| `ProductID` | VARCHAR | FK → `DimProduct` |
| `UnitsSold` | INT | Number of units sold |
| `RevenueEUR` | NUMERIC | Total revenue in EUR |
| `CostEUR` | NUMERIC | Total cost in EUR |
| `MarginEUR` | NUMERIC | Gross margin (Revenue − Cost) in EUR |
| `PromoFlag` | BOOLEAN | Whether the sale was under a promotion |

---

## Analytical Questions Answered

The project addresses **18 business questions** grouped into five analytical themes:

### 📊 Overall Performance
- What are the headline sales KPIs across the entire business?
 ```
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
 ```

### 📅 Time Trends
- How has total revenue trended across months and years?
```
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
```

### 🏪 Pharmacy & Geography Analysis

1. Which pharmacies are driving revenue, and in what regions?
```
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
```

2. Which pharmacies sell the most units, and does this correlate with revenue or margin?
```
CREATE VIEW "Which pharmacies sell the most units, and does this correlate with revenue or margin?" AS
SELECT 
	DImPharmacy.PharmacyName AS "Pharmacy", TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.PharmacyName
ORDER BY SUM(UnitsSold) DESC;
```

3. Are certain pharmacy types more profitable than others?
```
CREATE VIEW "Are certain pharmacy types more profitable than others?" AS
SELECT 
	DimPharmacy.PharmacyName AS "Pharmacy", 
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %",
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold"
FROM FactSales
JOIN DimPharmacy ON FactSales.PharmacyID = DimPharmacy.PharmacyID
GROUP BY DimPharmacy.PharmacyName
ORDER BY "Profit Margin %" DESC;
```

4. Which pharmacy types drive the most unit sales?
```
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
```

5. Do larger pharmacies generate proportionally higher revenue and margins?
```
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
```

6. Which countries show the strongest customer demand?
```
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
```

### 📦 Product & Category Analysis

1. Which product categories contribute most to revenue?
```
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
```

2. Which brands contribute most to revenue?
```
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
```

3. Which products deliver the highest profit margins?
```
CREATE VIEW "Which products deliver the highest profit margins?" AS
SELECT 
	DimProduct.ProductName AS "Product Category",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %",
	TO_CHAR(SUM(UnitsSold), 'FM999,999') AS "Total Units Sold"
FROM FactSales
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.ProductName
ORDER BY "Profit Margin %" DESC;
```

4. Are generic products more profitable than branded ones?
```
CREATE VIEW "Are generic products more profitable than branded ones?" AS
SELECT 
	CASE WHEN DimProduct.IsGeneric = TRUE THEN 'Generic products' ELSE 'Branded products' END AS "Product Type",
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
    ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
GROUP BY DimProduct.IsGeneric;
```

5. Which products have declining margins that could threaten profitability?
```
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
```

6. What revenue is associated with discontinued products?
```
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
```

7. How much total revenue is lost to discontinued products?
```
CREATE VIEW "How much revenue is lost to discontinued products?" AS
SELECT 
	TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin"
FROM FactSales
JOIN DimProduct ON FactSales.ProductID = DimProduct.ProductID
WHERE DimProduct.IsDiscontinued = TRUE;
```

### 🎯 Promotions

1. How effective are promotions in driving sales across different product categories?
```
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
```

2. Are promoted products generating more revenue than non-promoted ones?
```
CREATE VIEW "Are promoted products generating more revenue than non-promoted ones?" AS
SELECT 
	CASE WHEN FactSales.PromoFlag = TRUE THEN 'Promoted' ELSE 'Non-Promoted' END AS "Revenue Type",
    TO_CHAR(SUM(RevenueEUR), 'FM€999,999,999') AS "Total Revenue",
	TO_CHAR(SUM(MarginEUR),'FM€999,999,999') AS "Total Margin",
	ROUND((SUM(MarginEUR)) / (SUM(RevenueEUR)) * 100, 2) || '%' AS "Profit Margin %"
FROM FactSales 
GROUP BY FactSales.PromoFlag;
```
---

## Views Reference

| View Name | Description |
|-----------|-------------|
| `Sales KPI` | Top-level KPIs: Revenue, Cost, Margin, Margin %, Units Sold |
| `How has Total revenue trended across months and years?` | Monthly revenue and margin trend |
| `Which pharmacies are driving revenue and in what regions?` | Revenue and margin by pharmacy and region |
| `Which product categories contribute most to revenue expansion?` | Revenue breakdown by product category |
| `Which brands contribute most to revenue expansion?` | Revenue breakdown by brand and category |
| `Which products deliver the highest profit margins?` | Margin % and units sold ranked by product |
| `Are certain pharmacy types more profitable than others?` | Profitability comparison by pharmacy |
| `Which pharmacies sell the most units, and does this correlate with revenue or margin?` | Units, revenue, and margin by pharmacy |
| `How effective are promotions in driving sales across different product categories?` | Promo revenue and promo share % by category |
| `Which countries show the strongest customer demand and loyalty?` | Revenue, margin, and margin % by country |
| `Which products have declining margins that could threaten profitability?` | YoY margin decline by product |
| `Are generic products more profitable than branded ones?` | Generic vs branded revenue and margin comparison |
| `Are promoted products generating more revenue than non-promoted ones?` | Promoted vs non-promoted performance |
| `What revenue loss is associated with discontinued products?` | Revenue and margin by discontinued product |
| `How much revenue is lost to discontinued products?` | Total revenue and margin from discontinued products |
| `Do larger pharmacies generate proportionally higher revenue and margins?` | Revenue and margin by store size band |
| `Which pharmacy types drive the most unit sales?` | Units, revenue, and margin by pharmacy type |

---

## Key Metrics

The following calculated metrics appear consistently throughout the views:

| Metric | Calculation |
|--------|-------------|
| **Total Revenue** | `SUM(RevenueEUR)` |
| **Total Cost** | `SUM(CostEUR)` |
| **Total Margin** | `SUM(MarginEUR)` |
| **Profit Margin %** | `SUM(MarginEUR) / SUM(RevenueEUR) × 100` |
| **Total Units Sold** | `SUM(UnitsSold)` |
| **Promo Revenue** | `SUM(RevenueEUR) WHERE PromoFlag = TRUE` |
| **Promo Share %** | `Promo Revenue / Total Revenue × 100` |
| **PY Total Margin** | `SUM(MarginEUR) WHERE Year = CURRENT_YEAR - 1` |
| **Margin Difference (YoY)** | `Total Margin − PY Total Margin` |

---

## How to Use

### Prerequisites
- A SQL database compatible with standard SQL syntax (PostgreSQL recommended, as the script uses PostgreSQL functions such as `TO_CHAR`, `EXTRACT`, and `NULLIF`)

### Steps

1. **Clone the repository**
   ```bash
   git clone https://github.com/M1deTheAnalyst/Pharmacy-Sales-Profitability-SQL-Analytics-Project.git
   ```

2. **Create a new database**
   ```sql
   CREATE DATABASE pharmacy_analytics;
   ```

3. **Run the SQL script**
   ```bash
   psql -U your_username -d pharmacy_analytics -f "Pharmacy_Sales___Profitability.sql"
   ```
   Or open the file in your preferred SQL client (e.g. DBeaver, pgAdmin, TablePlus) and execute it.

4. **Load your data**  
   Populate the dimension tables first (`DimDate`, `DimPharmacy`, `DimProduct`), then load `FactSales`. Foreign key constraints must be satisfied — load dimensions before facts.

5. **Query the views**
   ```sql
   -- Example: View overall KPIs
   SELECT * FROM "Sales KPI";

   -- Example: Revenue trend over time
   SELECT * FROM "How has Total revenue trended across months and years?";

   -- Example: Top-performing pharmacies by region
   SELECT * FROM "Which pharmacies are driving revenue and in what regions?";
   ```

---

## Technologies Used

- **SQL (PostgreSQL):** schema design, view creation, and all analytical logic
- **Star Schema:** relational model that groups measures in fact tables and context in dimension tables
- **Aggregate Functions:** `SUM`, `ROUND`, `NULLIF` for KPI computation
- **Conditional Aggregation:** `CASE WHEN` for promo analysis and YoY comparisons
- **Window / Date Functions:** `EXTRACT(YEAR FROM CURRENT_DATE)` for prior-year comparisons
- **String Formatting:** `TO_CHAR` with `FM€` masks for currency formatting

---

## Project Structure

```
pharmacy-sales-profitability/
│
|__ Pharmacy_Sales___Profitability.sql   # Main SQL file (schema + views)
|__ Pharmacy Dataset
|__ README.md                            # Project documentation
```

---

## Potential Extensions

- Connect to a BI tool (Power BI, Tableau, Metabase) using the views as data sources
- Add a `DimCustomer` dimension if customer-level data becomes available
- Extend `DimDate` with `IsWeekend` and `IsHoliday` flags for deeper seasonality analysis
- Build a stored procedure to automate monthly KPI reporting
- Add indexes on `FactSales(DateKey)`, `FactSales(PharmacyID)`, and `FactSales(ProductID)` to improve query performance at scale

---

## Author

**M1deTheAnalyst**

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-0077B5?style=for-the-badge&logo=linkedin)](https://www.linkedin.com/in/m1detheanalyst)
[![GitHub](https://img.shields.io/badge/GitHub-Profile-181717?style=for-the-badge&logo=github)](https://github.com/M1deTheAnalyst)
[![X](https://img.shields.io/badge/X-Follow-000000?style=for-the-badge&logo=twitter&logoColor=white)](https://x.com/M1deTheAnalyst)

Built to demonstrate relational database design and SQL analysis of pharmacy sales and profitability.

---
