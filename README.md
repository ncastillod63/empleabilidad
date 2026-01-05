# 📊 Sales Analytics Project  
**SQL · Python · PostgreSQL · Data Analysis**

## 📌 Project Overview
This project analyzes sales data using **PostgreSQL** and **Python** to build an analytical **star schema**, perform SQL-based insights, execute an ETL pipeline, and visualize key business metrics.

The goal is to transform raw transactional data into **actionable insights** that support business decision-making.

---

## 🗄️ Database Structure (Star Schema)

The database was designed following a **Star Schema** model to optimize analytical queries.

### ⭐ Fact Table
**`ventas`**
- `venta_id` (PK)
- `fecha`
- `cantidad`
- `precio_unitario`
- `descuento`
- `costo_envio`
- `total`
- `producto_id` (FK)
- `cliente_id` (FK)
- `region_id` (FK)

### ⭐ Dimension Tables

**`productos`**
- `producto_id` (PK)
- `producto`
- `tipo_producto`

**`clientes`**
- `cliente_id` (PK)
- `tipo_cliente`

**`regiones`**
- `region_id` (PK)
- `pais`
- `ciudad`

This structure enables efficient aggregation by product, customer type, and region.

---

## 🧮 SQL Queries Developed

### 1️⃣ Sales Participation by Category
```sql
SELECT
  p.tipo_producto AS categoria,
  SUM(v.total) AS total_ventas,
  ROUND(
    100.0 * SUM(v.total) / SUM(SUM(v.total)) OVER (),
    2
  ) AS porcentaje_participacion
FROM ventas v
JOIN productos p ON p.producto_id = v.producto_id
GROUP BY p.tipo_producto
ORDER BY porcentaje_participacion DESC;
```
*Used to identify revenue concentration across categories.*

---

### 2️⃣ High Price vs Low Rotation Products
```sql
SELECT
  p.producto,
  COUNT(*) AS veces_vendido,
  ROUND(AVG(v.precio_unitario), 2) AS precio_promedio,
  SUM(v.total) AS ventas_totales
FROM ventas v
JOIN productos p ON p.producto_id = v.producto_id
GROUP BY p.producto
ORDER BY precio_promedio DESC;
```
*Used to detect products with high prices but lower sales frequency.*

---

### 3️⃣ Impact of Discounts on Sales
```sql
SELECT
  CASE
    WHEN descuento > 0 THEN 'With Discount'
    ELSE 'Without Discount'
  END AS sale_type,
  COUNT(*) AS total_transactions,
  ROUND(AVG(total), 2) AS avg_ticket,
  SUM(total) AS total_sales
FROM ventas
GROUP BY
  CASE
    WHEN descuento > 0 THEN 'With Discount'
    ELSE 'Without Discount'
  END;
```
*Used to evaluate how discounts affect volume and ticket value.*

---

## 🔄 ETL Pipeline (Python)

The ETL process was implemented using **Python and Pandas**.

### Extract
- Data extracted from PostgreSQL using `SQLAlchemy` and `pd.read_sql()`.

### Transform
- Data type validation (dates and numeric fields).
- Business rule validation (sales > 0, no duplicates).
- Creation of derived columns:
  - Year and month
  - Net sales
  - Ticket classification (High / Low)
- Aggregations for analysis.

### Load
- Cleaned datasets exported to CSV.
- Data prepared for visualization and reporting.

---

## 🔍 Exploratory Data Analysis (EDA)

### Analyses Performed
- Sales distribution (Histogram & Boxplot)
- Sales by region and category
- Top 10 products and customers
- Monthly sales trend
- Heatmap: Region vs Category

### Key Findings
- Sales distribution is **right-skewed**, with high-value outliers.
- The **Snack category dominates revenue**, contributing over 40% of total sales.
- Discounts increase transaction volume but reduce average ticket value.
- Sales show strong **seasonality**, peaking in December.
- Revenue is diversified across customer types.

---

## 📊 Dashboards & Visualizations

Visualizations were created using **Seaborn** and **Matplotlib**, including:
- Bar charts
- Line charts
- Histograms
- Boxplots
- Heatmaps

📁 Screenshots of dashboards are available in the `images/` folder.

---

## 🧠 Final Conclusions
- The star schema enables scalable and efficient analytical queries.
- Product category has a stronger influence on sales than geography.
- Discounts should be applied strategically to protect margins.
- Seasonal patterns should guide inventory and marketing decisions.
- Revenue diversification reduces business risk.

---

## 🚀 Technologies Used
- PostgreSQL  
- SQL  
- Python  
- Pandas  
- Seaborn  
- Matplotlib  
- SQLAlchemy  
- Jupyter Notebook  

---

## 📌 Author
**Nadine Castillo**  
*Systems Engineer | Data Analytics & BI Enthusiast*
