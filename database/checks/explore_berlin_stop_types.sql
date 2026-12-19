-- Counts how public transport stops are tagged in the raw Berlin OSM points,
-- so that we can decide which tag combinations count as a stop.
-- Run after the Berlin OSM import described in docs/berlin_data_preparation.md.

-- Write the output as UTF-8, so that letters such as ß show correctly.
SET client_encoding TO 'UTF8';

SELECT public_transport,                 -- e.g. platform, stop_position
       highway,                          -- e.g. bus_stop
       railway,                          -- e.g. station, tram_stop
       count(*) AS number_of_points
FROM osm_berlin.points
WHERE highway = 'bus_stop'                                   -- tagged as bus stop
   OR public_transport IS NOT NULL                           -- has any public_transport tag
   OR railway IN ('station', 'halt', 'tram_stop')            -- a rail stop (train, S-Bahn, U-Bahn or tram)
GROUP BY public_transport, highway, railway                  -- one result row per combination
ORDER BY number_of_points DESC;                              -- most common combination first
