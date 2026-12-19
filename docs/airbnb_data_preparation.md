# Preparing the Airbnb and population data

This document follows the Inside Airbnb data and the official population figures for Berlin and Amsterdam from the downloaded files to clean tables in the database. The public transport stops are covered in [the Berlin preparation](berlin_data_preparation.md) and [the Amsterdam preparation](amsterdam_data_preparation.md), which also explain the `ogr2ogr` options used here.

| What | Details |
|---|---|
| Listings and neighbourhoods | Inside Airbnb snapshots of 19 September 2026 (Berlin) and 16 September 2026 (Amsterdam), downloaded on 19 December 2026 |
| Population, Berlin | Amt für Statistik Berlin-Brandenburg, population per LOR planning area on 30 June 2026, with the planning area shapes of LOR 2021 |
| Population, Amsterdam | CBS Wijk- en Buurtkaart 2025 (district and neighbourhood map), with population per *buurt* (neighbourhood) |
| Raw tables | Schemas `airbnb_berlin`, `airbnb_amsterdam`, `stats_berlin` and `stats_amsterdam` |
| Clean tables | `listings`, `neighbourhoods`, `neighbourhood_population` and the small statistical areas in the schemas `berlin` and `amsterdam` |
| Scripts | The import commands in Sections 2 and 6, `database/preprocess_berlin_airbnb.sql`, `database/preprocess_amsterdam_airbnb.sql`, `database/preprocess_berlin_population.sql`, `database/preprocess_amsterdam_population.sql`, and the checks in `database/checks/` |

## 1. Sources and licences

[Inside Airbnb](https://insideairbnb.com/get-the-data/) publishes regular snapshots of the listings that are public on Airbnb. For each city we use two files: `listings.csv.gz`, the detailed listings with 90 columns, and `neighbourhoods.geojson`, the neighbourhood boundaries. The data is published under the Creative Commons Attribution 4.0 licence (CC BY 4.0), so Inside Airbnb must be named as the source wherever it is shown.

The Berlin population comes from the [Amt für Statistik Berlin-Brandenburg](https://www.statistik-berlin-brandenburg.de/a-i-16-hj), the statistics office of Berlin and Brandenburg. Its report of 30 June 2026 gives the population of each of Berlin's 542 planning areas (*LOR-Planungsräume*), and the shapes of these areas come from the city's geodata service. Both are published under CC BY 3.0 DE, with the Amt für Statistik Berlin-Brandenburg as the source.

The Amsterdam population comes from the 2025 edition of the [Wijk- en Buurtkaart](https://www.cbs.nl/nl-nl/dossier/nederland-regionaal/geografische-data/wijk-en-buurtkaart-2025) of CBS, the national statistics office of the Netherlands. It contains the shape of every *buurt* in the country together with key figures such as the number of inhabitants. It is published under CC BY 4.0, with CBS and the Kadaster (the Dutch land registry) as the sources.

All downloaded files are kept in `data/`, which Git ignores. They are named after their city and snapshot date, for example `berlin-listings-260919.csv.gz`.

## 2. Importing the Airbnb files

The raw tables go into the schemas `airbnb_berlin` and `airbnb_amsterdam`, which are created first in pgAdmin's Query Tool with `CREATE SCHEMA IF NOT EXISTS`. The neighbourhoods are then imported with this command, shown here for Berlin:

    ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" data\berlin-neighbourhoods-260919.geojson -nln neighbourhoods -nlt MULTIPOLYGON -dim XY -a_srs EPSG:4326 -lco SCHEMA=airbnb_berlin -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES

`-nln` names the table, `-nlt MULTIPOLYGON` gives the geometry column one fixed type, and `-dim XY` keeps only two coordinates. The Amsterdam file stores a height of zero as a third coordinate, and without `-a_srs EPSG:4326` GDAL labelled its table with EPSG:4979, the three-dimensional version of the same system. PostGIS cannot compare shapes with different SRIDs, so the option sets the label explicitly for both cities.

The listings are imported directly from the compressed files:

    ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" /vsigzip/data/berlin-listings-260919.csv.gz -nln listings -nlt POINT -a_srs EPSG:4326 -oo X_POSSIBLE_NAMES=longitude -oo Y_POSSIBLE_NAMES=latitude -oo AUTODETECT_TYPE=YES -oo AUTODETECT_SIZE_LIMIT=0 -oo EMPTY_STRING_AS_NULL=YES -lco SCHEMA=airbnb_berlin -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES

`/vsigzip/` lets GDAL read the `.gz` file without unzipping it, and the first two open options name the columns that hold the coordinates, so that GDAL builds a point for every listing. The other three open options let GDAL choose a type for each column from its values, look at the whole file before choosing, and store empty cells as `NULL`. Counts therefore arrive as whole numbers, the review score as a decimal number and the date of the last review as a date. Only the price stays text, because it is written with a currency sign, such as `$97.00`.

`database/checks/check_airbnb_import.sql` confirms the import. Berlin has 12,376 listings and Amsterdam 10,612, every listing has a point, and all 162 neighbourhood shapes (140 in Berlin and 22 in Amsterdam) are valid. The same check lists the types GDAL chose for the 13 listing columns that the cleaning scripts use.

## 3. A first look at the listings

`database/checks/explore_airbnb_listings.sql` counts missing values, summarises the prices and counts the room types:

| | Berlin | Amsterdam |
|---|---|---|
| Listings | 12,376 | 10,612 |
| Listings without a price | 4,219 | 4,573 |
| ... of which not bookable in the next 365 days | 3,374 | 4,200 |
| Lowest price per night | €12.86 | €29.00 |
| Average price per night | €167.56 | €345.06 |
| Average price per night, listings up to €1,000 | €161.20 | €319.76 |
| Highest price per night | €10,025.00 | €11,681.00 |
| Prices above €1,000 | 27 | 112 |
| Entire homes or flats | 8,446 | 8,579 |
| Private rooms | 3,788 | 1,987 |
| Shared rooms | 86 | 22 |
| Hotel rooms | 56 | 24 |

These numbers led to four decisions:

- **Listings without a price stay in.** Most of them cannot be booked in the next year and are probably inactive, but they still show where Airbnb flats exist. They count for density, while the price analysis uses only listings with a price.
- **Prices are in euros.** Inside Airbnb writes them with a `$` sign, but the raw price quote stored with each listing names the currency. For the listing with the smallest id in each city (3176 in Berlin and 28871 in Amsterdam), it states `"currency": "EUR"`.
- **Very high prices are left out of averages.** A few listings cost more than €1,000 a night. They stay in the table, but the averages in the analysis only use listings up to €1,000, because a few extreme values pull an average up. In Amsterdam, the 112 listings above €1,000 raise the average price by about €25.
- **The licence column is left out.** The research question does not need it.

## 4. Building the clean tables

`database/preprocess_berlin_airbnb.sql` and `database/preprocess_amsterdam_airbnb.sql` build the tables `neighbourhoods` and `listings` in the schemas `berlin` and `amsterdam`. Both scripts work in the same way: they define each table with `CREATE TABLE` and fill it with `INSERT INTO … SELECT`. Both cities end up with exactly the same columns, so that one query can later serve both cities.

The neighbourhood tables keep the name, the district and the shape, converted to the city's metric system (EPSG:25833 for Berlin and EPSG:28992 for Amsterdam), together with the area in km². Berlin's file contains two very small shapes with no name and no district, which look like leftovers from editing and are dropped, so Berlin keeps 138 neighbourhoods. Inside Airbnb gives no districts for Amsterdam, so its `district` column stays empty.

The listing tables keep 19 columns: the listing's id, name, link, neighbourhood, property type and room type, the number of guests, bedrooms and beds, the price in euros, the minimum number of nights, the availability over the next 365 days, the number of reviews in total and in the last twelve months, the review score, the date of the last review, the estimated number of booked days in the last year, the number of listings of the same host, and the point. As GDAL already chose the right types during the import, the values are copied as they are. The only exception is the price: the scripts remove `$` and `,` from the text with `replace` and turn the rest into a number with `CAST`. Host names, host photos, descriptions, the licence and the raw price quotes are left out.

Each listing must lie inside the city boundary from the stop preparation, which `ST_Within` checks. No listing was removed by this test, so both tables keep all their listings: 12,376 in Berlin, 8,157 of them with a price, and 10,612 in Amsterdam, 6,039 of them with a price.

## 5. How the listings fit the neighbourhoods

`database/checks/check_airbnb_neighbourhoods.sql` asks two questions with nested queries. First, it counts the listings that lie in no neighbourhood shape at all, which is none in either city. Second, it counts the listings that do not lie in the shape of the neighbourhood Inside Airbnb names for them. That is none in Amsterdam and one in Berlin, which keeps Inside Airbnb's name.

The same check compares the area of all neighbourhoods with the area of the city boundary. In Berlin, the neighbourhoods cover 890.65 km² of 890.69 km², so they cover the whole city. In Amsterdam, they cover only 184.46 km² of 243.63 km². Inside Airbnb's 22 neighbourhoods leave out Weesp, which has been part of Amsterdam since 2022, as well as the port area in the west and other areas without listings, as Section 6 shows. Since no listing lies outside the neighbourhoods, the Amsterdam analysis covers the area of these 22 neighbourhoods, and densities per km² are based on their area.

## 6. Population per neighbourhood

Neither city publishes its population in exactly Inside Airbnb's neighbourhoods. Both publish it for smaller areas with their own shapes, so the population can be moved from the small areas into the neighbourhoods with spatial SQL.

The raw data goes into the schemas `stats_berlin` and `stats_amsterdam`. The Berlin planning area shapes come from the city's WFS service `lor_2021`:

    ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" WFS:"https://gdi.berlin.de/services/wfs/lor_2021" lor_2021:a_lor_plr_2021 -nln planning_areas -nlt MULTIPOLYGON -lco SCHEMA=stats_berlin -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES

The city also offers the same areas in the INSPIRE data model of the European Union, but GDAL could not read that service's nested structure, so we use the plain `lor_2021` service. The population figures come from sheet `T1` of the report `berlin-population-260630.xlsx`:

    ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" data\berlin-population-260630.xlsx T1 -nln population_t1 -oo HEADERS=DISABLE -oo FIELD_TYPES=STRING -lco SCHEMA=stats_berlin -lco OVERWRITE=YES

The sheet starts with several title rows, so `HEADERS=DISABLE` reads it without column names, and `FIELD_TYPES=STRING` keeps area codes such as `01` as text. For Amsterdam, only the 519 buurten of the municipality are taken from the national map:

    ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" data\netherlands-wijkenbuurten-2025.gpkg buurten -where "gemeentecode = 'GM0363'" -nln buurten -nlt MULTIPOLYGON -lco SCHEMA=stats_amsterdam -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES

`database/checks/check_population_import.sql` shows the columns and row counts of the three tables: 542 planning areas, 596 rows from the Berlin sheet and 519 Amsterdam buurten.

`database/preprocess_berlin_population.sql` joins the Berlin figures to the planning areas through their 8-digit id. The sheet splits this id into four code columns, so the join condition puts the four codes together with `||`. Title and total rows of the sheet match no planning area and drop out, and `CAST` turns the population text into a number. `database/preprocess_amsterdam_population.sql` takes the number of inhabitants from the buurten, where CBS writes `-99997` for two large water areas without a figure, which an `UPDATE` sets to zero. Both scripts then move the population into the neighbourhoods. A small area that lies in several neighbourhoods is split by area, so a neighbourhood $n$ receives

$$P_n = \sum_{a} P_a \cdot \frac{\operatorname{area}(a \cap n)}{\operatorname{area}(a)}$$

where $P_a$ is the population of a small area $a$ and $a \cap n$ is the part of $a$ that lies inside $n$, computed with `ST_Intersection`. This assumes that people are spread evenly within each small area, which is reasonable for areas of this size. Because areas are split, the population per neighbourhood has decimals.

In Berlin, the 542 planning areas hold all 3,917,196 inhabitants, and 3,916,981.7 of them fall into the neighbourhoods after the split, so only about 214 people are lost in small gaps at the city border. All 138 neighbourhoods receive a population, the smallest 4,499.0. In Amsterdam, the 519 buurten hold 934,505 inhabitants, of whom 905,869.6 fall into the 22 neighbourhoods. All 22 receive a population, the smallest 28,815.8. `database/checks/check_amsterdam_population_gap.sql` shows where the remaining 28,635.4 people live: 24,895 in the 20 buurten of Weesp, 3,589.4 in five buurten of the port area in the west, and the rest in small slivers at the edges. As no listing lies in these areas, leaving them out does not distort the figures per resident.

## 7. Result, limits and how to rerun

The schemas `berlin` and `amsterdam` now each hold the same set of tables:

| Table | Berlin | Amsterdam |
|---|---|---|
| `listings` | 12,376 listings, 8,157 with a price | 10,612 listings, 6,039 with a price |
| `neighbourhoods` | 138 neighbourhoods | 22 neighbourhoods |
| `neighbourhood_population` | 138 neighbourhoods, 3,916,981.7 inhabitants | 22 neighbourhoods, 905,869.6 inhabitants |
| Small statistical areas | `planning_areas`, 542 areas | `buurten`, 519 buurten |

The population is kept in its own table, because the Airbnb scripts drop and rebuild `neighbourhoods` every time they run. The analysis views join the two tables.

### Known limits

- **A snapshot is a single moment.** The listings show Airbnb as it was in September 2026, and many listings without a price may no longer be active.
- **The population dates differ.** Berlin's figures refer to 30 June 2026 and Amsterdam's come from the 2025 edition of the CBS map.
- **Even spread within small areas.** Splitting a small area by its surface assumes that its inhabitants are spread evenly, which is not true for areas that contain both housing and parks or water.
- **Amsterdam's coverage.** Weesp and the western port area lie outside Inside Airbnb's neighbourhoods and are not part of the Airbnb analysis.

### How to rerun

You need the database and tools described in the Berlin document, and the city boundaries from the two stop preparations. Then follow these steps from the repository folder:

1. **Download the files** listed in Section 1 into `data/`, under the names used in the commands above.
2. **Create the four raw schemas** `airbnb_berlin`, `airbnb_amsterdam`, `stats_berlin` and `stats_amsterdam` in pgAdmin's Query Tool.
3. **Import the files** with the commands in Sections 2 and 6, in the OSGeo4W Shell. For Amsterdam, replace the file names and schemas accordingly.
4. **Build the clean tables** with `database/preprocess_berlin_airbnb.sql` and `database/preprocess_amsterdam_airbnb.sql`, and then with `database/preprocess_berlin_population.sql` and `database/preprocess_amsterdam_population.sql`, in this order.
5. **Run the checks** in `database/checks/` whose names contain `airbnb` or `population` to see the numbers from this document again.
