# 6. Key figures of the management-unit run and a short methods note for the delivery
#
# Input : data/derived/management/*.rds, delivery/PolliNVE_review.csv
# Output: tables/management_summary.csv, delivery/PolliNVE_methods_note.md

source(here::here("_common.R"))
dir_out <- file.path(dir_mgmt, "delivery")

## ---- management-summary ----
info   <- readRDS(file.path(dir_mgmt, "spans_info.rds"))
checks <- readRDS(file.path(dir_mgmt, "units_checks.rds"))
spans  <- readRDS(file.path(dir_mgmt, "spans.rds"))
pieces <- readRDS(file.path(dir_mgmt, "pieces.rds"))
span_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
units  <- st_read(file.path(dir_out, "PolliNVE_management_units.gpkg"), "management_units", quiet = TRUE)
review <- read_csv(file.path(dir_out, "PolliNVE_review.csv"), show_col_types = FALSE)

summary_tbl <- tribble(
  ~item, ~value,
  "Line pieces (vertex to vertex)", nrow(pieces),
  "Parallel piece pairs", info$pairs,
  "Shared-corridor groups", n_distinct(na.omit(pieces$group)),
  "Line length in shared corridors (km)", round(sum(pieces$len[!is.na(pieces$group)]) / 1000, 1),
  "Line length, total (km)", round(sum(pieces$len) / 1000, 1),
  "Centreline shift, median (m)", round(median(info$shift$shift_m), 1),
  "Centreline shift, 95th percentile (m)", round(quantile(info$shift$shift_m, 0.95), 1),
  "Masts within 1 km of the AOI", info$n_masts,
  "Masts used as span ends", info$n_masts_used,
  "Spans", nrow(spans),
  "Spans with a mast at both ends", sum(spans$span_resolved),
  "Spans dropped (outside the AOI)", info$spans_dropped,
  "Corridor footprint (daa)", round(sum(span_poly$area_m2) / 1000),
  "Spans with forest", checks$spans_with_forest,
  "Management units", nrow(units),
  "Management unit area (daa)", round(sum(units$area_m2) / 1000),
  "Forest share of footprint (%)", round(100 * checks$forest_share, 1),
  "Units with no raster values", sum(is.na(units$control_median)),
  "Invalid geometries", checks$invalid,
  "Overlapping unit pairs", checks$overlaps
)
write_csv(summary_tbl, file.path(dir_tables, "management_summary.csv"))

## ---- methods-note ----
v <- setNames(summary_tbl$value, summary_tbl$item)
f <- \(x) format(x, big.mark = ",", scientific = FALSE)
note <- c(
  "# PolliNVE management units: methods note",
  "",
  sprintf("Made %s by NINA for NVE. Coordinate system: ETRS89 / UTM zone 33N (EPSG:25833).", Sys.Date()),
  "",
  "## Inputs",
  "- NVE Kraftnett, downloaded 2026-11-27: Kraftlinje (overhead lines) and Mast.",
  "- Clearing width for each voltage: `PolliNVE_clearing_width_lookup.csv` (total width; half is buffered on each side).",
  "- Forest: Nasjonalt grunnkart for arealanalyse (NIBIO, 2025), polygons with `arealdekkeniva1 = skog`.",
  "- Predicted management effects: five-band raster, 50 m cells, WGS 84 / UTM 33N (EPSG:32633).",
  "",
  "## Method",
  "1. Lines are split at every vertex. Pieces of different lines that run within each other's clearing",
  "   (bearing within 20 degrees, mid-points within the sum of the two half-widths) form a shared corridor.",
  "2. In each shared corridor the best-mapped line (most vertices on masts with the same owner) is the reference.",
  "   The shared centreline is the reference line moved to the mean of itself and the nearest point on each",
  "   parallel line.",
  "3. Masts are matched to line vertices within 5 m. Spans run from mast to mast along the reference",
  "   (or single) line, and also break where a line starts, ends or enters a shared corridor.",
  "4. The corridor footprint is the union of every line's clearing buffer (also the parallel lines), so the",
  "   combined clearing of parallel lines is kept. Each part of the footprint goes to the nearest span",
  "   (Voronoi partition of points every 5 m along the spans), so spans share boundaries, do not overlap and",
  "   cover the footprint. Where corridors cross, the area is split by distance to each line.",
  "5. Spans are intersected with forest. Each connected forest fragment in a span is one management unit.",
  "6. For each unit the coverage-weighted median and 75th percentile of each raster band are calculated with",
  "   exactextractr on the source grid. ETRS89 and WGS 84 differ by less than 1 m here, so the raster was",
  "   relabelled to EPSG:25833 without resampling.",
  "",
  "## Key figures",
  sprintf("- %s: %s", names(v), f(v)),
  "",
  "## Files",
  "- `PolliNVE_management_units.gpkg`: layer `management_units` (one row per unit) and layer `span_footprints`.",
  "- `PolliNVE_management_effects_masked.tif`: the five bands, cells touching a management unit only.",
  "- `PolliNVE_corridor_line_lookup.csv`: every NVE line segment, its corridor, role and applied width.",
  "- `PolliNVE_review.csv`: spans, masts and units that need checking.",
  "",
  "## Open decisions",
  "- `should_manage` is empty: no decision rule has been agreed.",
  "- Spans without a mast at one or both ends (mainly Elvia's regional lines, whose masts are not in the",
  "  NVE Mast layer) are bounded by line vertices and listed for review."
)
writeLines(note, file.path(dir_out, "PolliNVE_methods_note.md"))
file.copy(path_width_lookup, file.path(dir_out, "PolliNVE_clearing_width_lookup.csv"), overwrite = TRUE)
message("Summary and methods note written")
