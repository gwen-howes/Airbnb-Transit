-- Builds berlin.planning_areas (the 542 LOR planning areas with their population on 30 June 2026)
-- and berlin.neighbourhood_population (population per Inside Airbnb neighbourhood).
-- A planning area that lies in several neighbourhoods is split by area.
-- Run after database/preprocess_berlin_airbnb.sql and the population import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS berlin;

DROP TABLE IF EXISTS berlin.neighbourhood_population;
DROP TABLE IF EXISTS berlin.planning_areas;

-- Planning areas with population ---------------------------------------

CREATE TABLE berlin.planning_areas AS
WITH
    -- Rows of sheet T1 that describe one planning area. The four code columns together
    -- make the 8-digit planning area id, for example 01 10 01 01 becomes 01100101.
    population AS (
        SELECT field1 || field2 || field3 || lpad(field4, 2, '0') AS plr_id,
               field5::integer                                     AS population
        FROM stats_berlin.population_t1
        WHERE field1 ~ '^[0-9]{2}$'
          AND field2 ~ '^[0-9]{2}$'
          AND field3 ~ '^[0-9]{2}$'
          AND field4 ~ '^[0-9]{1,2}$'
    )
SELECT
    lpad(a.plr_id::text, 8, '0')              AS plr_id,
    a.plr_name,
    a.bzr_name,
    p.population,
    a.geom::geometry(MultiPolygon, 25833)     AS geom
FROM stats_berlin.planning_areas AS a
JOIN population AS p ON p.plr_id = lpad(a.plr_id::text, 8, '0');

ALTER TABLE berlin.planning_areas ADD PRIMARY KEY (plr_id);
CREATE INDEX planning_areas_geom_idx ON berlin.planning_areas USING GIST (geom);
ANALYZE berlin.planning_areas;

-- Population per neighbourhood -----------------------------------------

-- Each planning area adds the share of its population that matches the share
-- of its area lying inside the neighbourhood.
CREATE TABLE berlin.neighbourhood_population AS
SELECT
    n.neighbourhood,
    round(sum(a.population * ST_Area(ST_Intersection(a.geom, n.geom)) / ST_Area(a.geom)))::integer AS population
FROM berlin.neighbourhoods AS n
JOIN berlin.planning_areas AS a ON ST_Intersects(a.geom, n.geom)
GROUP BY n.neighbourhood;

ALTER TABLE berlin.neighbourhood_population ADD PRIMARY KEY (neighbourhood);

-- Check: planning areas and total population, and how much of it reached the neighbourhoods.
SELECT (SELECT count(*) FROM berlin.planning_areas)               AS planning_areas,
       (SELECT sum(population) FROM berlin.planning_areas)        AS population_total,
       (SELECT count(*) FROM berlin.neighbourhood_population)     AS neighbourhoods_with_population,
       (SELECT sum(population) FROM berlin.neighbourhood_population) AS population_in_neighbourhoods,
       (SELECT min(population) FROM berlin.neighbourhood_population) AS smallest_neighbourhood;
       