# Database

This folder builds the PostgreSQL and PostGIS database `SDB2627` from the downloaded data. It holds the import settings, the SQL scripts that clean and analyse the data, and, in `checks/`, the queries that produce the numbers quoted in the documentation.

Anyone who only needs the finished database, for example to work on the backend or the frontend, does not have to run these scripts. The database can be loaded from a single file, as described in [the contract for the backend](../contracts/api_views.md).

## Order of the scripts

The scripts build on each other and run in this order. The import steps use `ogr2ogr` and are described with their exact commands in the documents in `docs/`.

| Step | What happens | Script or document |
|---|---|---|
| 1 | Import the Berlin and Amsterdam OSM extracts, using the settings file `osmconf_transit.ini` | [berlin_data_preparation.md](../docs/berlin_data_preparation.md), [amsterdam_data_preparation.md](../docs/amsterdam_data_preparation.md) |
| 2 | Build the clean stop tables | `preprocess_berlin_stops.sql`, `preprocess_amsterdam_stops.sql` |
| 3 | Copy the two city boundaries into the clean schemas | `preprocess_city_boundaries.sql` |
| 4 | Import the Inside Airbnb files and build the clean listing and neighbourhood tables | [airbnb_data_preparation.md](../docs/airbnb_data_preparation.md), `preprocess_berlin_airbnb.sql`, `preprocess_amsterdam_airbnb.sql` |
| 5 | Import the population data and build the population per neighbourhood | [airbnb_data_preparation.md](../docs/airbnb_data_preparation.md), `preprocess_berlin_population.sql`, `preprocess_amsterdam_population.sql` |
| 6 | Measure the transit access of every listing | `analyse_berlin_transit_access.sql`, `analyse_amsterdam_transit_access.sql` |
| 7 | Build the distance bands and the price views | `analyse_price_by_distance.sql` |
| 8 | Build the neighbourhood statistics | `analyse_neighbourhood_stats.sql` |
| 9 | Build the views for the backend in the schema `api` | `create_api_views.sql` |

Every script can be run again at any time, because it drops and rebuilds the tables or views it creates. In pgAdmin, open the Query Tool on `SDB2627`, load a file and press F5. With psql, run for example:

    psql -h localhost -U postgres -d SDB2627 -f database/preprocess_berlin_stops.sql

## Schemas

| Schema | Content |
|---|---|
| `osm_berlin`, `osm_amsterdam` | Raw OSM tables, as imported |
| `airbnb_berlin`, `airbnb_amsterdam` | Raw Inside Airbnb tables, as imported |
| `stats_berlin`, `stats_amsterdam` | Raw population tables, as imported |
| `berlin`, `amsterdam` | Clean tables: stops, listings, neighbourhoods, population, city boundary and transit access per listing |
| `analysis` | Results shared by both cities: distance bands, prices by distance and neighbourhood statistics |
| `api` | Views for the backend, combining both cities, with all geometry in EPSG:4326 |

## Checks

The files in `checks/` only read data and change nothing. Each one names the script or import it needs in its first lines. Their output is the source of the numbers in the documentation, so running a check shows those numbers again.
