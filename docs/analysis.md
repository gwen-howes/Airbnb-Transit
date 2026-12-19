# Analysis: Airbnb listings and public transport

This document describes how the database answers the research question: how Airbnb prices and listing density relate to public transport in Berlin and Amsterdam, and which neighbourhoods carry the most short-term rentals per resident. It builds on the clean tables described in [the Berlin preparation](berlin_data_preparation.md), [the Amsterdam preparation](amsterdam_data_preparation.md) and [the Airbnb and population preparation](airbnb_data_preparation.md).

| What | Details |
|---|---|
| Per-listing results | `berlin.listing_transit` and `amsterdam.listing_transit` |
| Shared results | Schema `analysis`: two band tables and the views `price_by_distance_band`, `price_by_rail_distance_band` and `neighbourhood_stats` |
| Views for the backend | Schema `api`, with all geometry in EPSG:4326 |
| Scripts | `database/analyse_berlin_transit_access.sql`, `database/analyse_amsterdam_transit_access.sql`, `database/analyse_price_by_distance.sql`, `database/analyse_neighbourhood_stats.sql`, `database/preprocess_city_boundaries.sql` and `database/create_api_views.sql`, each ending with its own checks |

## 1. Transit access for each listing

`database/analyse_berlin_transit_access.sql` and `database/analyse_amsterdam_transit_access.sql` build one table per city with four measures for every listing. Listings and stops are both stored in a metric coordinate system, so all distances are in metres.

- **Distance to the nearest stop.** For each listing, a nested query takes the smallest `ST_Distance` between the listing and a stop. To use the spatial index, it only looks at stops within 2,000 m, which `ST_DWithin` tests in the same way as a window query.
- **Distance to the nearest rail stop.** The same query, limited to the modes `subway`, `light_rail` and `train`.
- **Stops within 400 m and within 800 m.** A nested query counts the stops in this distance with `COUNT(DISTINCT name)`. Points with the same name count as one stop, so a stop that OSM maps as several points is counted once. Stops without a name are not counted, which affects 25 of Berlin's 10,472 stops and 36 of Amsterdam's 2,907.

The table is first filled with the listing ids, and each measure is then added with an `UPDATE`.

| | Berlin | Amsterdam |
|---|---|---|
| Listings | 12,376 | 10,612 |
| Listings without a stop within 2,000 m | 1 | 1 |
| Listings without a rail stop within 2,000 m | 261 | 661 |
| Average distance to the nearest stop | 152.9 m | 162.6 m |
| Average distance to the nearest rail stop | 427.9 m | 904.5 m |
| Average number of stops within 400 m | 4.2 | 5.4 |
| Average number of stops within 800 m | 15.4 | 19.3 |

A stop of some kind is equally close in both cities, but rail is about twice as far away in Amsterdam.

## 2. Price and distance

`database/analyse_price_by_distance.sql` defines two sets of distance bands as small tables. A listing belongs to a band if its distance is at least the band's lower limit and less than its upper limit, which the views test with a join condition. Two views then count the listings and average their price per night for each city, band and room type, and for all room types together. Listings above €1,000 are left out of both views, as explained in the Airbnb preparation, and so are listings with no stop in the search distance.

`analysis.price_by_distance_band` uses the distance to the nearest stop of any mode:

| Distance to the nearest stop | Berlin listings | Berlin average | Amsterdam listings | Amsterdam average |
|---|---|---|---|---|
| 0-200 m | 9,194 | €163.68 | 7,406 | €321.95 |
| 200-400 m | 2,901 | €153.19 | 2,892 | €317.14 |
| 400-800 m | 243 | €159.78 | 198 | €285.76 |
| over 800 m | 10 | €166.68 | 3 | €158.50 |

Most listings lie within 200 m of a stop: 74% of the listings in these bands in Berlin and 71% in Amsterdam. As a stop of some kind is close to almost every listing, the price changes little between the bands, and the band over 800 m holds too few listings for a reliable average.

`analysis.price_by_rail_distance_band` uses the distance to the nearest rail stop, with wider bands that end at the search limit of 2,000 m:

| Distance to the nearest rail stop | Berlin, all | Berlin, entire homes | Amsterdam, all | Amsterdam, entire homes |
|---|---|---|---|---|
| 0-400 m | €166.98 | €191.36 | €309.98 | €381.63 |
| 400-800 m | €156.94 | €178.98 | €316.94 | €372.53 |
| 800-1,200 m | €148.78 | €169.86 | €335.86 | €376.64 |
| 1,200-2,000 m | €141.26 | €160.85 | €331.96 | €364.73 |

Here the two cities differ clearly. In Berlin, the price falls steadily with the distance to rail: an entire home 1,200 m to 2,000 m from a rail stop costs 16% less on average than one within 400 m. In Amsterdam, the price of entire homes stays between €365 and €382 in every band, and for all room types together it is higher in the two outer bands than in the two inner ones. The neighbourhood statistics in Section 3 point to one reason: some popular Amsterdam neighbourhoods lie far from rail. In De Baarsjes - Oud-West, listings are on average 1,513 m from a rail stop and cost €355.42, and in Westerpark they are 1,593 m away and cost €327.34.

## 3. Neighbourhood statistics

`database/analyse_neighbourhood_stats.sql` builds the view `analysis.neighbourhood_stats` with one row per neighbourhood. Listings and stops are assigned to a neighbourhood by location: a nested query counts those that lie inside its shape, which `ST_Within` tests. The view gives the area and population, the number of listings and of entire homes, the average price of listings up to €1,000, the average distance to a stop and to a rail stop, the number of stops, and three ratios: listings per km², listings per 1,000 residents and stops per km².

Every listing falls into exactly one neighbourhood, so the listings add up to 12,376 in Berlin and 10,612 in Amsterdam. The stops counted in Berlin's neighbourhoods also add up to all 10,472 Berlin stops, while 207 of Amsterdam's 2,907 stops lie outside Inside Airbnb's 22 neighbourhoods, in the parts of the city that they do not cover (see the Airbnb preparation). One Berlin neighbourhood, Hellersdorf-Ost, has no listings at all.

The neighbourhoods with the most listings per 1,000 residents are the central ones:

| City | Neighbourhood | Listings | Listings per 1,000 residents | Average price |
|---|---|---|---|---|
| Amsterdam | Centrum-West | 1,234 | 27.2 | €339.08 |
| Amsterdam | De Baarsjes - Oud-West | 1,836 | 25.4 | €355.42 |
| Amsterdam | Centrum-Oost | 964 | 21.2 | €321.31 |
| Berlin | Brunnenstr. Süd | 485 | 14.8 | €211.62 |
| Berlin | Alexanderplatz | 853 | 13.6 | €185.04 |
| Berlin | Prenzlauer Berg Südwest | 361 | 13.4 | €208.96 |

In the neighbourhoods with the most short-term rentals, Amsterdam has nearly twice as many listings per resident as Berlin.

## 4. Views for the backend

`database/create_api_views.sql` builds the schema `api`, which is everything the backend needs to read. Each view combines both cities with a `city` column and gives its geometry in EPSG:4326, converted with `ST_Transform`, because web maps work with longitude and latitude. The backend filters the views with ordinary `WHERE` conditions, for example on city, room type, price or distance.

| View | Content |
|---|---|
| `api.listings` | Every listing with its attributes and its four transit measures, 12,376 in Berlin and 10,612 in Amsterdam |
| `api.stops` | Every stop with its mode, 10,472 in Berlin and 2,907 in Amsterdam |
| `api.neighbourhoods` | Every neighbourhood with its statistics and shape, 138 in Berlin and 22 in Amsterdam |
| `api.city_boundaries` | The outline and area of each city, from the tables `berlin.city_boundary` and `amsterdam.city_boundary` |
| `api.price_by_distance_band` | The average prices by distance to the nearest stop |
| `api.price_by_rail_distance_band` | The average prices by distance to the nearest rail stop |
| `api.distance_bands`, `api.rail_distance_bands` | The limits of the bands, for a map legend |

Each dataset can therefore be shown on its own, and the views together answer the research question. The checks at the end of the script confirm the number of rows of each view and that every geometry uses EPSG:4326.

## 5. Limits and how to rerun

### Known limits

- **Straight-line distance.** All distances are measured in a straight line, not along streets, so the real walking distance is longer.
- **Duplicate and unnamed stops.** Counting stops by name merges the points of one stop, but it also merges two different stops with the same name, and it leaves out stops without a name.
- **Small groups.** Some bands and room types hold only a few listings, so their averages are not reliable. The tables give the number of listings next to each average for this reason.
- **Prices above €1,000.** These listings are left out of the price views and the average prices, but they still count in the neighbourhood statistics.
- **Association, not cause.** The results show how price and distance go together, not that one causes the other. Other factors, such as how central a neighbourhood is, can affect both.

### How to rerun

The analysis needs all clean tables from the three preparation documents. Then run the six scripts in this order, in pgAdmin's Query Tool or with psql:

1. `database/analyse_berlin_transit_access.sql`
2. `database/analyse_amsterdam_transit_access.sql`
3. `database/analyse_price_by_distance.sql`
4. `database/analyse_neighbourhood_stats.sql`
5. `database/preprocess_city_boundaries.sql`
6. `database/create_api_views.sql`

The two transit scripts run one nested query per listing and measure, so each takes a little while. The other four only create small tables and views. Each script prints its checks at the end.
