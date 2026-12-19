-- Finds the Amsterdam municipal boundary among the raw OSM polygons and measures its area.
-- Run after the Noord-Holland OSM import described in docs/amsterdam_data_preparation.md.

SET client_encoding TO 'UTF8';

-- The area is measured in EPSG:28992, which uses metres, and divided by 1,000,000 to get km².
SELECT osm_id, osm_way_id, name, admin_level,
       ST_GeometryType(geom) AS shape,
       ST_Area(ST_Transform(geom, 28992)) / 1000000 AS area_km2,
       ST_IsValid(geom) AS is_valid
FROM osm_amsterdam.multipolygons
WHERE boundary = 'administrative' AND admin_level = '8' AND name = 'Amsterdam';
