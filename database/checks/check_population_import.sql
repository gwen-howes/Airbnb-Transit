-- Checks the import of the population data: the Berlin planning areas (LOR 2021),
-- the Berlin population table (sheet T1) and the Amsterdam buurten (CBS 2025).
-- Run after the population import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Geometry type and coordinate system of the two spatial tables.
SELECT f_table_schema, f_table_name, type, srid
FROM geometry_columns
WHERE f_table_schema IN ('stats_berlin', 'stats_amsterdam')
ORDER BY f_table_schema, f_table_name;

-- Columns of the three raw tables, so that the cleaning script uses the right names.
SELECT table_schema, table_name, string_agg(column_name, ', ' ORDER BY ordinal_position) AS columns
FROM information_schema.columns
WHERE table_schema IN ('stats_berlin', 'stats_amsterdam')
GROUP BY table_schema, table_name
ORDER BY table_schema, table_name;

-- Number of rows in each table.
SELECT 'stats_berlin.planning_areas' AS table_name, count(*) AS rows FROM stats_berlin.planning_areas
UNION ALL SELECT 'stats_berlin.population_t1', count(*) FROM stats_berlin.population_t1
UNION ALL SELECT 'stats_amsterdam.buurten', count(*) FROM stats_amsterdam.buurten;

-- One sample row of the planning areas (the one with the smallest id), without the geometry.
SELECT plr_id, plr_name, bzr_name, bez FROM stats_berlin.planning_areas WHERE plr_id = (SELECT min(plr_id) FROM stats_berlin.planning_areas);
