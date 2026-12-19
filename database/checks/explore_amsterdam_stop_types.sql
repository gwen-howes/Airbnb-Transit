-- Counts how public transport stops are tagged in the raw OSM points inside Amsterdam,
-- so that we can decide which tag combinations count as a stop.
-- Run after the Noord-Holland OSM import described in docs/amsterdam_data_preparation.md.

-- Write the output as UTF-8, so that Dutch letters such as ë show correctly.
SET client_encoding TO 'UTF8';

-- hstore lets PostgreSQL read the "key"=>"value" text in other_tags.
-- This line only installs it once and does nothing if it is already there.
CREATE EXTENSION IF NOT EXISTS hstore;

WITH
    -- The Amsterdam municipal boundary (OSM relation 47811, see docs/amsterdam_data_preparation.md).
    city AS (
        SELECT geom
        FROM osm_amsterdam.multipolygons
        WHERE osm_id = '47811'
    )
SELECT
    (other_tags::hstore) -> 'public_transport' AS public_transport,  -- e.g. platform, stop_position
    highway,                                                         -- e.g. bus_stop
    (other_tags::hstore) -> 'railway'          AS railway,           -- e.g. station, tram_stop
    (other_tags::hstore) -> 'amenity'          AS amenity,           -- e.g. ferry_terminal
    count(*)                                   AS number_of_points
FROM osm_amsterdam.points AS p
CROSS JOIN city AS c          -- gives every point the boundary as an extra column
WHERE (    highway = 'bus_stop'                                                   -- tagged as bus stop
        OR (other_tags::hstore) -> 'public_transport' IS NOT NULL                 -- has any public_transport tag
        OR (other_tags::hstore) -> 'railway' IN ('station', 'halt', 'tram_stop')  -- a rail stop (train, metro or tram)
        OR (other_tags::hstore) -> 'amenity' = 'ferry_terminal'                   -- a ferry stop
      )
  AND ST_Within(p.geom, c.geom)   -- keep only points inside Amsterdam
GROUP BY public_transport, highway, railway, amenity   -- one result row per combination
ORDER BY number_of_points DESC;                        -- most common combination first
