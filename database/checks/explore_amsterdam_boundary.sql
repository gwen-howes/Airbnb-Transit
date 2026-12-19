-- Finds the Amsterdam municipal boundary among the raw OSM polygons and measures its area.
-- Run after the Noord-Holland OSM import described in docs/amsterdam_data_preparation.md.

SET client_encoding TO 'UTF8';

SELECT osm_id, osm_way_id, name, admin_level,
       ST_GeometryType(geom) AS shape,
       round((ST_Area(geom::geography) / 1000000)::numeric, 1) AS area_km2,
       ST_IsValid(geom) AS is_valid
FROM osm_amsterdam.multipolygons
WHERE boundary = 'administrative' AND admin_level = '8' AND name = 'Amsterdam';
