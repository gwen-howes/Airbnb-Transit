# Documentation

This folder explains how the data was prepared and analysed. Each document records what we looked at, what we decided and why, and gives the source of every number it quotes. Read them in this order:

| Document | Content |
|---|---|
| [berlin_data_preparation.md](berlin_data_preparation.md) | Importing the Berlin OSM extract and building the clean table of public transport stops |
| [amsterdam_data_preparation.md](amsterdam_data_preparation.md) | The same steps for Amsterdam, with only the differences explained in detail |
| [airbnb_data_preparation.md](airbnb_data_preparation.md) | Importing the Inside Airbnb listings and the official population figures, and moving the population into the Airbnb neighbourhoods |
| [analysis.md](analysis.md) | Measuring the transit access of every listing, comparing prices by distance to the nearest stop, and the neighbourhood statistics |

The views that the backend reads are described separately in [the contract for the backend](../contracts/api_views.md).
