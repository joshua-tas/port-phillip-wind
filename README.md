# Port Phillip wind

**Live site: <https://joshua-tas.github.io/port-phillip-wind/>**

Live wind map for Port Phillip Bay, Victoria (Geelong, Melbourne, the Mornington Peninsula and the Heads): an arrow for every station pointing downwind, the speed in knots above it, coloured white → blue (14 kn) → red (28+ kn).
Tap a station for the average, gust and direction with a 24-hour and a last-hour graph. Layers can be switched on and off from the **Layers** button.

On an iPhone: open the link in Safari → Share → **Add to Home Screen** for a full-screen app.

## Data sources

| Layer | Source | Access | Update |
|---|---|---|---|
| Ports Victoria – Wilson Spit (Geelong), Point Lonsdale, Hovell Pile, Breakwater Pier (Williamstown), Webb Dock, Melbourne VTS, South Wharf, Fawkner Beacon | [Ports Victoria](https://ports.vic.gov.au/boating-and-events/tides-waves-winds-weather/) via OMC PortWeather | fetched by the Action | ~10 min |
| BOM stations (15: Geelong Racecourse, Point Wilson, Avalon, Laverton, Point Cook, South Channel Island, Fawkner Beacon, St Kilda Harbour, Moorabbin Airport, Frankston Beach, Frankston Ballam Park, Melbourne Olympic Park, Aireys Inlet, She Oaks, Cerberus) | [Bureau of Meteorology](https://www.bom.gov.au/vic/observations/melbourne.shtml) | fetched by the Action | half-hourly |
| Open-Meteo wind model grid (10 points) | [Open-Meteo](https://open-meteo.com/) | live in the browser | hourly (model) |
| BayWinds link | [baywx.com.au](https://www.baywx.com.au) (graphs of BOM stations) | link only | – |

Several stations overlap with the Corio Bay site on purpose. Not included: the RGYC beacon (the club server blocks automated access), Weather Underground (needs a personal API key), the Ports Victoria Hastings and Flinders stations (Western Port), and the Queenscliff and Point Nepean Ports Victoria stations (tide and waves only). Ports Victoria positions come from their page and a Ports Victoria notice; the Breakwater Pier position is approximate. BOM positions are from the BOM station pages.

Readings are the property of the organisations above; this project only displays them. Model layers are estimates, not measurements.

## How it works

- Static site (`index.html`, no server). Everything specific to this place is in [`config/site.json`](config/site.json): stations, positions, map centre, time zone.
- A GitHub Action ([`update-wind.yml`](.github/workflows/update-wind.yml)) samples the sources about every 5 minutes. It runs for ~55 minutes and then starts itself again; the 30-minute cron line is only a safety net.
- Sources that block browsers (e.g. BOM) are fetched by the Action into `data/*.json`; sources with open access are read live in the browser.

## Historical data

Every reading is stored in [`data/log/`](data/log/) as one CSV per local day (`YYYY-MM-DD.csv`, time zone Australia/Melbourne for the day boundary):

`time_utc,source,id,name,lat,lon,kn,gust_kn,dir_deg`

Direction is where the wind blows **from**, in degrees. Sources: `bom`, `pv` (Ports Victoria), `openmeteo` (model). Rows are de-duplicated, so gaps fill in when a source catches up. The Layers panel on the site lists the days and links to each file.

## Run locally

```
python3 -m http.server 8000      # then open http://127.0.0.1:8000
bash scripts/log-data.sh         # fetch + log once (needs curl and jq)
```

## Other sites in this family

- [Corio Bay wind](https://joshua-tas.github.io/corio-bay-wind/) – Geelong, Victoria
- [Derwent / Hobart wind](https://joshua-tas.github.io/derwent-wind/) – Tasmania
- [Port Dalrymple wind](https://joshua-tas.github.io/port-dalrymple-wind/) – Tamar River, Tasmania
