-- Finds the Berlin city boundary among the raw OSM polygons and measures its area.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

-- The area is measured in EPSG:25833, which uses metres, and divided by 1,000,000 to get km².
SELECT osm_id, osm_way_id, name, admin_level,
       ST_GeometryType(geom) AS shape,
       ST_Area(ST_Transform(geom, 25833)) / 1000000 AS area_km2
FROM osm_berlin.multipolygons
WHERE boundary = 'administrative' AND admin_level = '4' AND name = 'Berlin';
