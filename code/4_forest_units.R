# 4. Management units: mast-to-mast spans intersected with forest
#
# Forest = Nasjonalt grunnkart for arealanalyse (NIBIO, 2025 version) polygons with
# arealdekkeniva1 == "skog" (AR5-based forest cover). Read tile by tile with a spatial
# filter, intersected with the span polygons from code/3_spans.R.
#
# Input : data/derived/management/span_polygons.rds, spans.rds, the Grunnkart FGDB
# Output: data/derived/management/units.rds

source(here::here("_common.R"))
t_start <- Sys.time()
tile_size <- 10000

## ---- forest-units ----
span_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
spans     <- readRDS(file.path(dir_mgmt, "spans.rds"))
stopifnot(st_crs(span_poly)$epsg == crs_mgmt)
gk_layer <- "grunnkartflate"
gk_info <- st_layers(path_grunnkart)
stopifnot(gk_layer %in% gk_info$name,
          st_crs(gk_info$crs[[match(gk_layer, gk_info$name)]])$epsg == crs_mgmt)

# each span goes to the tile that holds its centroid; forest is read for the
# bounding box of those spans, so spans are not cut at tile edges
cent <- st_coordinates(st_point_on_surface(st_geometry(span_poly)))
span_poly$tile <- paste(floor(cent[, 1] / tile_size), floor(cent[, 2] / tile_size))
tiles <- split(seq_len(nrow(span_poly)), span_poly$tile)

sql <- paste0("SELECT arealdekkeniva2, skogbonitet FROM ", gk_layer, " WHERE arealdekkeniva1 = 'skog'")
units <- vector("list", length(tiles))
for (k in seq_along(tiles)) {
  sp <- span_poly[tiles[[k]], ]
  wkt <- st_as_text(st_as_sfc(st_bbox(sp)))
  forest <- st_read(path_grunnkart, query = sql, wkt_filter = wkt, quiet = TRUE)
  if (nrow(forest) == 0) next
  forest <- forest |> st_set_geometry("geometry") |> st_crop(st_bbox(sp)) |> st_make_valid() |>
    st_collection_extract("POLYGON", warn = FALSE)
  forest <- forest[lengths(st_intersects(forest, sp)) > 0, ]
  if (nrow(forest) == 0) next
  x <- suppressWarnings(st_intersection(sp |> select(span_id), forest |> select(arealdekkeniva2, skogbonitet)))
  x <- st_collection_extract(x, "POLYGON", warn = FALSE)
  # one unit per span and connected forest fragment; record the dominant forest type
  dom <- x |> mutate(a = as.numeric(st_area(geometry))) |> st_drop_geometry() |>
    group_by(span_id, arealdekkeniva2, skogbonitet) |> summarise(a = sum(a), .groups = "drop") |>
    group_by(span_id) |> slice_max(a, n = 1, with_ties = FALSE) |> ungroup() |>
    select(span_id, forest_type = arealdekkeniva2, site_index = skogbonitet)
  u <- x |> group_by(span_id) |> summarise(.groups = "drop") |>
    st_cast("MULTIPOLYGON") |> st_cast("POLYGON", warn = FALSE) |>
    left_join(dom, by = "span_id")
  units[[k]] <- u
  if (k %% 50 == 0) message(sprintf("tile %d / %d (%.1f min)", k, length(tiles),
                                    as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}
units <- bind_rows(units) |>
  mutate(area_m2 = as.numeric(st_area(geometry))) |>
  filter(area_m2 >= 1) |>                                  # slivers from the intersection
  arrange(span_id) |>
  mutate(polygon_id = sprintf("U%07d", row_number())) |>
  left_join(spans |> select(span_id, corridor_id, lokalID, kV, kv_class, role, applied_half_m,
                            mast_from_id, mast_from_x, mast_from_y, mast_to_id, mast_to_x, mast_to_y,
                            span_resolved), by = "span_id")

## ---- check-units ----
checks <- list(
  invalid   = sum(!st_is_valid(units)),
  overlaps  = sum(lengths(st_overlaps(units))) / 2,
  no_mast   = sum(!units$span_resolved),
  spans_with_forest = n_distinct(units$span_id),
  spans_total = nrow(spans),
  forest_share = sum(units$area_m2) / sum(span_poly$area_m2)
)
saveRDS(units, file.path(dir_mgmt, "units.rds"))
saveRDS(checks, file.path(dir_mgmt, "units_checks.rds"))
message(sprintf("%s management units in %s spans; forest is %.0f %% of the footprint; %d invalid, %d overlapping pairs; %.1f min",
                format(nrow(units), big.mark = ","), format(checks$spans_with_forest, big.mark = ","),
                100 * checks$forest_share, checks$invalid, checks$overlaps,
                as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
