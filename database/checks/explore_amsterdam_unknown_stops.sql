-- Shows the original OSM tags of all Amsterdam stops whose mode could not be worked out.
-- Run after database/preprocess_amsterdam_stops.sql.

SET client_encoding TO 'UTF8';

SELECT t.osm_id, t.name, p.highway, p.public_transport, p.other_tags
FROM amsterdam.transit_stops AS t, osm_amsterdam.points AS p
WHERE p.osm_id = t.osm_id
  AND t.mode = 'unknown';
