-- Checks the import of the Berlin OSM extract: geometry type, coordinate system
-- and number of rows of each table in the schema osm_berlin.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

SELECT f_table_name, type, srid
FROM geometry_columns
WHERE f_table_schema = 'osm_berlin'
ORDER BY f_table_name;

SELECT 'points' AS layer, count(*) FROM osm_berlin.points
UNION ALL SELECT 'lines', count(*) FROM osm_berlin.lines
UNION ALL SELECT 'multilinestrings', count(*) FROM osm_berlin.multilinestrings
UNION ALL SELECT 'multipolygons', count(*) FROM osm_berlin.multipolygons
UNION ALL SELECT 'other_relations', count(*) FROM osm_berlin.other_relations;
