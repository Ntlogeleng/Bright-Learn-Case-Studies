-- CREATE SCHEMAS (Ctalogs must have already been created)

CREATE SCHEMA IF NOT EXISTS brighttv.brighttv_bronze;
CREATE SCHEMA IF NOT EXISTS brighttv.brighttv_silver;
CREATE SCHEMA IF NOT EXISTS brighttv.brighttv_gold;


-- CLEAN VIEWERSHIP TABLE (SILVER LAYER)
-- - Removes 5 exact duplicate records
-- - Drops redundant lowercase 'userid' 
-- - Converts RecordDate2 from UTC to SAST 
-- - Standardizes Channel2 casing 
-- - Converts Duration 2 (HH:MM:SS) into Duration_Sec, Duration_Min, and Duration_Hrs

CREATE OR REPLACE TABLE brighttv.brighttv_silver.brighttv_silver_viewership_cleaned AS
WITH deduplicated_viewership AS (
    SELECT DISTINCT
        CAST(UserID0 AS BIGINT) AS UserID,
        TRIM(Channel2) AS raw_channel,
        CAST(RecordDate2 AS TIMESTAMP) AS RecordDate_UTC,
        `Duration 2` AS raw_duration
    FROM brighttv.brighttv_bronze_viewership_raw.1795007637814_viewership
),
parsed_duration AS (
    SELECT
        UserID,
        raw_channel,
        RecordDate_UTC,
        -- Convert UTC timestamp to South African Standard Time (SAST)
        FROM_UTC_TIMESTAMP(RecordDate_UTC, 'Africa/Johannesburg') AS RecordDate_SAST,
        -- Normalize Duration 2 into HH:mm:ss string regardless of timestamp/string import format
        CASE
            WHEN CAST(raw_duration AS STRING) LIKE '% %'
                THEN DATE_FORMAT(CAST(raw_duration AS TIMESTAMP), 'HH:mm:ss')
            ELSE LPAD(TRIM(CAST(raw_duration AS STRING)), 8, '0')
        END AS duration_hhmmss
    FROM deduplicated_viewership
)
SELECT
    UserID,
    CASE
        WHEN raw_channel = 'SuperSport Live Events' THEN 'Supersport Live Events'
        WHEN raw_channel = 'Sawsee' THEN 'SawSee'
        ELSE raw_channel
    END AS Channel_Clean,
    CASE
        WHEN raw_channel IN ('Supersport Live Events', 'SuperSport Live Events', 'ICC Cricket World Cup 2011', 'SuperSport Blitz', 'Wimbledon', 'Live on SuperSport')
            THEN 'Sports'
        WHEN raw_channel IN ('Channel O', 'Trace TV', 'MK')
            THEN 'Music & Youth'
        WHEN raw_channel IN ('Cartoon Network', 'Boomerang')
            THEN 'Kids & Animation'
        WHEN raw_channel = 'CNN'
            THEN 'News & Current Affairs'
        WHEN raw_channel = 'Break in transmission'
            THEN 'Technical / System'
        ELSE 'General Entertainment & Drama'
    END AS Genre,
    RecordDate_UTC,
    RecordDate_SAST,
    DATE(RecordDate_SAST) AS Date_SAST,
    DATE_FORMAT(RecordDate_SAST, 'yyyy-MM') AS Month_SAST,
    DATE_FORMAT(RecordDate_SAST, 'EEEE') AS DayOfWeek_SAST,
    -- Re-index Day of Week so Monday = 1 ... Sunday = 7
    CASE DAYOFWEEK(RecordDate_SAST)
        WHEN 1 THEN 7  -- Sunday
        ELSE DAYOFWEEK(RecordDate_SAST) - 1
    END AS DayNum_SAST,
    HOUR(RecordDate_SAST) AS Hour_SAST,
    CASE
        WHEN HOUR(RecordDate_SAST) BETWEEN 0 AND 5 THEN 'Late Night (00:00-05:59)'
        WHEN HOUR(RecordDate_SAST) BETWEEN 6 AND 11 THEN 'Morning (06:00-11:59)'
        WHEN HOUR(RecordDate_SAST) BETWEEN 12 AND 17 THEN 'Afternoon (12:00-17:59)'
        ELSE 'Prime Time / Evening (18:00-23:59)'
    END AS TimeSlot_SAST,
    duration_hhmmss AS Duration_Formatted,
    (CAST(SPLIT(duration_hhmmss, ':')[0] AS INT) * 3600) +
    (CAST(SPLIT(duration_hhmmss, ':')[1] AS INT) * 60) +
    CAST(SPLIT(duration_hhmmss, ':')[2] AS INT) AS Duration_Sec,
    ROUND((
        (CAST(SPLIT(duration_hhmmss, ':')[0] AS INT) * 3600) +
        (CAST(SPLIT(duration_hhmmss, ':')[1] AS INT) * 60) +
        CAST(SPLIT(duration_hhmmss, ':')[2] AS INT)
    ) / 60.0, 2) AS Duration_Min,
    ROUND((
        (CAST(SPLIT(duration_hhmmss, ':')[0] AS INT) * 3600) +
        (CAST(SPLIT(duration_hhmmss, ':')[1] AS INT) * 60) +
        CAST(SPLIT(duration_hhmmss, ':')[2] AS INT)
    ) / 3600.0, 4) AS Duration_Hrs,
    CASE
        WHEN (
            (CAST(SPLIT(duration_hhmmss, ':')[0] AS INT) * 3600) +
            (CAST(SPLIT(duration_hhmmss, ':')[1] AS INT) * 60) +
            CAST(SPLIT(duration_hhmmss, ':')[2] AS INT)
        ) = 0 THEN 1
        ELSE 0
    END AS Is_Zero_Duration
FROM parsed_duration;


-- CLEAN USER PROFILES TABLE (SILVER LAYER)
-- - Strips non-breaking spaces (\u00A0) from Name, Surname, Email, Social Handle
-- - Replaces NULL/blank Gender, Race, and Province with 'Unknown'
-- - Standardizes 'Kwazulu Natal' -> 'KwaZulu-Natal' and 'indian_asian' to 'Indian/Asian'
-- - Place invalid Ages (0 or >100) into 'Unknown / Invalid'

CREATE OR REPLACE TABLE brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned AS
SELECT DISTINCT
    CAST(UserID AS BIGINT) AS UserID,
    NULLIF(TRIM(REGEXP_REPLACE(Name, '\u00a0', ' ')), '') AS Name_Clean,
    NULLIF(TRIM(REGEXP_REPLACE(Surname, '\u00a0', ' ')), '') AS Surname_Clean,
    TRIM(REGEXP_REPLACE(Email, '\u00a0', ' ')) AS Email_Clean,
    NULLIF(TRIM(REGEXP_REPLACE(`Social Media Handle`, '\u00a0', ' ')), '') AS Social_Handle_Clean,
    CASE
        WHEN Gender IS NULL OR TRIM(Gender) = '' THEN 'Unknown'
        ELSE INITCAP(TRIM(Gender))
    END AS Gender_Clean,
    CASE
        WHEN Race IS NULL OR TRIM(Race) = '' THEN 'Unknown'
        WHEN LOWER(TRIM(Race)) = 'indian_asian' THEN 'Indian/Asian'
        ELSE INITCAP(TRIM(Race))
    END AS Race_Clean,
    CAST(Age AS INT) AS Age_Raw,
    CASE
        WHEN Age IS NULL OR Age <= 0 OR Age > 100 THEN 'Unknown / Invalid'
        WHEN Age < 18 THEN 'Under 18'
        WHEN Age BETWEEN 18 AND 24 THEN '18-24 (Gen Z)'
        WHEN Age BETWEEN 25 AND 34 THEN '25-34 (Young Adults)'
        WHEN Age BETWEEN 35 AND 44 THEN '35-44 (Mid-Career)'
        WHEN Age BETWEEN 45 AND 54 THEN '45-54 (Mature)'
        ELSE '55+ (Seniors)'
    END AS Age_Group,
    CASE
        WHEN Province IS NULL OR TRIM(Province) = '' THEN 'Unknown'
        WHEN TRIM(Province) = 'Kwazulu Natal' THEN 'KwaZulu-Natal'
        ELSE TRIM(Province)
    END AS Province_Clean
FROM brighttv.brighttv_bronze_user_profiles_raw.1795007642206_user_profiles;


-- MASTER GOLD FACT TABLE (JOINED VIEWERSHIP + PROFILES)

CREATE OR REPLACE TABLE brighttv.gold.fact_viewership_sast AS
SELECT
    v.UserID,
    v.Channel_Clean,
    v.Genre,
    v.RecordDate_UTC,
    v.RecordDate_SAST,
    v.Date_SAST,
    v.Month_SAST,
    v.DayOfWeek_SAST,
    v.DayNum_SAST,
    v.Hour_SAST,
    v.TimeSlot_SAST,
    v.Duration_Formatted,
    v.Duration_Sec,
    v.Duration_Min,
    v.Duration_Hrs,
    v.Is_Zero_Duration,
    CASE
        WHEN v.Duration_Sec = 0 THEN 'Zero-Duration / Failed Tune-In'
        ELSE 'Active Watch Session'
    END AS Session_Status,
    p.Gender_Clean,
    p.Race_Clean,
    p.Age_Raw AS Age,
    p.Age_Group,
    p.Province_Clean
FROM brighttv.brighttv_silver.brighttv_silver_viewership_cleaned v
LEFT JOIN brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned p
    ON v.UserID = p.UserID;


-- EXECUTIVE KPI SCORECARD & ACTIVATION FUNNEL

CREATE OR REPLACE VIEW brighttv.gold.vw_executive_kpis AS
SELECT
    (SELECT COUNT(DISTINCT UserID) FROM brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned) AS total_registered_profiles,
    COUNT(DISTINCT UserID) AS active_viewing_users,
    (SELECT COUNT(DISTINCT UserID) FROM brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned) - COUNT(DISTINCT UserID) AS dormant_users_zero_sessions,
    ROUND(COUNT(DISTINCT UserID) * 100.0 / (SELECT COUNT(DISTINCT UserID) FROM brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned), 2) AS activation_rate_pct,
    COUNT(*) AS total_cleaned_sessions,
    SUM(CASE WHEN Duration_Sec > 0 THEN 1 ELSE 0 END) AS active_watch_sessions,
    SUM(Is_Zero_Duration) AS zero_second_tune_ins,
    ROUND(SUM(Is_Zero_Duration) * 100.0 / COUNT(*), 2) AS zero_second_rate_pct,
    ROUND(SUM(Duration_Hrs), 2) AS total_watch_hours_sast,
    ROUND(AVG(Duration_Min), 2) AS avg_session_duration_min,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Duration_Min), 2) AS median_session_duration_min
FROM brighttv.gold.fact_viewership_sast;


-- MONTHLY GROWTH TRAJECTORY (Q1 2016 SAST)

CREATE OR REPLACE VIEW brighttv.gold.vw_monthly_trends_sast AS
SELECT
    Month_SAST,
    COUNT(*) AS sessions,
    COUNT(DISTINCT UserID) AS unique_viewers,
    ROUND(SUM(Duration_Hrs), 2) AS total_watch_hours,
    ROUND(AVG(Duration_Min), 2) AS avg_duration_min,
    SUM(Is_Zero_Duration) AS zero_sec_sessions
FROM brighttv.gold.fact_viewership_sast
GROUP BY Month_SAST
ORDER BY Month_SAST;


-- CHANNEL & GENRE PERFORMANCE MATRIX

CREATE OR REPLACE VIEW brighttv.gold.vw_channel_performance AS
SELECT
    Channel_Clean,
    Genre,
    COUNT(*) AS total_sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS session_share_pct,
    COUNT(DISTINCT UserID) AS unique_viewers,
    ROUND(SUM(Duration_Hrs), 2) AS total_watch_hours,
    ROUND(SUM(Duration_Hrs) * 100.0 / SUM(SUM(Duration_Hrs)) OVER (), 2) AS hours_share_pct,
    ROUND(AVG(Duration_Min), 2) AS avg_duration_min,
    SUM(Is_Zero_Duration) AS zero_sec_tune_ins,
    ROUND(SUM(Is_Zero_Duration) * 100.0 / COUNT(*), 2) AS zero_sec_rate_pct
FROM brighttv.gold.fact_viewership_sast
GROUP BY Channel_Clean, Genre
ORDER BY total_watch_hours DESC;


-- DAY OF WEEK & TIME SLOT CONSUMPTION 

CREATE OR REPLACE VIEW brighttv.gold.vw_day_and_timeslot_sast AS
SELECT
    DayNum_SAST,
    DayOfWeek_SAST,
    TimeSlot_SAST,
    Hour_SAST,
    Genre,
    COUNT(*) AS sessions,
    COUNT(DISTINCT UserID) AS unique_viewers,
    ROUND(SUM(Duration_Hrs), 2) AS total_watch_hours,
    ROUND(AVG(Duration_Min), 2) AS avg_duration_min
FROM brighttv.gold.fact_viewership_sast
GROUP BY DayNum_SAST, DayOfWeek_SAST, TimeSlot_SAST, Hour_SAST, Genre
ORDER BY DayNum_SAST, Hour_SAST;


-- DEMOGRAPHIC & PROVINCIAL SEGMENTATION

CREATE OR REPLACE VIEW brighttv.gold.vw_demographics_geo AS
SELECT
    Province_Clean,
    Age_Group,
    Gender_Clean,
    Race_Clean,
    COUNT(*) AS sessions,
    COUNT(DISTINCT UserID) AS active_users,
    ROUND(SUM(Duration_Hrs), 2) AS total_watch_hours,
    ROUND(AVG(Duration_Min), 2) AS avg_duration_min
FROM brighttv.gold.fact_viewership_sast
GROUP BY Province_Clean, Age_Group, Gender_Clean, Race_Clean;


-- CVM ACTIONABLE TARGET LIST — 989 DORMANT PROFILES (0 SESSIONS)

CREATE OR REPLACE VIEW brighttv.gold.vw_cvm_dormant_winback_list AS
SELECT
    p.UserID,
    p.Name_Clean,
    p.Surname_Clean,
    p.Email_Clean,
    p.Social_Handle_Clean,
    p.Gender_Clean,
    p.Race_Clean,
    p.Age_Raw AS Age,
    p.Age_Group,
    p.Province_Clean
FROM brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned p
LEFT JOIN brighttv.brighttv_silver.brighttv_silver_viewership_cleaned v
    ON p.UserID = v.UserID
WHERE v.UserID IS NULL;


-- CVM ACTIONABLE TARGET LIST — 268 USERS WITH ONLY 0-SECOND SESSIONS

CREATE OR REPLACE VIEW brighttv.gold.vw_cvm_failed_playback_users AS
SELECT
    f.UserID,
    p.Name_Clean,
    p.Surname_Clean,
    p.Email_Clean,
    p.Province_Clean,
    p.Age_Group,
    COUNT(*) AS failed_tune_in_attempts,
    MAX(f.RecordDate_SAST) AS last_attempt_sast
FROM brighttv.gold.fact_viewership_sast f
JOIN brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned p
    ON f.UserID = p.UserID
GROUP BY f.UserID, p.Name_Clean, p.Surname_Clean, p.Email_Clean, p.Province_Clean, p.Age_Group
HAVING MAX(f.Duration_Sec) = 0
ORDER BY failed_tune_in_attempts DESC;

-- Verify Executive KPIs

SELECT * FROM brighttv.gold.vw_executive_kpis;

-- Verify Day of Week Watch Hours (Confirms Monday = 114.90h vs Saturday = 296.02h)
SELECT
    DayNum_SAST,
    DayOfWeek_SAST,
    SUM(sessions) AS total_sessions,
    ROUND(SUM(total_watch_hours), 2) AS total_hours
FROM brighttv.gold.vw_day_and_timeslot_sast
GROUP BY DayNum_SAST, DayOfWeek_SAST
ORDER BY DayNum_SAST;

-- Combined Code

SELECT
    -- 1. USER PROFILE DIMENSIONS (From all 5,375 profiles)
    p.UserID,
    p.Name_Clean AS First_Name,
    p.Surname_Clean AS Surname,
    p.Email_Clean AS Email,
    p.Social_Handle_Clean AS Social_Media_Handle,
    p.Gender_Clean AS Gender,
    p.Race_Clean AS Race,
    p.Age_Raw AS Age,
    p.Age_Group,
    p.Province_Clean AS Province,

    -- 2. SUBSCRIBER ACTIVATION STATUS (Active vs. Dormant)
    CASE
        WHEN v.UserID IS NOT NULL THEN 'Active Viewer'
        ELSE 'Dormant / 0 Sessions'
    END AS Subscriber_Status,

    -- 3. VIEWERSHIP SESSION DIMENSIONS (SAST / UTC+2)

    COALESCE(v.Channel_Clean, 'No Session') AS Channel,
    COALESCE(v.Genre, 'No Session') AS Genre,
    v.RecordDate_UTC,
    v.RecordDate_SAST,
    v.Date_SAST,
    v.Month_SAST,
    v.DayOfWeek_SAST,
    v.DayNum_SAST,
    v.Hour_SAST,
    COALESCE(v.TimeSlot_SAST, 'No Session') AS Time_Slot_SAST,

    -- 4. SESSION QUALITY & CONSUMPTION METRICS
    
    CASE
        WHEN v.UserID IS NULL THEN 'No Watch Session'
        WHEN v.Duration_Sec = 0 THEN 'Zero-Duration / Failed Tune-In'
        ELSE 'Active Watch Session'
    END AS Session_Status,
    CASE WHEN v.UserID IS NOT NULL THEN 1 ELSE 0 END AS Session_Count,
    COALESCE(v.Is_Zero_Duration, 0) AS Zero_Sec_Count,
    COALESCE(v.Duration_Sec, 0) AS Duration_Sec,
    COALESCE(v.Duration_Min, 0.0) AS Duration_Min,
    COALESCE(v.Duration_Hrs, 0.0) AS Duration_Hrs

FROM brighttv.brighttv_silver.brighttv_silver_user_profiles_cleaned p
LEFT JOIN brighttv.brighttv_silver.brighttv_silver_viewership_cleaned v
    ON p.UserID = v.UserID;
