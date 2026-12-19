-- Shows the original OSM tags of all Berlin stops whose mode could not be worked out.
-- Run after database/preprocess_berlin_stops.sql.

SET client_encoding TO 'UTF8';

SELECT t.osm_id, t.name, p.highway, p.other_tags
FROM berlin.transit_stops AS t, osm_berlin.points AS p
WHERE p.osm_id = t.osm_id
  AND t.mode = 'unknown';

