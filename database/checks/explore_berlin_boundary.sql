-- Finds the Berlin city boundary among the raw OSM polygons and measures its area.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

SELECT osm_id, osm_way_id, name, admin_level,
       ST_GeometryType(geom) AS shape,
       round((ST_Area(geom::geography) / 1000000)::numeric, 1) AS area_km2
FROM osm_berlin.multipolygons
WHERE boundary = 'administrative' AND admin_level = '4' AND name = 'Berlin';
