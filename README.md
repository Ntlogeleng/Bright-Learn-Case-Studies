# Data Analytics Portfolio: BrightCoffee & BrightTV Case Studies

## Portfolio Overview

This repository showcases two end-to-end data analytics case studies completed using **Databricks SQL**, **Power BI**, **Excel**, **Google Looker Studio**, and **PowerPoint**. Together, they demonstrate the full analytics lifecycle—from raw data ingestion, cleaning, table joining, and timezone/currency standardization to DAX modeling, interactive dashboarding, and executive-level recommendations.

---

## Case Study 1: BrightLearnCoffeeShop

### Objective
Analyze transactional coffee shop sales data to uncover revenue patterns by time of day, store location, and product category, supporting staffing, pricing, and inventory decisions.

### Data Architecture & Engineering
* **Source Table:** `bright_coffee_shop.bright_coffee.coffee_shop_sales`
* **Key Fields:** `transaction_id`, `transaction_date`, `transaction_time`, `transaction_qty`, `store_id`, `store_location`, `product_id`, `unit_price`, `product_category`, `product_type`, `product_detail`

### Key Data Transformations
* **Currency & Decimal Normalisation:** Converted comma-delimited string values in `unit_price` into `DECIMAL(10,2)` using:
  ```sql
  CAST(REPLACE(unit_price, ',', '.') AS DECIMAL(10,2))
  ```
  and standardized currency display formatting to South African Rand (`R#,##0.00`).
* **Temporal Feature Engineering:** Extracted `year`, `month_id`, `month_name`, `year_month`, `day_number`, and `day_name`, and grouped timestamps into operational `time_bucket` windows (**Morning:** 06:00–11:59, **Lunch:** 12:00–16:59, **Evening:** 17:00–19:59, **Night:** 20:00+) plus granular 30-minute intervals.

### Key Recommendations
* **Align Staffing & Operating Hours with Demand:** Concentrate peak barista coverage during the Morning (06:00–11:59) rush per store and evaluate early closing times for locations generating minimal Night bucket revenue.
* **Introduce Morning Basket Combo:** Launch a *"Morning Coffee + Pastry Combo"* before 11:00 to lift food-to-beverage attachment rates without relying on new foot traffic.
* **Create Afternoon Foot Traffic:** Run targeted mid-afternoon promotions (14:00–16:59) to smooth out the post-lunch revenue dip.
* **Optimize Menu & Inventory:** Prioritize stock availability for top-performing products and phase out or seasonally rotate bottom-tier menu items.

---

## Case Study 2: BrightTV Viewership & CVM Analysis

### Objective
Clean, join, and analyze raw viewership logs and subscriber profile data to support Customer Value Management (CVM), optimize content scheduling, and address Quality of Experience (QoE) issues across South African viewing audiences.

### Data Architecture & Engineering
* **Raw Sources:** `Viewership.xlsx` (10,000 viewership logs) and `User_Profiles.xlsx` (5,375 user profiles)
* **Architecture:** Databricks SQL Medallion Architecture (`Bronze` -> `Silver` -> `Gold`)
* **Gold Analytical Model:** `brighttv.gold.fact_viewership_sast` / `BrightTV_Cleaned_Master_Dataset`
* **Key Fields:** `UserID`, `Channel_Clean`, `Genre`, `Duration_Sec`, `Duration_Min`, `Duration_Hrs`, `Hour_SAST`, `Day_of_Week`, `Province_Clean`, `Province_Map`, `Age_Group`, `Gender_Clean`

### Key Data Transformations
* **Joining Tables & Data Modelling:** Joined raw viewership logs (`Viewership.xlsx`) with subscriber demographic profiles (`User_Profiles.xlsx`) on `UserID` to create a unified master analytical dataset linking viewing behavior with province, age group, and gender—while preserving unmatched/dormant profiles for CVM analysis.
* **Timezone Standardisation (UTC to SAST):** Converted raw UTC timestamps to South African Standard Time (`UTC+2`) to correct distorted prime-time viewing metrics and accurately map peak viewing windows.
* **Deduplication & Anomaly Handling:** Removed duplicate log entries, standardized missing/blank values (e.g., `"Unknown"` provinces, `"No Session"` records), and separated zero-second tune-in failures (`Duration_Sec = 0`) from active watch sessions (`Duration_Sec > 0`).
* **Feature Engineering:** Calculated session duration metrics (`Duration_Sec`, `Duration_Min`, `Duration_Hrs`), isolated `"Break in transmission"` events, and created `Province_Map` (`[Province_Clean] & ", South Africa"`) for accurate South African filled-map visuals in Power BI.

### Key Analytical Insights & Pillars
* **Active Watch Engagement:** **`9,135`** active watch sessions (`Duration_Sec > 0`) across **`4,386`** active viewing users, totaling **`1,522.31`** watch hours with an average session duration of **`9.14` min** overall (**`10.00` min** for active sessions).
* **Technical QoE & Tune-In Failures:** **`860`** sessions recorded zero-second durations (`00:00:00`), driving an **`8.60%`** zero-second failure rate, while **`63`** unique users were impacted by `"Break in transmission"` events.
* **Content Scheduling & Peak Windows:** Clear day-of-week patterns (Monday troughs vs. Saturday peaks) and a concentrated prime viewing window between **12:00 and 22:00 SAST**.

### Key Recommendations
* **Resolve Zero-Second Tune-In Failures:** Prioritize technical QoE diagnostics on channels and time windows driving the `8.60%` (`860` sessions) zero-second failure rate and investigate root causes behind the `63` users affected by `"Break in transmission"` events.
* **Optimize Prime-Time & Day-of-Week Scheduling:** Align flagship content, live programming, and promos with the **12:00–22:00 SAST** peak window and Saturday viewership highs, while introducing targeted retention programming to lift Monday troughs.
* **Activate Dormant Subscribers:** Use CVM segmentation across `Province_Clean`, `Age_Group`, and `Gender_Clean` to target registered profiles with zero or low watch sessions.
* **Standardize Cross-Platform Monitoring:** Track `Active Watch Sessions`, `Zero-Second Failure Rate`, and `Break in Transmission Users` via automated Power BI and Databricks dashboards across a **90-day implementation roadmap**.

---

## Key Skills & Learnings Demonstrated

| Area | What I Learned & Applied |
| :--- | :--- |
| **Joining Tables & Relational Modelling** | Combining multiple source tables (e.g., viewership logs and user profiles on `UserID`) using SQL joins, handling unmatched records (`"No Session"` / dormant users), and validating row counts after joins to prevent unintended duplicates. |
| **Data Cleaning & SQL Engineering** | Casting comma-delimited strings to decimals (`CAST`/`REPLACE`), deduplicating logs, handling anomalies, standardizing `UTC` to `SAST (UTC+2)`, and building a Databricks `Bronze -> Silver -> Gold` Medallion pipeline. |
| **Feature Engineering** | Creating operational time buckets, 30-minute intervals, duration breakdowns (`Sec`/`Min`/`Hrs`), and geographic helper columns (`Province_Map`) for accurate provincial mapping. |
| **Power BI & DAX Modeling** | Writing standalone, slicer-safe DAX measures using `CALCULATE`, `DIVIDE`, `KEEPFILTERS`, `DISTINCTCOUNT`, and `COALESCE`; configuring synced dropdown slicers across multiple report pages; shading peak viewing windows using continuous X-axis Analytics lines; and building Filled Maps and KPI Cards. |
| **Business & Executive Storytelling** | Translating raw operational and viewership metrics into actionable business recommendations, Excel pivot dashboards, 90-day implementation roadmaps, and executive-ready PowerPoint presentations. |
| **Version Control & Documentation** | Organizing analytical assets, SQL logic, and project documentation cleanly using Git and GitHub. |

---

## Tools & Technologies
* **Data Warehouse & Query Engine:** Databricks (SQL Medallion Architecture)
* **Visualisation & Reporting:** Power BI, Databricks Dashboards, Excel (Pivot Tables & Charts), Google Looker Studio, and PowerPoint
* **Version Control:** Git / GitHub
