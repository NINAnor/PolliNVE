# 5. Summarise the predicted management effects for each management unit, and export
#
# exactextractr summarises the five raster bands on the source 50 m grid (EPSG:32633),
# weighting each cell by the fraction of it covered by the unit. ETRS89 and WGS 84
# differ by < 1 m here, so the units are only relabelled, not resampled.
#
# Input : data/derived/management/units.rds, review_spans.csv, corridor_line_lookup.csv,
#         data/Predicted management effects.tif
# Output: data/derived/management/delivery/
#           PolliNVE_management_units.gpkg   management units with raster statistics
#           PolliNVE_management_effects_masked.tif
#           PolliNVE_corridor_line_lookup.csv, PolliNVE_review.csv
#         tables/management_*.csv  summary tables for the report

source(here::here("_common.R"))
suppressPackageStartupMessages({ library(terra); library(exactextractr) })
t_start <- Sys.time()
dir_out <- file.path(dir_mgmt, "delivery")
dir.create(dir_out, showWarnings = FALSE)

## ---- raster-summary ----
units <- readRDS(file.path(dir_mgmt, "units.rds"))
r <- rast(path_mgmt_tif)
band_names <- c(control = "BeeSRcontrol", cut = "BeeSRcut", cut_remove = "BeeSRcutANDremove",
                d_cutremove_vs_cut = "CutRemoveVsCut", d_cutremove_vs_control = "CutRemoveVsUnCut")
stopifnot(identical(unname(names(r)), unname(band_names)), crs(r, describe = TRUE)$code == "32633")
names(r) <- names(band_names)
cell_m2 <- prod(res(r))

u_r <- st_transform(units, crs(r))   # ETRS89 -> WGS 84: null transformation, coordinates unchanged
stats <- exact_extract(r, u_r, fun = c("median", "quantile", "count"), quantiles = 0.75,
                       progress = FALSE)
names(stats) <- names(stats) |>
  str_replace("^median\\.(.*)$", "\\1_median") |>
  str_replace("^q75\\.(.*)$", "\\1_p75") |>
  str_replace("^count\\.(.*)$", "\\1_count")
units <- bind_cols(units, stats) |>
  mutate(raster_coverage = pmin(1, control_count * cell_m2 / area_m2),   # share of the unit with raster values
         cells_covered = round(control_count, 2),
         should_manage = NA)                                           # no decision rule supplied yet
units <- units |>
  mutate(across(ends_with("_median") | ends_with("_p75"), \(x) ifelse(control_count > 0, x, NA))) |>
  select(-ends_with("_count"))

## ---- masked-raster ----
# cells touched by a management unit keep their values; all other cells are NA
mask_r <- rasterize(vect(u_r), r[[1]], touches = TRUE)
r_mask <- mask(crop(r, ext(vect(u_r)), snap = "out"), crop(mask_r, ext(vect(u_r)), snap = "out"))
crs(r_mask) <- "EPSG:25833"   # relabel only; see the note at the top
names(r_mask) <- names(band_names)

## ---- export ----
gpkg_units <- units |>
  transmute(polygon_id, span_id, corridor_id, lokalID, kV, kv_class = str_replace(kv_class, "–", "-"),
            role, applied_width_m = 2 * applied_half_m, forest_type, site_index,
            mast_from_id, mast_from_x, mast_from_y, mast_to_id, mast_to_x, mast_to_y, span_resolved,
            area_m2, raster_coverage, cells_covered,
            across(ends_with("_median")), across(ends_with("_p75")), should_manage)
write_gpkg(gpkg_units, file.path(dir_out, "PolliNVE_management_units.gpkg"), layer = "management_units")
spans_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
write_gpkg(spans_poly |> select(span_id, corridor_id, area_m2),
           file.path(dir_out, "PolliNVE_management_units.gpkg"), layer = "span_footprints", append = TRUE)
tmp_tif <- file.path(tempdir(), "PolliNVE_management_effects_masked.tif")
writeRaster(r_mask, tmp_tif, overwrite = TRUE, gdal = c("COMPRESS=DEFLATE", "TILED=YES"))
file.copy(tmp_tif, file.path(dir_out, "PolliNVE_management_effects_masked.tif"), overwrite = TRUE)

file.copy(file.path(dir_mgmt, "corridor_line_lookup.csv"),
          file.path(dir_out, "PolliNVE_corridor_line_lookup.csv"), overwrite = TRUE)
review <- read_csv(file.path(dir_mgmt, "review_spans.csv"), show_col_types = FALSE, col_types = cols(.default = "c"))
review <- bind_rows(
  review,
  st_drop_geometry(units) |> filter(raster_coverage < 0.5) |>
    transmute(span_id = as.character(span_id), polygon_id, corridor_id,
              issue = "raster covers less than half of the unit",
              detail = sprintf("coverage %.2f", raster_coverage))
)
write_csv(review, file.path(dir_out, "PolliNVE_review.csv"), na = "")

## ---- summary-tables ----
st_drop_geometry(units) |>
  group_by(kv_class) |>
  summarise(units = n(), spans = n_distinct(span_id), area_daa = sum(area_m2) / 1000,
            spans_resolved_pct = 100 * mean(span_resolved),
            control_median = median(control_median, na.rm = TRUE),
            cut_remove_median = median(cut_remove_median, na.rm = TRUE),
            gain_median = median(d_cutremove_vs_control_median, na.rm = TRUE), .groups = "drop") |>
  mutate(across(where(is.double), \(x) round(x, 2))) |>
  write_csv(file.path(dir_tables, "management_by_class.csv"))
count(review, issue, name = "n") |> arrange(desc(n)) |>
  write_csv(file.path(dir_tables, "management_review_counts.csv"))

message(sprintf("%s units summarised; %d with no raster values; masked raster %d x %d cells; %.1f min",
                format(nrow(units), big.mark = ","), sum(is.na(units$control_median)),
                nrow(r_mask), ncol(r_mask), as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
