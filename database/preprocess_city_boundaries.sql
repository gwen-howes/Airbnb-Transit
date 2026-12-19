-- Builds berlin.city_boundary and amsterdam.city_boundary: the outline of each city,
-- copied from the raw OSM polygons, so that the clean schemas do not depend on the raw tables.
-- Run after the two OSM imports described in docs/berlin_data_preparation.md and docs/amsterdam_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS berlin;
CREATE SCHEMA IF NOT EXISTS amsterdam;

DROP TABLE IF EXISTS berlin.city_boundary;
DROP TABLE IF EXISTS amsterdam.city_boundary;

-- Berlin: OSM relation 62422, stored in metres (EPSG:25833).
CREATE TABLE berlin.city_boundary (
    osm_id   varchar PRIMARY KEY,
    name     varchar,
    area_km2 double precision,
    geom     geometry(MultiPolygon, 25833)
);

INSERT INTO berlin.city_boundary (osm_id, name, area_km2, geom)
SELECT osm_id, name,
       ST_Area(ST_Transform(geom, 25833)) / 1000000,
       ST_Transform(geom, 25833)
FROM osm_berlin.multipolygons
WHERE osm_id = '62422';

-- Amsterdam: OSM relation 47811, stored in metres (EPSG:28992).
CREATE TABLE amsterdam.city_boundary (
    osm_id   varchar PRIMARY KEY,
    name     varchar,
    area_km2 double precision,
    geom     geometry(MultiPolygon, 28992)
);

INSERT INTO amsterdam.city_boundary (osm_id, name, area_km2, geom)
SELECT osm_id, name,
       ST_Area(ST_Transform(geom, 28992)) / 1000000,
       ST_Transform(geom, 28992)
FROM osm_amsterdam.multipolygons
WHERE osm_id = '47811';

-- Check: one boundary per city, with its area in km².
SELECT 'berlin' AS city, osm_id, name, area_km2 FROM berlin.city_boundary
UNION
SELECT 'amsterdam', osm_id, name, area_km2 FROM amsterdam.city_boundary;
