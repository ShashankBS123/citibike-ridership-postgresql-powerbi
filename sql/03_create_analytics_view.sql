-- Create a Power BI-ready view of rides that started in January 2024.
CREATE SCHEMA IF NOT EXISTS analytics;

CREATE OR REPLACE VIEW analytics.vw_citibike_trips_202401 AS
SELECT
    ride_id,
    rideable_type,
    started_at,
    ended_at,
    start_date,

    TO_CHAR(started_at, 'FMDay') AS day_name,
    EXTRACT(ISODOW FROM started_at)::integer AS day_of_week_number,

    CASE
        WHEN EXTRACT(ISODOW FROM started_at) IN (6, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,

    EXTRACT(HOUR FROM started_at)::integer AS start_hour,

    CASE
        WHEN EXTRACT(HOUR FROM started_at) BETWEEN 6 AND 11
            THEN 'Morning'
        WHEN EXTRACT(HOUR FROM started_at) BETWEEN 12 AND 16
            THEN 'Afternoon'
        WHEN EXTRACT(HOUR FROM started_at) BETWEEN 17 AND 20
            THEN 'Evening'
        ELSE 'Night'
    END AS time_period,

    start_station_id,
    start_station_name,
    end_station_id,
    end_station_name,
    start_lat,
    start_lng,
    end_lat,
    end_lng,
    member_casual,
    duration_minutes,
    over_24_hours
FROM staging.citibike_trips_202401
WHERE start_date >= DATE '2024-01-01'
  AND start_date < DATE '2024-02-01';


SELECT
    COUNT(*) AS january_view_rows,
    COUNT(DISTINCT ride_id) AS distinct_ride_ids,
    MIN(start_date) AS first_start_date,
    MAX(start_date) AS last_start_date,
    COUNT(*) FILTER (WHERE over_24_hours) AS rides_over_24_hours
FROM analytics.vw_citibike_trips_202401;