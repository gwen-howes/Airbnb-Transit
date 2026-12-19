-- Shows the original OSM tags of up to 15 Amsterdam stops whose mode could not be worked out.
-- Run after database/preprocess_amsterdam_stops.sql.

SET client_encoding TO 'UTF8';

SELECT t.osm_id, t.name, p.highway, p.other_tags
FROM amsterdam.transit_stops AS t
JOIN osm_amsterdam.points AS p ON p.osm_id = t.osm_id
WHERE t.mode = 'unknown'
LIMIT 15;
