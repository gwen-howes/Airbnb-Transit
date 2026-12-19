-- Counts how public transport stops are tagged in the raw Berlin OSM points,
-- so that we can decide which tag combinations count as a stop.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

-- Write the output as UTF-8, so that letters such as ß show correctly.
SET client_encoding TO 'UTF8';

-- hstore lets PostgreSQL read the "key"=>"value" text in other_tags.
-- This line only installs it once and does nothing if it is already there.
CREATE EXTENSION IF NOT EXISTS hstore;

SELECT
    (other_tags::hstore) -> 'public_transport' AS public_transport,  -- e.g. platform, stop_position
    highway,                                                         -- e.g. bus_stop
    (other_tags::hstore) -> 'railway'          AS railway,           -- e.g. station, tram_stop
    count(*)                                   AS number_of_points
FROM osm_berlin.points
WHERE highway = 'bus_stop'                                                    -- tagged as bus stop
   OR (other_tags::hstore) -> 'public_transport' IS NOT NULL                  -- has any public_transport tag
   OR (other_tags::hstore) -> 'railway' IN ('station', 'halt', 'tram_stop')   -- a rail stop (train, S-Bahn, U-Bahn or tram)
GROUP BY public_transport, highway, railway   -- one result row per combination
ORDER BY number_of_points DESC;               -- most common combination first
