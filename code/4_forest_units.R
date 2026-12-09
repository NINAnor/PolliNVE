# 4. Management units: mast-to-mast spans intersected with forest
#
# Forest = Skogressurskart SR16 (NIBIO, vector version, EPSG:25833). Only the geometry is
# used: the SR16 polygons are dissolved into one forest mask (this also removes the copy
# of each polygon that SR16 holds twice), and no SR16 attributes are joined. A management
# unit is one connected piece of forest inside one span, i.e. the corridor in forest.
# The owner and grid level of the line are added from Kraftlinje (table join on lokalID).
# SR16 is read tile by tile with a spatial filter.
#
# Input : data/derived/management/span_polygons.rds, spans.rds, the SR16 FGDB,
#         Kraftnett_Kraftlinje (27 Nov 2026) for the line attributes
# Output: data/derived/management/units.rds

source(here::here("_common.R"))
t_start <- Sys.time()
tile_size <- 10000

## ---- forest-units ----
span_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
spans     <- readRDS(file.path(dir_mgmt, "spans.rds"))
stopifnot(st_crs(span_poly)$epsg == crs_mgmt)
sr16_info <- st_layers(path_sr16)
stopifnot(sr16_layer %in% sr16_info$name,
          st_crs(sr16_info$crs[[match(sr16_layer, sr16_info$name)]])$epsg == crs_mgmt)

# each span goes to the tile that holds its centroid; forest is read for the
# bounding box of those spans, so spans are not cut at tile edges
cent <- st_coordinates(st_point_on_surface(st_geometry(span_poly)))
span_poly$tile <- paste(floor(cent[, 1] / tile_size), floor(cent[, 2] / tile_size))
tiles <- split(seq_len(nrow(span_poly)), span_poly$tile)

units <- vector("list", length(tiles))
for (k in seq_along(tiles)) {
  sp <- span_poly[tiles[[k]], ]
  bb <- st_as_sfc(st_bbox(sp))
  forest <- st_read(path_sr16, query = paste("SELECT gid FROM", sr16_layer),
                    wkt_filter = st_as_text(bb), quiet = TRUE)
  if (nrow(forest) == 0) next
  forest <- st_geometry(forest)
  forest <- forest[lengths(st_intersects(forest, sp)) > 0]
  if (length(forest) == 0) next
  # dissolve SR16 into one forest mask, then overlay with the spans (geometry only)
  mask <- forest |> st_make_valid() |> st_crop(st_bbox(sp)) |> st_union() |> st_make_valid()
  x <- suppressWarnings(st_intersection(sp |> select(span_id), mask))
  # one unit per span and connected piece of forest
  units[[k]] <- x |> st_collection_extract("POLYGON", warn = FALSE) |>
    group_by(span_id) |> summarise(.groups = "drop") |>
    st_cast("MULTIPOLYGON") |> st_cast("POLYGON", warn = FALSE)
  if (k %% 50 == 0) message(sprintf("tile %d / %d (%.1f min)", k, length(tiles),
                                    as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

# line attributes: owner and grid level of the reference (or single) line, and the
# owners of the parallel lines it covers in a shared corridor
line_attr <- st_read(path_lines_2711, quiet = TRUE) |> st_drop_geometry() |>
  transmute(lokalID, eier, eierOrgnr, nettnivaa, nveNettniv,
            grid_level = unname(grid_levels[as.character(nveNettniv)]), line_name = navn)
stopifnot(!anyDuplicated(line_attr$lokalID))
par_owner <- spans |> select(span_id, lokalID, par_ids) |>
  mutate(ids = strsplit(paste(lokalID, par_ids, sep = ";"), ";")) |>
  select(span_id, ids) |> unnest(ids) |> filter(ids != "") |>
  left_join(line_attr |> select(lokalID, eier, nveNettniv), by = c("ids" = "lokalID")) |>
  group_by(span_id) |>
  summarise(n_lines = n_distinct(ids),
            eier_all = paste(sort(unique(na.omit(eier))), collapse = ";"),
            nveNettniv_all = paste(sort(unique(na.omit(nveNettniv))), collapse = ";"), .groups = "drop")

units <- bind_rows(units) |>
  mutate(area_m2 = as.numeric(st_area(geometry))) |>
  filter(area_m2 >= 1) |>                                  # slivers from the intersection
  arrange(span_id) |>
  mutate(polygon_id = sprintf("U%07d", row_number())) |>
  left_join(spans |> select(span_id, corridor_id, lokalID, kV, kv_class, role, applied_half_m,
                            mast_from_id, mast_from_x, mast_from_y, mast_to_id, mast_to_x, mast_to_y,
                            span_resolved), by = "span_id") |>
  left_join(line_attr, by = "lokalID") |>
  left_join(par_owner, by = "span_id")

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
