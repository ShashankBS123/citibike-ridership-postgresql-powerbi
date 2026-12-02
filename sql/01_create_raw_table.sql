CREATE SCHEMA IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.citibike_trips_202401 (
    ride_id TEXT,
    rideable_type TEXT,
    started_at TEXT,
    ended_at TEXT,
    start_station_name TEXT,
    start_station_id TEXT,
    end_station_name TEXT,
    end_station_id TEXT,
    start_lat TEXT,
    start_lng TEXT,
    end_lat TEXT,
    end_lng TEXT,
    member_casual TEXT
);

SELECT COUNT(*)
FROM raw.citibike_trips_202401;

SELECT 
	COUNT(*) AS total_rows,
	COUNT(ride_id) AS non_null_ride_ids,
	COUNT(DISTINCT(ride_id)) AS distinct_ride_ids,
	COUNT(*) - COUNT(ride_id) AS missing_ride_ids,
	COUNT(ride_id) - COUNT(DISTINCT(ride_id)) AS duplicate_id_rows 
FROM raw.citibike_trips_202401;


SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (
        WHERE started_at IS NULL OR BTRIM(started_at) = ''
    ) AS missing_started_at,
    COUNT(*) FILTER (
        WHERE ended_at IS NULL OR BTRIM(ended_at) = ''
    ) AS missing_ended_at,
    COUNT(*) FILTER (
        WHERE start_station_id IS NULL OR BTRIM(start_station_id) = ''
    ) AS missing_start_station_id,
    COUNT(*) FILTER (
        WHERE end_station_id IS NULL OR BTRIM(end_station_id) = ''
    ) AS missing_end_station_id,
    COUNT(*) FILTER (
        WHERE start_lat IS NULL OR BTRIM(start_lat) = ''
           OR start_lng IS NULL OR BTRIM(start_lng) = ''
    ) AS missing_start_coordinates,
    COUNT(*) FILTER (
        WHERE end_lat IS NULL OR BTRIM(end_lat) = ''
           OR end_lng IS NULL OR BTRIM(end_lng) = ''
    ) AS missing_end_coordinates
FROM raw.citibike_trips_202401;



SELECT
    COUNT(*) FILTER (
        WHERE (start_station_id IS NULL OR BTRIM(start_station_id) = '')
          AND (start_lat IS NULL OR BTRIM(start_lat) = ''
            OR start_lng IS NULL OR BTRIM(start_lng) = '')
    ) AS start_id_and_coordinates_missing,
    COUNT(*) FILTER (
        WHERE (start_station_id IS NULL OR BTRIM(start_station_id) = '')
          AND start_lat IS NOT NULL AND BTRIM(start_lat) <> ''
          AND start_lng IS NOT NULL AND BTRIM(start_lng) <> ''
    ) AS start_id_missing_coordinates_present,
    COUNT(*) FILTER (
        WHERE start_station_id IS NOT NULL AND BTRIM(start_station_id) <> ''
          AND (start_lat IS NULL OR BTRIM(start_lat) = ''
            OR start_lng IS NULL OR BTRIM(start_lng) = '')
    ) AS start_id_present_coordinates_missing,

    COUNT(*) FILTER (
        WHERE (end_station_id IS NULL OR BTRIM(end_station_id) = '')
          AND (end_lat IS NULL OR BTRIM(end_lat) = ''
            OR end_lng IS NULL OR BTRIM(end_lng) = '')
    ) AS end_id_and_coordinates_missing,
    COUNT(*) FILTER (
        WHERE (end_station_id IS NULL OR BTRIM(end_station_id) = '')
          AND end_lat IS NOT NULL AND BTRIM(end_lat) <> ''
          AND end_lng IS NOT NULL AND BTRIM(end_lng) <> ''
    ) AS end_id_missing_coordinates_present,
    COUNT(*) FILTER (
        WHERE end_station_id IS NOT NULL AND BTRIM(end_station_id) <> ''
          AND (end_lat IS NULL OR BTRIM(end_lat) = ''
            OR end_lng IS NULL OR BTRIM(end_lng) = '')
    ) AS end_id_present_coordinates_missing
FROM raw.citibike_trips_202401;


SELECT
    ride_id,
    rideable_type,
    started_at,
    ended_at,
    start_station_id,
    end_station_id,
    member_casual
FROM raw.citibike_trips_202401
LIMIT 5;

SELECT
    'rideable_type' AS field,
    rideable_type AS value,
    COUNT(*) AS ride_rows
FROM raw.citibike_trips_202401
GROUP BY rideable_type

UNION ALL

SELECT
    'member_casual' AS field,
    member_casual AS value,
    COUNT(*) AS ride_rows
FROM raw.citibike_trips_202401
GROUP BY member_casual

ORDER BY field, value;


WITH ride_durations AS (
    SELECT
        started_at::timestamp AS start_time,
        ended_at::timestamp AS end_time,
        EXTRACT(EPOCH FROM (
            ended_at::timestamp - started_at::timestamp
        )) / 60.0 AS duration_minutes
    FROM raw.citibike_trips_202401
)
SELECT
    MIN(start_time)::date AS first_trip_date,
    MAX(start_time)::date AS last_trip_date,
    ROUND(MIN(duration_minutes)::numeric, 2) AS shortest_minutes,
    ROUND(AVG(duration_minutes)::numeric, 2) AS average_minutes,
    ROUND(MAX(duration_minutes)::numeric, 2) AS longest_minutes,
    COUNT(*) FILTER (WHERE duration_minutes <= 0) AS nonpositive_duration_rows,
    COUNT(*) FILTER (WHERE duration_minutes > 1440) AS over_24_hours_rows
FROM ride_durations;


SELECT
    COUNT(*) FILTER (
        WHERE started_at::timestamp < TIMESTAMP '2024-01-01 00:00:00'
    ) AS started_before_january,
    COUNT(*) FILTER (
        WHERE ended_at::timestamp >= TIMESTAMP '2024-02-01 00:00:00'
    ) AS ended_in_february
FROM raw.citibike_trips_202401;

SELECT
    member_casual,
    rideable_type,
    COUNT(*) AS rides_over_24_hours,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (
            ended_at::timestamp - started_at::timestamp
        )) / 60.0)::numeric,
        2
    ) AS average_minutes,
    ROUND(
        MAX(EXTRACT(EPOCH FROM (
            ended_at::timestamp - started_at::timestamp
        )) / 60.0)::numeric,
        2
    ) AS longest_minutes
FROM raw.citibike_trips_202401
WHERE ended_at::timestamp - started_at::timestamp > INTERVAL '24 hours'
GROUP BY member_casual, rideable_type
ORDER BY rides_over_24_hours DESC;

WITH long_rides AS (
    SELECT
        EXTRACT(EPOCH FROM (
            ended_at::timestamp - started_at::timestamp
        )) / 60.0 AS duration_minutes
    FROM raw.citibike_trips_202401
    WHERE ended_at::timestamp - started_at::timestamp > INTERVAL '24 hours'
)
SELECT
    CASE
        WHEN duration_minutes < 1470 THEN '24 to under 24.5 hours'
        WHEN duration_minutes < 1500 THEN '24.5 to under 25 hours'
        ELSE '25 hours or more'
    END AS duration_band,
    COUNT(*) AS ride_count,
    ROUND(MIN(duration_minutes)::numeric, 2) AS shortest_minutes,
    ROUND(MAX(duration_minutes)::numeric, 2) AS longest_minutes
FROM long_rides
GROUP BY duration_band
ORDER BY duration_band;