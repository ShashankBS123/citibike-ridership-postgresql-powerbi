-- Convert the raw January file into typed, analysis-ready records.
CREATE SCHEMA IF NOT EXISTS staging;

CREATE TABLE staging.citibike_trips_202401 AS
SELECT
    BTRIM(ride_id) AS ride_id,
    BTRIM(rideable_type) AS rideable_type,
    started_at::timestamp AS started_at,
    ended_at::timestamp AS ended_at,
    started_at::timestamp::date AS start_date,

    NULLIF(BTRIM(start_station_name), '') AS start_station_name,
    NULLIF(BTRIM(start_station_id), '') AS start_station_id,
    NULLIF(BTRIM(end_station_name), '') AS end_station_name,
    NULLIF(BTRIM(end_station_id), '') AS end_station_id,

    NULLIF(BTRIM(start_lat), '')::numeric AS start_lat,
    NULLIF(BTRIM(start_lng), '')::numeric AS start_lng,
    NULLIF(BTRIM(end_lat), '')::numeric AS end_lat,
    NULLIF(BTRIM(end_lng), '')::numeric AS end_lng,

    BTRIM(member_casual) AS member_casual,

    ROUND(
        (
            EXTRACT(EPOCH FROM (
                ended_at::timestamp - started_at::timestamp
            )) / 60.0
        )::numeric,
        2
    ) AS duration_minutes,

    (ended_at::timestamp - started_at::timestamp > INTERVAL '24 hours')
        AS over_24_hours,

    (
        started_at::timestamp::date < DATE '2024-01-01'
        OR started_at::timestamp::date >= DATE '2024-02-01'
    ) AS outside_january

FROM raw.citibike_trips_202401;

ALTER TABLE staging.citibike_trips_202401
ADD PRIMARY KEY (ride_id);


SELECT
    COUNT(*) AS staging_rows,
    COUNT(ride_id) AS non_null_ride_ids,
    COUNT(DISTINCT ride_id) AS distinct_ride_ids,
    COUNT(*) FILTER (WHERE over_24_hours) AS long_ride_rows,
    COUNT(*) FILTER (WHERE outside_january) AS outside_january_rows
FROM staging.citibike_trips_202401;


SELECT
    start_date,
    member_casual,
    COUNT(*) AS ride_count,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_minutes
FROM staging.citibike_trips_202401
WHERE start_date >= DATE '2024-01-01'
  AND start_date < DATE '2024-02-01'
GROUP BY start_date, member_casual
ORDER BY start_date, member_casual;


SELECT
    CASE
        WHEN EXTRACT(ISODOW FROM start_date) IN (6, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    member_casual,
    COUNT(*) AS ride_count,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_minutes
FROM staging.citibike_trips_202401
WHERE start_date >= DATE '2024-01-01'
  AND start_date < DATE '2024-02-01'
GROUP BY day_type, member_casual
ORDER BY day_type, member_casual;

SELECT
    member_casual,
    rideable_type,
    COUNT(*) AS ride_count,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (PARTITION BY member_casual),
        2
    ) AS pct_of_rider_type,
    ROUND(AVG(duration_minutes), 2) AS avg_duration_minutes
FROM staging.citibike_trips_202401
WHERE start_date >= DATE '2024-01-01'
  AND start_date < DATE '2024-02-01'
GROUP BY member_casual, rideable_type
ORDER BY member_casual, rideable_type;


WITH rides_by_period AS (
    SELECT
        member_casual,
        CASE
            WHEN EXTRACT(HOUR FROM started_at) BETWEEN 6 AND 11
                THEN 'Morning (6 AM–11:59 AM)'
            WHEN EXTRACT(HOUR FROM started_at) BETWEEN 12 AND 16
                THEN 'Afternoon (12 PM–4:59 PM)'
            WHEN EXTRACT(HOUR FROM started_at) BETWEEN 17 AND 20
                THEN 'Evening (5 PM–8:59 PM)'
            ELSE 'Night (9 PM–5:59 AM)'
        END AS time_period,
        COUNT(*) AS ride_count
    FROM staging.citibike_trips_202401
    WHERE start_date >= DATE '2024-01-01'
      AND start_date < DATE '2024-02-01'
    GROUP BY member_casual, time_period
)
SELECT
    member_casual,
    time_period,
    ride_count,
    ROUND(
        100.0 * ride_count /
        SUM(ride_count) OVER (PARTITION BY member_casual),
        2
    ) AS pct_of_rider_type
FROM rides_by_period
ORDER BY member_casual, time_period;

SELECT
    start_station_id,
    start_station_name,
    COUNT(*) AS ride_count
FROM staging.citibike_trips_202401
WHERE start_date >= DATE '2024-01-01'
  AND start_date < DATE '2024-02-01'
  AND start_station_id IS NOT NULL
  AND start_station_name IS NOT NULL
GROUP BY start_station_id, start_station_name
ORDER BY ride_count DESC
LIMIT 10;

WITH top_stations AS (
    SELECT
        start_station_id,
        start_station_name,
        COUNT(*) AS total_rides
    FROM staging.citibike_trips_202401
    WHERE start_date >= DATE '2024-01-01'
      AND start_date < DATE '2024-02-01'
      AND start_station_id IS NOT NULL
      AND start_station_name IS NOT NULL
    GROUP BY start_station_id, start_station_name
    ORDER BY total_rides DESC
    LIMIT 10
)
SELECT
    ts.start_station_name,
    COUNT(*) FILTER (WHERE s.member_casual = 'member') AS member_rides,
    COUNT(*) FILTER (WHERE s.member_casual = 'casual') AS casual_rides,
    COUNT(*) AS total_rides
FROM top_stations AS ts
JOIN staging.citibike_trips_202401 AS s
  ON s.start_station_id = ts.start_station_id
 AND s.start_station_name = ts.start_station_name
WHERE s.start_date >= DATE '2024-01-01'
  AND s.start_date < DATE '2024-02-01'
GROUP BY ts.start_station_name
ORDER BY total_rides DESC;


WITH station_rides AS (
    SELECT
        member_casual,
        start_station_id,
        start_station_name,
        COUNT(*) AS ride_count
    FROM staging.citibike_trips_202401
    WHERE start_date >= DATE '2024-01-01'
      AND start_date < DATE '2024-02-01'
      AND start_station_id IS NOT NULL
      AND start_station_name IS NOT NULL
    GROUP BY member_casual, start_station_id, start_station_name
),
ranked_stations AS (
    SELECT
        member_casual,
        start_station_id,
        start_station_name,
        ride_count,
        ROW_NUMBER() OVER (
            PARTITION BY member_casual
            ORDER BY ride_count DESC
        ) AS station_rank
    FROM station_rides
)
SELECT
    member_casual,
    station_rank,
    start_station_name,
    ride_count
FROM ranked_stations
WHERE station_rank <= 5
ORDER BY member_casual, station_rank;



