# Airbnb and Public Transport Accessibility

**Geospatial Databases — Winter Semester 2026/27**  
Freie Universität Berlin

## Project Overview

This project investigates the spatial relationship between Airbnb listings and public transportation infrastructure in Berlin and Amsterdam through an interactive web application.

## Research Question

How do Airbnb prices and listing concentrations vary with proximity to public transportation in Berlin and Amsterdam, and which neighbourhoods have the highest concentration of short-term rentals?

## Data Sources

- [Inside Airbnb](https://insideairbnb.com/get-the-data/): Airbnb listings and neighbourhood boundaries, snapshots of September 2026, under the Creative Commons Attribution 4.0 licence (CC BY 4.0)
- [OpenStreetMap](https://www.openstreetmap.org/copyright), through the extracts from [Geofabrik](https://download.geofabrik.de/): public transport stops and city boundaries, © OpenStreetMap contributors, under the Open Database License (ODbL)
- [Amt für Statistik Berlin-Brandenburg](https://www.statistik-berlin-brandenburg.de/a-i-16-hj) (Office for Statistics Berlin-Brandenburg): population of Berlin's planning areas on 30 June 2026, under CC BY 3.0 DE
- [CBS Wijk- en Buurtkaart 2025](https://www.cbs.nl/nl-nl/dossier/nederland-regionaal/geografische-data/wijk-en-buurtkaart-2025) (district and neighbourhood map): population of Amsterdam's neighbourhoods, by CBS and the Kadaster, under CC BY 4.0

More details on each source are given in the documents in [docs/](docs/README.md).

## Proposed Technology Stack

- PostgreSQL and PostGIS
- Python and GeoPandas
- Flask
- Leaflet.js
- HTML, CSS and JavaScript

## Project Structure

| Directory | Responsibility |
|---|---|
| `database/` | Data import, cleaning, spatial analysis and the views for the backend |
| `backend/` | API that reads the views in the database and serves them to the frontend |
| `frontend/` | Interactive maps, filters and visualizations |
| `contracts/` | Interfaces between the parts, such as the views the backend reads |
| `docs/` | Project documentation |
| `data/` | Downloaded datasets, kept locally and ignored by Git |

## Development Workflow

The project is divided into three independently developed components:

1. Data engineering and database
2. Backend and API
3. Frontend and visualization

The interface between the database and the backend is described in [contracts/api_views.md](contracts/api_views.md). The database is shared as a dump file, so the backend and frontend can work on the real data without running the import scripts.

## Deadlines

- Project submission: January 28, 2027
- Project presentation: February 4, 2027
