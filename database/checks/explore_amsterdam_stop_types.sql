-- Counts how public transport stops are tagged in the raw OSM points inside Amsterdam,
-- so that we can decide which tag combinations count as a stop.
-- Run after the Noord-Holland OSM import described in docs/amsterdam_data_preparation.md.

-- Write the output as UTF-8, so that Dutch letters such as ë show correctly.
SET client_encoding TO 'UTF8';

SELECT p.public_transport,               -- e.g. platform, stop_position
       p.highway,                        -- e.g. bus_stop
       p.railway,                        -- e.g. station, tram_stop
       p.amenity,                        -- e.g. ferry_terminal
       count(*) AS number_of_points
FROM osm_amsterdam.points AS p, osm_amsterdam.multipolygons AS c
WHERE c.osm_id = '47811'                                     -- the Amsterdam boundary
  AND ST_Within(p.geom, c.geom)                              -- keep only points inside Amsterdam
  AND (    p.highway = 'bus_stop'                            -- tagged as bus stop
        OR p.public_transport IS NOT NULL                    -- has any public_transport tag
        OR p.railway IN ('station', 'halt', 'tram_stop')     -- a rail stop (train, metro or tram)
        OR p.amenity = 'ferry_terminal')                     -- a ferry stop
GROUP BY p.public_transport, p.highway, p.railway, p.amenity -- one result row per combination
ORDER BY number_of_points DESC;                              -- most common combination first
