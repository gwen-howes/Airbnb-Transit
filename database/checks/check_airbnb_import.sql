-- Checks the import of the Inside Airbnb files for Berlin and Amsterdam:
-- geometry type and coordinate system, number of rows, listings without a point,
-- and invalid neighbourhood shapes.
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Geometry type and coordinate system of the four raw tables.
SELECT f_table_schema, f_table_name, type, srid
FROM geometry_columns
WHERE f_table_schema IN ('airbnb_berlin', 'airbnb_amsterdam')
ORDER BY f_table_schema, f_table_name;

-- Number of listings, and how many of them have no point.
SELECT 'berlin' AS city, count(*) AS listings, count(*) FILTER (WHERE geom IS NULL) AS without_point
FROM airbnb_berlin.listings
UNION ALL
SELECT 'amsterdam', count(*), count(*) FILTER (WHERE geom IS NULL)
FROM airbnb_amsterdam.listings;

-- Number of neighbourhoods, and how many of their shapes are invalid.
SELECT 'berlin' AS city, count(*) AS neighbourhoods, count(*) FILTER (WHERE NOT ST_IsValid(geom)) AS invalid
FROM airbnb_berlin.neighbourhoods
UNION ALL
SELECT 'amsterdam', count(*), count(*) FILTER (WHERE NOT ST_IsValid(geom))
FROM airbnb_amsterdam.neighbourhoods;
