-- Checks the import of the Inside Airbnb files for Berlin and Amsterdam:
-- geometry type and coordinate system, number of rows, listings without a point,
-- invalid neighbourhood shapes, and the types GDAL chose for the columns we use.
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Geometry type and coordinate system of the four raw tables.
SELECT f_table_schema, f_table_name, type, srid
FROM geometry_columns
WHERE f_table_schema IN ('airbnb_berlin', 'airbnb_amsterdam')
ORDER BY f_table_schema, f_table_name;

-- Number of listings per city.
SELECT 'berlin' AS city, count(*) AS listings FROM airbnb_berlin.listings
UNION
SELECT 'amsterdam', count(*) FROM airbnb_amsterdam.listings;

-- Listings without a point.
SELECT 'berlin' AS city, count(*) AS listings_without_point FROM airbnb_berlin.listings WHERE geom IS NULL
UNION
SELECT 'amsterdam', count(*) FROM airbnb_amsterdam.listings WHERE geom IS NULL;

-- Number of neighbourhoods per city.
SELECT 'berlin' AS city, count(*) AS neighbourhoods FROM airbnb_berlin.neighbourhoods
UNION
SELECT 'amsterdam', count(*) FROM airbnb_amsterdam.neighbourhoods;

-- Neighbourhood shapes that are not valid.
SELECT 'berlin' AS city, count(*) AS invalid_neighbourhoods FROM airbnb_berlin.neighbourhoods WHERE NOT ST_IsValid(geom)
UNION
SELECT 'amsterdam', count(*) FROM airbnb_amsterdam.neighbourhoods WHERE NOT ST_IsValid(geom);

-- Types of the listing columns that the cleaning scripts use.
SELECT column_name, table_schema, data_type
FROM information_schema.columns
WHERE table_schema IN ('airbnb_berlin', 'airbnb_amsterdam')
  AND table_name = 'listings'
  AND column_name IN ('id', 'price', 'accommodates', 'bedrooms', 'beds', 'minimum_nights',
                      'availability_365', 'number_of_reviews', 'number_of_reviews_ltm',
                      'review_scores_rating', 'last_review', 'estimated_occupancy_l365d',
                      'calculated_host_listings_count')
ORDER BY column_name, table_schema;
