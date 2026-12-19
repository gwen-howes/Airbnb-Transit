-- Groups all Berlin stops whose mode could not be worked out by four of their OSM tags.
-- Run after database/preprocess_berlin_stops.sql.

SET client_encoding TO 'UTF8';

SELECT p.ferry, p.amenity, p.public_transport, p.usage,
       count(*) AS number_of_stops
FROM berlin.transit_stops AS t, osm_berlin.points AS p
WHERE p.osm_id = t.osm_id
  AND t.mode = 'unknown'
GROUP BY p.ferry, p.amenity, p.public_transport, p.usage
ORDER BY number_of_stops DESC;
