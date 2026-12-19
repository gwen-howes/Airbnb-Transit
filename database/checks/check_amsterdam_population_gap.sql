-- Lists the Amsterdam buurten whose population lies partly or fully outside
-- the 22 Inside Airbnb neighbourhoods, with the number of people outside.
-- Run after database/preprocess_amsterdam_population.sql.

SET client_encoding TO 'UTF8';

-- u is all 22 neighbourhoods merged into one shape (fusion). For each buurt,
-- the share of its area outside that shape gives the number of people outside.
SELECT b.buurtcode,
       b.buurt_name,
       b.population,
       b.population * (1 - ST_Area(ST_Intersection(b.geom, u.geom)) / ST_Area(b.geom)) AS people_outside
FROM amsterdam.buurten AS b,
     (SELECT ST_Union(geom) AS geom FROM amsterdam.neighbourhoods) AS u
WHERE b.population * (1 - ST_Area(ST_Intersection(b.geom, u.geom)) / ST_Area(b.geom)) >= 50
ORDER BY people_outside DESC;
