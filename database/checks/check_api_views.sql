-- Lists every column of every view in the schema api, with its type,
-- for the contract document contracts/api_views.md.
-- Run after database/create_api_views.sql.

SET client_encoding TO 'UTF8';

SELECT table_name, ordinal_position, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'api'
ORDER BY table_name, ordinal_position;

-- The geometry type of each geometry column (data_type above only says "USER-DEFINED").
SELECT 'listings' AS view_name, ST_GeometryType(geom) AS geometry_type, count(*) AS rows
FROM api.listings GROUP BY ST_GeometryType(geom)
UNION
SELECT 'stops', ST_GeometryType(geom), count(*) FROM api.stops GROUP BY ST_GeometryType(geom)
UNION
SELECT 'neighbourhoods', ST_GeometryType(geom), count(*) FROM api.neighbourhoods GROUP BY ST_GeometryType(geom)
UNION
SELECT 'city_boundaries', ST_GeometryType(geom), count(*) FROM api.city_boundaries GROUP BY ST_GeometryType(geom);

-- The values of the two text columns that the map will filter on.
SELECT DISTINCT room_type FROM api.listings ORDER BY room_type;
SELECT DISTINCT mode FROM api.stops ORDER BY mode;
