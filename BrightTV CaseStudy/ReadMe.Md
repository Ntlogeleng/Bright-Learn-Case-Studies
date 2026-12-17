# BrightTV CaseStudy

## Project Overview

This project analyzes BrightTV’s raw viewership logs (`Viewership.xlsx`, 10,000 logs) and subscriber profile records (`User_Profiles.xlsx`, 5,375 profiles) to support Customer Value Management (CVM), optimize content scheduling, and address Quality of Experience (QoE) issues across South African viewing audiences.

## Data Architecture & Engineering

### Source Tables & Pipeline
* **Raw Sources:** `Viewership.xlsx` (10,000 viewership logs) and `User_Profiles.xlsx` (5,375 user profiles)
* **Architecture:** Databricks SQL Architecture (`Bronze`, `Silver`, `Gold`)
* **Gold Analytical Model:** `brighttv.gold.fact_viewership_sast` / `BrightTV_Cleaned_Master_Dataset`

### Key Fields:
`UserID`, `Channel_Clean`, `Genre`, `Duration_Sec`, `Duration_Min`, `Duration_Hrs`, `Hour_SAST`, `Day_of_Week`, `Province_Clean`, `Province_Map`, `Age_Group`, `Gender_Clean`

### Key Data Transformations
* **Timezone Standardisation (UTC to SAST):** Converted raw UTC timestamps to South African Standard Time (`UTC+2`) to correct distorted prime-time viewing metrics and accurately map peak viewing windows.
* **Deduplication & Anomaly Handling:** Removed duplicate log entries, standardized missing/blank values (e.g., `"Unknown"` provinces, `"No Session"` records), and separated zero-second tune-in failures (`Duration_Sec = 0`) from active watch sessions (`Duration_Sec > 0`).
* **Other Features:** Calculated granular session duration metrics (`Duration_Sec`, `Duration_Min`, `Duration_Hrs`), isolated `Break in transmission` events, and prepared geographic mapping fields (`Province_Map`) for South African provincial visuals.

### Key Analytical Insights and Pillars:
* **Active Watch Engagement:** Out of ~10,000 raw viewership logs, **`9,135`** represent active watch sessions (`Duration_Sec > 0`) across **`4,386`** active viewing users, totaling **`1,522.31`** watch hours with an average session duration of **`9.14` min** overall (**`10.00` min** for active sessions).
* **Technical QoE & Tune-In Failures:** **`860`** sessions recorded zero-second durations (`00:00:00`), driving an **`8.60%`** zero-second failure rate, while **`63`** unique users were impacted by `"Break in transmission"` events.
* **Content Scheduling & Peak Windows:** Viewership shows clear day-of-week patterns (Monday troughs vs. Saturday peaks) and a concentrated prime viewing window between **12:00 and 22:00 SAST**.

### Recommendations:

* **Resolve Zero-Second Tune-In Failures:** Prioritize technical QoE diagnostics on channels and time windows driving the `8.60%` (`860` sessions) zero-second failure rate and investigate the root causes behind the `63` users affected by `"Break in transmission"` events.
* **Optimize Prime-Time & Day-of-Week Scheduling:** Align flagship content, live programming, and promos with the **12:00–22:00 SAST** peak window and Saturday viewership highs, while introducing targeted retention programming to lift Monday troughs.
* **Activate Dormant & Unengaged Subscribers:** Use CVM segmentation across `Province_Clean`, `Age_Group`, and `Gender_Clean` to target registered profiles with zero or low watch sessions and drive repeat weekly engagement.
* **Standardize Cross-Platform Monitoring:** Track `Active Watch Sessions`, `Zero-Second Failure Rate`, and `Break in Transmission Users` via automated Power BI and Databricks dashboards across a structured **90-day implementation roadmap**.

### Tools & Technologies:
* **Data Warehouse & Query Engine:** Databricks (SQL Architecture)
* **Visualisation & Reporting:** Databricks Dashboards, Excel (Pivot Tables & Charts), Power BI, Google Looker Studio, and PowerPoint (10-slide Executive Presentation)
* **Version Control:** Git / GitHub
