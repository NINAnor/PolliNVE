# powerlines4bees

Measures to improve wild bee species richness in powerline clearings. This repository holds the code and the methods log for preparing the powerline data. The data itself is not in the repository.

The running record of the methods, decisions and descriptive statistics is
[`powerlines4bees_descriptive.qmd`](powerlines4bees_descriptive.qmd). The rendered version is `powerlines4bees_descriptive.html`.

## Pipeline

Run from the repository root, in this order:

| Step | Script | Input | Output |
|---|---|---|---|
| 1 | `scripts/explore_powerlines.py` | `kraftlinje_aoi.parquet`, `aoi.shp` | Descriptive line statistics in `pictures/` |
| 2 | `scripts/clean_fragments.py` | `kraftlinje_aoi.parquet` | `kraftlinje_aoi_clean.shp`, `kraftlinje_aoi_removed_fragments.shp` |
| 3 | `scripts/corridor_stats.py` | `kraftlinje_aoi_clean.shp`, `aoi.shp` | `kraftlinje_corridors.gpkg`, plus `pictures/corridor_*` |

```bash
python -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/explore_powerlines.py
.venv/bin/python scripts/clean_fragments.py
.venv/bin/python scripts/corridor_stats.py
quarto render powerlines4bees_descriptive.qmd   # uses QUARTO_PYTHON=.venv/bin/python
```

## Data (not tracked)

The data lives on the NINA project drive (`Projects/NVE_powerlines_bees`) and is listed in `.gitignore`:

- `kraftlinje_aoi.parquet`: NVE Kraftnett overhead lines (`EL_Luftlinje`) that intersect the AOI, downloaded on 2026-10-20 from NVE's download service (NVEs nedlastningsløsning)
- `aoi.shp`: the study area, in EPSG:25832
- Derived layers: `kraftlinje_aoi_clean.shp` and `kraftlinje_corridors.gpkg`

Note: `kraftlinje_aoi.qmd` in the data folder is a QGIS metadata file, not a Quarto document.
