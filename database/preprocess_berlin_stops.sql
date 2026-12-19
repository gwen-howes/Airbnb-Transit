-- Builds the clean table berlin.transit_stops from the raw Berlin OSM points.
-- It keeps only public transport stops inside the Berlin city boundary,
-- gives each stop a mode and stores the points in metres (EPSG:25833).
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

SET client_encoding TO 'UTF8';

-- The schema "berlin" holds the clean Berlin tables.
CREATE SCHEMA IF NOT EXISTS berlin;

-- Start from scratch each time the file is run.
DROP TABLE IF EXISTS berlin.transit_stops;

-- The table first holds the OSM tags that decide the mode.
-- They are removed again once every stop has its mode.
CREATE TABLE berlin.transit_stops (
    osm_id           varchar PRIMARY KEY,   -- each OSM point appears once
    name             varchar,
    mode             varchar,
    geom             geometry(Point, 25833),
    highway          varchar,
    public_transport varchar,
    railway          varchar,
    station          varchar,
    bus              varchar,
    tram             varchar,
    subway           varchar,
    light_rail       varchar,
    train            varchar,
    ferry            varchar
);

-- Copy every point that is tagged as a stop and lies inside Berlin.
-- The boundary is OSM relation 62422 (see docs/berlin_data_preparation.md).
INSERT INTO berlin.transit_stops
    (osm_id, name, geom, highway, public_transport, railway, station,
     bus, tram, subway, light_rail, train, ferry)
SELECT p.osm_id, p.name,
       ST_Transform(p.geom, 25833),          -- from GPS degrees (EPSG:4326) to metres
       p.highway, p.public_transport, p.railway, p.station,
       p.bus, p.tram, p.subway, p.light_rail, p.train, p.ferry
FROM osm_berlin.points AS p, osm_berlin.multipolygons AS c
WHERE c.osm_id = '62422'
  AND ST_Within(p.geom, c.geom)              -- keep only points inside Berlin
  AND (    p.highway = 'bus_stop'
        OR p.public_transport IN ('stop_position', 'platform', 'station')
        OR p.railway IN ('station', 'halt', 'stop', 'tram_stop'))
  AND (p.usage IS NULL OR p.usage <> 'tourism');   -- drop tourist-only stops

-- Give each stop a mode. The rules run from top to bottom, and each one
-- only touches stops that have no mode yet, so the first matching rule wins.
UPDATE berlin.transit_stops SET mode = 'tram'
WHERE mode IS NULL AND (railway = 'tram_stop' OR tram = 'yes');

UPDATE berlin.transit_stops SET mode = 'subway'
WHERE mode IS NULL AND (subway = 'yes' OR station = 'subway');

UPDATE berlin.transit_stops SET mode = 'light_rail'
WHERE mode IS NULL AND (light_rail = 'yes' OR station = 'light_rail');

UPDATE berlin.transit_stops SET mode = 'train'
WHERE mode IS NULL AND (train = 'yes' OR railway IN ('station', 'halt', 'stop'));

UPDATE berlin.transit_stops SET mode = 'bus'
WHERE mode IS NULL AND (highway = 'bus_stop' OR bus = 'yes');

UPDATE berlin.transit_stops SET mode = 'ferry'
WHERE mode IS NULL AND ferry = 'yes';

UPDATE berlin.transit_stops SET mode = 'unknown'
WHERE mode IS NULL;

-- The tag columns are no longer needed.
ALTER TABLE berlin.transit_stops
    DROP COLUMN highway, DROP COLUMN public_transport, DROP COLUMN railway,
    DROP COLUMN station, DROP COLUMN bus, DROP COLUMN tram, DROP COLUMN subway,
    DROP COLUMN light_rail, DROP COLUMN train, DROP COLUMN ferry;

-- Spatial index (GiST, an R-tree in PostGIS) for fast distance queries later.
CREATE INDEX transit_stops_geom_idx ON berlin.transit_stops USING GIST (geom);

-- Update the table statistics so PostgreSQL plans queries well.
ANALYZE berlin.transit_stops;

-- Check: how many stops per mode.
SELECT mode, count(*) AS number_of_stops
FROM berlin.transit_stops
GROUP BY mode
ORDER BY number_of_stops DESC;
