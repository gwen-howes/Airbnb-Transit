-- First look at the raw Berlin points table: its columns with their types, its indexes,
-- and ten sample rows that OSM marks as a bus stop or as public transport.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Columns and their types, for example geometry(Point,4326) for geom.
SELECT a.attname AS column_name,
       format_type(a.atttypid, a.atttypmod) AS column_type
FROM pg_attribute AS a
WHERE a.attrelid = 'osm_berlin.points'::regclass
  AND a.attnum > 0
  AND NOT a.attisdropped
ORDER BY a.attnum;

-- Indexes on the table, including the spatial GiST index on geom.
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'osm_berlin' AND tablename = 'points';

-- Ten sample stops.
SELECT osm_id, name, highway, other_tags, ST_AsText(geom) AS geom_text
FROM osm_berlin.points
WHERE highway = 'bus_stop' OR other_tags LIKE '%public_transport%'
LIMIT 10;
