-- Builds the clean table berlin.transit_stops from the raw Berlin OSM points.
-- It keeps only public transport stops inside the Berlin city boundary,
-- adds a mode column and stores the points in metres (EPSG:25833).

SET client_encoding TO 'UTF8';

-- hstore lets PostgreSQL read the "key"=>"value" text in other_tags.
-- This line only installs it once and does nothing if it is already there.
CREATE EXTENSION IF NOT EXISTS hstore;

-- The schema "berlin" holds the clean Berlin tables.
CREATE SCHEMA IF NOT EXISTS berlin;

-- Start from scratch each time the file is run.
DROP TABLE IF EXISTS berlin.transit_stops;

CREATE TABLE berlin.transit_stops AS
WITH
    -- The Berlin city boundary (OSM relation 62422, see docs/berlin_data_preparation.md).
    city AS (
        SELECT geom
        FROM osm_berlin.multipolygons
        WHERE osm_id = '62422'
    ),
    -- All points that are tagged as a public transport stop.
    -- other_tags is read as hstore once and named "tags".
    stops AS (
        SELECT osm_id, name, highway, other_tags::hstore AS tags, geom
        FROM osm_berlin.points
        WHERE highway = 'bus_stop'
           OR (other_tags::hstore) -> 'public_transport' IN ('stop_position', 'platform', 'station')
           OR (other_tags::hstore) -> 'railway' IN ('station', 'halt', 'stop', 'tram_stop')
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
        WHEN s.tags -> 'ferry' = 'yes'                                                       THEN 'ferry'
        ELSE 'unknown'
    END AS mode,
    -- Convert from GPS degrees (EPSG:4326) to metres (EPSG:25833).
    ST_Transform(s.geom, 25833)::geometry(Point, 25833) AS geom
FROM stops AS s
CROSS JOIN city AS c
WHERE ST_Within(s.geom, c.geom)                         -- keep only stops inside Berlin
  AND COALESCE(s.tags -> 'usage', '') <> 'tourism';     -- drop tourist-only stops

-- Each OSM point appears once, so osm_id can be the primary key.
ALTER TABLE berlin.transit_stops ADD PRIMARY KEY (osm_id);

-- Spatial index (GiST, an R-tree in PostGIS) for fast distance queries later.
CREATE INDEX transit_stops_geom_idx ON berlin.transit_stops USING GIST (geom);

-- Update the table statistics so PostgreSQL plans queries well.
ANALYZE berlin.transit_stops;

-- Check: how many stops per mode.
SELECT mode, count(*) AS number_of_stops
FROM berlin.transit_stops
GROUP BY mode
ORDER BY number_of_stops DESC;
