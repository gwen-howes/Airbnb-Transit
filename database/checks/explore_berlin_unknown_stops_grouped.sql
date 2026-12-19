-- Groups all Berlin stops whose mode could not be worked out by four of their OSM tags.
-- Run after database/preprocess_berlin_stops.sql.

SET client_encoding TO 'UTF8';

SELECT (p.other_tags::hstore) -> 'ferry'            AS ferry,
       (p.other_tags::hstore) -> 'amenity'          AS amenity,
       (p.other_tags::hstore) -> 'public_transport' AS public_transport,
       (p.other_tags::hstore) -> 'usage'            AS usage,
       count(*)                                     AS number_of_stops
FROM berlin.transit_stops AS t
JOIN osm_berlin.points AS p ON p.osm_id = t.osm_id
WHERE t.mode = 'unknown'
GROUP BY ferry, amenity, public_transport, usage
ORDER BY number_of_stops DESC;
