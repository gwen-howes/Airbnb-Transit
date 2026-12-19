-- First look at the raw Berlin points table: its columns with their types, its indexes,
-- and the points of one real bus stop, Robert-Lück-Straße.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Columns and their types, from the standard view information_schema.columns.
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'osm_berlin' AND table_name = 'points'
ORDER BY ordinal_position;

-- Indexes on the table, including the spatial GiST index on geom.
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'osm_berlin' AND tablename = 'points';

-- The points of one bus stop, with their tag columns and the remaining tags in other_tags.
SELECT osm_id, name, highway, public_transport, bus, other_tags, ST_AsText(geom) AS geom_text
FROM osm_berlin.points
WHERE name = 'Robert-Lück-Straße';
