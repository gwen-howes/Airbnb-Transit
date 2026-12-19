-- Checks the import of the Noord-Holland OSM extract: geometry type, coordinate system
-- and number of rows of each table in the schema osm_amsterdam.
-- Run after the Noord-Holland OSM import described in docs/amsterdam_data_preparation.md.

SET client_encoding TO 'UTF8';

SELECT f_table_name, type, srid
FROM geometry_columns
WHERE f_table_schema = 'osm_amsterdam'
ORDER BY f_table_name;

SELECT 'points' AS layer, count(*) FROM osm_amsterdam.points
UNION ALL SELECT 'lines', count(*) FROM osm_amsterdam.lines
UNION ALL SELECT 'multilinestrings', count(*) FROM osm_amsterdam.multilinestrings
UNION ALL SELECT 'multipolygons', count(*) FROM osm_amsterdam.multipolygons
UNION ALL SELECT 'other_relations', count(*) FROM osm_amsterdam.other_relations;
