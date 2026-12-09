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

# coverage-weighted median and 75th percentile of each band for a set of units
summarise_raster <- function(u) {
  u_r <- st_transform(u, crs(r))   # ETRS89 -> WGS 84: null transformation, coordinates unchanged
  stats <- exact_extract(r, u_r, fun = c("median", "quantile", "count"), quantiles = 0.75,
                         progress = FALSE)
  names(stats) <- names(stats) |>
    str_replace("^median\\.(.*)$", "\\1_median") |>
    str_replace("^q75\\.(.*)$", "\\1_p75") |>
    str_replace("^count\\.(.*)$", "\\1_count")
  u |>
    select(-any_of(c(names(stats), "raster_coverage", "cells_covered"))) |>
    bind_cols(stats) |>
    mutate(raster_coverage = pmin(1, control_count * cell_m2 / area_m2),   # share of the unit with raster values
           cells_covered = round(control_count, 2),
           across(ends_with("_median") | ends_with("_p75"), \(x) ifelse(control_count > 0, x, NA))) |>
    select(-ends_with("_count"))
}
units <- summarise_raster(units)
units_pre_ids <- units$polygon_id

## ---- small-fragments ----
# Units smaller than frag_min_m2 are mostly where a jagged forest edge crosses the
# corridor edge. If their priority value is below frag_merge_value (or missing) they
# are dropped; otherwise they are merged into the nearest larger unit of the same span
# (which may then be multi-part), and that unit's raster statistics are recalculated.
# A fragment whose span has no larger unit (a very short span, typically at a mast where a
# shared corridor starts or ends) is merged into a larger unit of a neighbouring span that
# lies within 1 m of it, preferring one on the same line; if there is none it is kept as it is.
v     <- units$d_cutremove_vs_cut_median
small <- units$area_m2 < frag_min_m2
to_drop  <- small & (is.na(v) | v < frag_merge_value)
to_merge <- which(small & !to_drop)
big <- which(!small)
merge_to <- vapply(to_merge, \(i) {
  cand <- big[units$span_id[big] == units$span_id[i]]
  if (length(cand) == 0) return(NA_integer_)
  cand[which.min(st_distance(units[i, ], units[cand, ]))]
}, integer(1))
orphan <- which(is.na(merge_to))
if (length(orphan) > 0) {
  near <- st_is_within_distance(units[to_merge[orphan], ], units[big, ], dist = 1)
  merge_to[orphan] <- vapply(seq_along(orphan), \(j) {
    cand <- big[near[[j]]]
    if (length(cand) == 0) return(NA_integer_)
    i <- to_merge[orphan[j]]
    same <- cand[units$lokalID[cand] %in% units$lokalID[i]]
    if (length(same) > 0) cand <- same
    cand[which.min(st_distance(units[i, ], units[cand, ]))]
  }, integer(1))
}
frag_info <- c(dropped = sum(to_drop), merged = sum(!is.na(merge_to)), kept_alone = sum(is.na(merge_to)))
merged_geom <- tibble(target = merge_to, frag = to_merge) |> filter(!is.na(target)) |>
  group_by(target) |>
  summarise(geom = list(st_union(c(st_geometry(units)[target[1]], st_geometry(units)[frag]))), .groups = "drop")
st_geometry(units)[merged_geom$target] <- st_cast(do.call(c, merged_geom$geom), "MULTIPOLYGON")
units$area_m2[merged_geom$target] <- as.numeric(st_area(st_geometry(units)[merged_geom$target]))
units <- units[-c(which(to_drop), to_merge[!is.na(merge_to)]), ]
redo <- units$polygon_id %in% units_pre_ids[merged_geom$target]
units <- bind_rows(units[!redo, ] |> st_cast("MULTIPOLYGON"),
                   summarise_raster(units[redo, ]) |> st_cast("MULTIPOLYGON")) |>
  arrange(polygon_id) |>
  mutate(n_parts = lengths(geometry),
         priority = priority_class(d_cutremove_vs_cut_median))
u_r <- st_transform(units, crs(r))
saveRDS(frag_info, file.path(dir_mgmt, "fragments.rds"))
# light table of the units for the priority figures in the report
pt <- st_coordinates(st_point_on_surface(st_geometry(units)))
saveRDS(st_drop_geometry(units) |>
          transmute(polygon_id, span_id, kv_class, eier, grid_level, area_m2, n_parts,
                    d_cutremove_vs_cut_median, d_cutremove_vs_cut_p75, priority,
                    x = pt[, 1], y = pt[, 2]),
        file.path(dir_mgmt, "units_priority.rds"))
message(sprintf("Small fragments (< %d m2): %d dropped, %d merged, %d kept alone",
                frag_min_m2, frag_info[["dropped"]], frag_info[["merged"]], frag_info[["kept_alone"]]))

## ---- masked-raster ----
# cells touched by a management unit keep their values; all other cells are NA
mask_r <- rasterize(vect(u_r), r[[1]], touches = TRUE)
r_mask <- mask(crop(r, ext(vect(u_r)), snap = "out"), crop(mask_r, ext(vect(u_r)), snap = "out"))
crs(r_mask) <- "EPSG:25833"   # relabel only; see the note at the top
names(r_mask) <- names(band_names)

## ---- export ----
gpkg_units <- units |>
  transmute(polygon_id, span_id, corridor_id, lokalID, kV, kv_class = str_replace(kv_class, "–", "-"),
            role, applied_width_m = 2 * applied_half_m,
            eier, eierOrgnr, nettnivaa, nveNettniv, grid_level, line_name, n_lines, eier_all, nveNettniv_all,
            mast_from_id, mast_from_x, mast_from_y, mast_to_id, mast_to_x, mast_to_y, span_resolved,
            area_m2, raster_coverage, cells_covered,
            across(ends_with("_median")), across(ends_with("_p75")), priority, n_parts)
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
st_drop_geometry(units) |>
  group_by(priority) |>
  summarise(units = n(), area_daa = sum(area_m2) / 1000, .groups = "drop") |>
  mutate(units_pct = 100 * units / sum(units), area_pct = 100 * area_daa / sum(area_daa),
         across(where(is.double), \(x) round(x, 1))) |>
  write_csv(file.path(dir_tables, "management_by_priority.csv"))
count(review, issue, name = "n") |> arrange(desc(n)) |>
  write_csv(file.path(dir_tables, "management_review_counts.csv"))

message(sprintf("%s units summarised; %d with no raster values; masked raster %d x %d cells; %.1f min",
                format(nrow(units), big.mark = ","), sum(is.na(units$control_median)),
                nrow(r_mask), ncol(r_mask), as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
