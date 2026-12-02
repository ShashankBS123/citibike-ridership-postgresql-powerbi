# Citi Bike Ridership Analysis — January 2024

A portfolio project combining PostgreSQL and Power BI to clean, validate, analyze, and present Citi Bike trip data for January 2024. The work uses SQL for the raw-to-analytics pipeline and Power BI for an interactive report.

## Project overview

The report is organized into three pages:

- **Ridership Overview** — total rides, average duration for rides up to 24 hours, member share, and daily ride volume by rider type.
- **Station Activity** — top 10 starting stations by ride count, a rider-type filter, the number of distinct starting station IDs, and the number of rides with a missing start-station ID. Both station cards respond to the rider-type filter. The report abbreviates these card values (for example, `2K` and `1K`); the underlying counts are exact.
- **Rider Behaviour** — bike-type mix, average ride duration by rider type, ride volume by bike type and rider type, average rides by weekday, and ride starts by hour.

## Key findings

- The January-start cohort contains **1,887,675 rides**.
- Members account for **89.0%** of rides.
- Average ride duration is **11.0 minutes** when rides longer than 24 hours are excluded.
- Electric bikes are the most-used bike type for both rider groups.
- The leading starting station in the full cohort is **W 21 St & 6 Ave**; the most-used casual starting station is **7 Ave & Central Park South**.
- **1,160 rides** in the January-start cohort have a missing starting-station ID. The Station Activity card rounds this to `1K` for display.

These figures describe this dataset and time period only. They should not be generalized to other months or cities.

## Data source and scope

The source is Citi Bike's publicly published trip history: [Citi Bike System Data](https://citibikenyc.com/system-data). Download the January 2024 trip-history archive and extract both CSV files. Citi Bike splits months above one million rides into multiple CSV files; combine both files when loading the raw table. See Citi Bike's [Data Sharing Policy](https://citibikenyc.com/data-sharing-policy).

The model includes rides whose **start date** is from 2024-01-01 through 2024-01-31. The raw January archive contains 1,888,085 rows; 410 rides started outside January and are excluded from the analytics view. The analytics view therefore contains 1,887,675 rows. The raw-file checks found no missing or duplicate ride IDs. Rides longer than 24 hours remain in ride counts, but are excluded from average-duration measures to avoid a small number of extreme durations distorting typical ride time. Station rankings exclude records without a usable station ID/name.

Raw CSVs are deliberately not included in this repository. Download them from the source link above and keep them local; this avoids committing a large source dataset and follows the source's terms for redistributing data.

## Repository structure

```text
.
├── README.md
├── .gitignore
├── sql/
│   ├── 01_create_raw_table.sql
│   ├── 02_create_staging_table.sql
│   └── 03_create_analytics_view.sql
├── data/
│   └── raw/                 # Download and extract locally; not committed
└── Bi Project 4.pbix        # Distribute as a GitHub Release asset
```

## Rebuild the data pipeline

Requirements: PostgreSQL, pgAdmin or another SQL client, and Power BI Desktop.

1. Create a PostgreSQL database named `citibike_analysis` and connect to it.
2. Run `sql/01_create_raw_table.sql` to create the `raw` schema and raw table.
3. Import both extracted January CSVs into `raw.citibike_trips_202401`, appending the second CSV to the first. Run the included raw-table QA queries and confirm the ride ID counts.
4. Run `sql/02_create_staging_table.sql` to trim text, convert timestamps and coordinates to typed values, calculate duration and quality flags, and run the staging checks. This script creates the staging table; before rerunning it, drop `staging.citibike_trips_202401` so the table can be rebuilt cleanly.
5. Run `sql/03_create_analytics_view.sql` to create `analytics.vw_citibike_trips_202401` and verify its row count and date range.
6. Open the Power BI report. Its imported January snapshot is embedded in the PBIX. To refresh the source, connect to PostgreSQL at `localhost:5432`, database `citibike_analysis`, and select `analytics.vw_citibike_trips_202401`. PostgreSQL credentials are local and are not stored in this repository.

## Power BI notes

- **Total Rides** counts rows in the January-start analytics view.
- **Average Duration (≤24h)** averages ride duration after excluding rides flagged as longer than 24 hours.
- **Member Ride Share** is member rides divided by all rides in the current filter context.
- Station counts use distinct nonblank station IDs. The top 10 station chart is controlled by the Rider Type slicer, and its horizontal axis is labeled **Total Rides**.
- The hourly chart uses 24-hour values: hour `0` means 12 AM, and hour `12` means 12 PM.

## Downloading the Power BI report

The PBIX is about 111 MiB. GitHub blocks regular Git files above 100 MiB, and browser uploads are limited to 25 MiB. Attach the PBIX as a **GitHub Release asset** instead; individual release assets can be up to 2 GiB. After publishing a release, replace this sentence with its direct download link. See GitHub's [repository limits](https://docs.github.com/en/repositories/creating-and-managing-repositories/repository-limits), [browser upload limits](https://docs.github.com/en/repositories/working-with-files/managing-files/adding-a-file-to-a-repository), and [release asset limits](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases).

## Tools

- PostgreSQL
- Power BI Desktop
- SQL (data validation, staging transformations, aggregation, and analytics view)
- DAX (interactive measures)

## Limitations

- This is a one-month snapshot, not a year-round or citywide comparison.
- Some trips have missing station IDs/names, so station rankings cover only records with usable station details.
- Average duration excludes rides over 24 hours; ride counts still include those rides.
- Refresh requires a PostgreSQL instance containing the SQL-built analytics view. The imported PBIX snapshot can be opened without a live database connection, but refresh cannot.
