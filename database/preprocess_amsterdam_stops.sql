-- Builds the clean table amsterdam.transit_stops from the raw Noord-Holland OSM points.
-- It keeps only public transport stops inside the Amsterdam municipal boundary,
-- adds a mode column and stores the points in metres (EPSG:28992, the Dutch national grid).

SET client_encoding TO 'UTF8';

-- hstore lets PostgreSQL read the "key"=>"value" text in other_tags.
-- This line only installs it once and does nothing if it is already there.
CREATE EXTENSION IF NOT EXISTS hstore;

-- The schema "amsterdam" holds the clean Amsterdam tables.
CREATE SCHEMA IF NOT EXISTS amsterdam;

-- Start from scratch each time the file is run.
DROP TABLE IF EXISTS amsterdam.transit_stops;

CREATE TABLE amsterdam.transit_stops AS
WITH
    -- The Amsterdam municipal boundary (OSM relation 47811, see docs/amsterdam_data_preparation.md).
    city AS (
        SELECT geom
        FROM osm_amsterdam.multipolygons
        WHERE osm_id = '47811'
    ),
    -- All points that are tagged as a public transport stop.
    -- other_tags is read as hstore once and named "tags".
    stops AS (
        SELECT osm_id, name, highway, other_tags::hstore AS tags, geom
        FROM osm_amsterdam.points
        WHERE highway = 'bus_stop'
           OR (other_tags::hstore) -> 'public_transport' IN ('stop_position', 'platform', 'station')
           OR (other_tags::hstore) -> 'railway' IN ('station', 'halt', 'stop', 'tram_stop')
           OR (other_tags::hstore) -> 'amenity' = 'ferry_terminal'   -- ferry stops, common in Amsterdam
    )
SELECT
    s.osm_id,
    s.name,
    -- The first matching rule decides the mode.
    CASE
        WHEN s.tags -> 'railway' = 'tram_stop' OR s.tags -> 'tram' = 'yes'                   THEN 'tram'
        WHEN s.tags -> 'subway' = 'yes' OR s.tags -> 'station' = 'subway'                    THEN 'subway'
        WHEN s.tags -> 'light_rail' = 'yes' OR s.tags -> 'station' = 'light_rail'            THEN 'light_rail'
        WHEN s.tags -> 'train' = 'yes' OR s.tags -> 'railway' IN ('station', 'halt', 'stop') THEN 'train'
        WHEN s.highway = 'bus_stop' OR s.tags -> 'bus' = 'yes'                               THEN 'bus'
        WHEN s.tags -> 'ferry' = 'yes' OR s.tags -> 'amenity' = 'ferry_terminal'             THEN 'ferry'
        ELSE 'unknown'
    END AS mode,
    -- Convert from GPS degrees (EPSG:4326) to metres (EPSG:28992).
    ST_Transform(s.geom, 28992)::geometry(Point, 28992) AS geom
FROM stops AS s
CROSS JOIN city AS c
WHERE ST_Within(s.geom, c.geom)                         -- keep only stops inside Amsterdam
  AND COALESCE(s.tags -> 'usage', '') <> 'tourism';     -- drop tourist-only stops

-- Each OSM point appears once, so osm_id can be the primary key.
ALTER TABLE amsterdam.transit_stops ADD PRIMARY KEY (osm_id);

-- Spatial index (GiST, an R-tree in PostGIS) for fast distance queries later.
CREATE INDEX transit_stops_geom_idx ON amsterdam.transit_stops USING GIST (geom);

-- Update the table statistics so PostgreSQL plans queries well.
ANALYZE amsterdam.transit_stops;

-- Check: how many stops per mode.
SELECT mode, count(*) AS number_of_stops
FROM amsterdam.transit_stops
GROUP BY mode
ORDER BY number_of_stops DESC;
