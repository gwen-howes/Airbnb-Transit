# Database views for the backend

This document describes the views in the schema `api` of the database `SDB2627`. They are everything the backend needs to read: each view combines Berlin and Amsterdam, and all spatial work, such as distances and the assignment of listings to neighbourhoods, is already done in the database. The backend only selects from these views and filters them with ordinary `WHERE` conditions. How the results were computed is explained in [the analysis document](../docs/analysis.md).

## Conventions that apply to every view

- **City.** Every view that holds data for both cities has a text column `city` with the value `'berlin'` or `'amsterdam'`.
- **Geometry.** Every geometry column is called `geom` and uses EPSG:4326 (longitude and latitude in degrees), which is what web maps such as Leaflet expect.
- **Distances** are in metres, measured in a straight line.
- **Prices** are per night in euros.
- **Empty values (`NULL`)** mean that a value is not known. The meaning of each case is given in the column descriptions below.
- **The source** of the listings and neighbourhoods is Inside Airbnb, and the source of the stops and city boundaries is OpenStreetMap. Both must be named wherever the data is shown, as described in the main README.

## `api.listings`

One row per Airbnb listing: 12,376 in Berlin and 10,612 in Amsterdam. The geometry is a point.

| Column | Type | Meaning |
|---|---|---|
| `city` | text | `'berlin'` or `'amsterdam'` |
| `id` | bigint | Inside Airbnb's listing id, unique within each city |
| `name` | character varying | Title of the listing |
| `listing_url` | character varying | Link to the listing on Airbnb |
| `neighbourhood` | character varying | Inside Airbnb's neighbourhood name, the same as in `api.neighbourhoods` |
| `property_type` | character varying | Self-selected type of property, for example `Entire rental unit` or `Private room in rental unit` |
| `room_type` | character varying | One of `Entire home/apt`, `Private room`, `Shared room` and `Hotel room` |
| `accommodates` | integer | Number of guests |
| `bedrooms`, `beds` | integer | Number of bedrooms and beds, empty if not given |
| `price_eur` | numeric | Price per night in euros, empty for listings without a price, which are mostly not bookable |
| `minimum_nights` | integer | Minimum length of stay |
| `availability_365` | integer | Days the listing can be booked in the next 365 days |
| `number_of_reviews` | integer | Number of reviews in total |
| `reviews_last_12_months` | integer | Number of reviews in the last twelve months |
| `review_score` | double precision | Overall rating out of 5, empty if the listing has no reviews |
| `last_review` | date | Date of the latest review, empty if there is none |
| `estimated_occupancy_days` | integer | Inside Airbnb's estimate of booked nights in the last year |
| `host_listings_count` | integer | Number of listings of the same host in the city |
| `nearest_stop_m` | double precision | Distance to the nearest stop of any mode, empty if there is none within 2,000 m |
| `nearest_rail_m` | double precision | Distance to the nearest `subway`, `light_rail` or `train` stop, empty if there is none within 2,000 m |
| `stops_within_400m` | integer | Number of differently named stops within 400 m |
| `stops_within_800m` | integer | Number of differently named stops within 800 m |
| `geom` | geometry (Point) | Location of the listing |

## `api.stops`

One row per public transport stop: 10,472 in Berlin and 2,907 in Amsterdam. The geometry is a point. One real stop can appear as several points, for example one for each platform.

| Column | Type | Meaning |
|---|---|---|
| `city` | text | `'berlin'` or `'amsterdam'` |
| `osm_id` | character varying | Id of the point in OpenStreetMap |
| `name` | character varying | Name of the stop, empty for a few unnamed stops |
| `mode` | character varying | One of `bus`, `tram`, `subway` (U-Bahn or metro), `light_rail` (S-Bahn), `train`, `ferry` and `unknown` |
| `geom` | geometry (Point) | Location of the stop |

## `api.neighbourhoods`

One row per Inside Airbnb neighbourhood: 138 in Berlin and 22 in Amsterdam. The geometry is a multipolygon, suitable for a map in which each neighbourhood is coloured by one of its values.

| Column | Type | Meaning |
|---|---|---|
| `city` | text | `'berlin'` or `'amsterdam'` |
| `neighbourhood` | character varying | Name of the neighbourhood |
| `district` | character varying | Berlin district, empty for Amsterdam |
| `area_km2` | double precision | Area in km² |
| `population` | double precision | Number of residents, with decimals, because small statistical areas were split by surface |
| `listings` | bigint | Number of listings inside the neighbourhood |
| `entire_homes` | bigint | Number of those listings that are entire homes or flats |
| `avg_price_eur` | numeric | Average price per night of listings up to €1,000, empty if the neighbourhood has none |
| `avg_nearest_stop_m` | double precision | Average distance from its listings to the nearest stop |
| `avg_nearest_rail_m` | double precision | Average distance from its listings to the nearest rail stop |
| `stops` | bigint | Number of stops inside the neighbourhood |
| `listings_per_km2` | double precision | Listings per km² |
| `listings_per_1000_residents` | double precision | Listings per 1,000 residents |
| `stops_per_km2` | double precision | Stops per km² |
| `geom` | geometry (MultiPolygon) | Shape of the neighbourhood |

The share of entire homes is not stored, because a neighbourhood without listings would divide by zero. It can be computed in the backend as `entire_homes / listings` wherever `listings` is greater than zero.

## `api.city_boundaries`

One row per city with its outline, as a multipolygon.

| Column | Type | Meaning |
|---|---|---|
| `city` | text | `'berlin'` or `'amsterdam'` |
| `name` | character varying | `Berlin` or `Amsterdam` |
| `area_km2` | double precision | Area of the city in km² |
| `geom` | geometry (MultiPolygon) | Outline of the city |

## `api.price_by_distance_band` and `api.price_by_rail_distance_band`

Average prices by distance band, for charts. The first view uses the distance to the nearest stop of any mode, and the second the distance to the nearest rail stop. Both leave out listings above €1,000 and listings with no stop in the search distance. Both views have the same columns:

| Column | Type | Meaning |
|---|---|---|
| `city` | text | `'berlin'` or `'amsterdam'` |
| `band` | character varying | Name of the band, for example `0-200 m` or `0-400 m` |
| `sort_order` | integer | Order of the bands from near to far, for sorting |
| `room_type` | character varying | A room type, or `All` for all room types together |
| `listings` | bigint | Number of listings in the band |
| `listings_with_price` | bigint | Number of those listings that have a price |
| `avg_price_eur` | numeric | Average price per night |

## `api.distance_bands` and `api.rail_distance_bands`

The limits of the bands used by the two price views, for a legend. A distance belongs to a band if it is at least `min_m` and less than `max_m`.

| Column | Type | Meaning |
|---|---|---|
| `band` | character varying | Name of the band |
| `sort_order` | integer | Order from near to far |
| `min_m` | double precision | Lower limit in metres, included |
| `max_m` | double precision | Upper limit in metres, not included |

## Example queries

Private rooms in Berlin for up to €100 a night within 400 m of a rail stop:

    SELECT id, name, price_eur, nearest_rail_m, geom
    FROM api.listings
    WHERE city = 'berlin'
      AND room_type = 'Private room'
      AND price_eur <= 100
      AND nearest_rail_m <= 400;

Amsterdam's neighbourhoods with their listings per 1,000 residents, for a coloured map:

    SELECT neighbourhood, listings_per_1000_residents, geom
    FROM api.neighbourhoods
    WHERE city = 'amsterdam';

The average price by distance to rail in Berlin for all room types, for a chart:

    SELECT band, listings, avg_price_eur
    FROM api.price_by_rail_distance_band
    WHERE city = 'berlin' AND room_type = 'All'
    ORDER BY sort_order;

All U-Bahn and S-Bahn stops in Berlin:

    SELECT name, mode, geom
    FROM api.stops
    WHERE city = 'berlin' AND mode IN ('subway', 'light_rail');

## Getting the database

The database is shared as one file, `airbnb_transit_sdb2627.dump` (about 5.5 MB). It holds the four clean schemas `berlin`, `amsterdam`, `analysis` and `api`, which contain all the tables behind the views above. The raw import tables are not included, because the views do not need them. The file was made with `pg_dump` in PostgreSQL's custom format, and its restore was tested on an empty database with the same results as the original.

To load it, you need PostgreSQL with PostGIS. If you already have the database `SDB2627` with PostGIS from Task 2 of the project, skip the first two commands. Otherwise, create the database and enable PostGIS:

    psql -h localhost -U postgres -c "CREATE DATABASE \"SDB2627\";"
    psql -h localhost -U postgres -d SDB2627 -c "CREATE EXTENSION postgis;"

Then load the file:

    pg_restore -h localhost -U postgres -d SDB2627 --no-owner airbnb_transit_sdb2627.dump

`--no-owner` makes the tables belong to the user who restores them, so the command also works if your PostgreSQL user has a different name than `postgres`. On Windows, `psql` and `pg_restore` are in the `bin` folder of the PostgreSQL installation, for example `C:\Program Files\PostgreSQL\19\bin`. To check the result, run `database/checks/check_api_views.sql`, which lists all views with their columns.

If the data changes later, a new dump can be made from the full database with:

    pg_dump -h localhost -U postgres -d SDB2627 -n berlin -n amsterdam -n analysis -n api -Fc -f airbnb_transit_sdb2627.dump
