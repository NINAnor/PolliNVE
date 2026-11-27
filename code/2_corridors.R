# 2. Powerline clearing (corridor) polygons and areas
#
# Each segment is buffered by the half-width of its voltage class, clipped to the AOI,
# and overlapping corridors are dissolved so that ground is counted once.
# Where corridors of different classes overlap, the higher-voltage class keeps the area.
#
# Input : data/derived/lines_aoi.rds, data/derived/lines_aoi_clip.rds, data/aoi.shp
# Output: data/derived/kraftlinje_corridors.gpkg   corridor polygons (for QGIS)
#         data/derived/segments_area.rds           line length and clearing area per segment
#         tables/corridor_*.csv                    summary tables
#         tables/ and data/clearing_width_lookup.csv  clearing width for each spenningkV

source(here::here("_common.R"))

## ---- buffer-lines ----
aoi        <- st_read(path_aoi, quiet = TRUE)
aoi_line   <- st_cast(st_geometry(aoi), "MULTILINESTRING")
lines      <- readRDS(file.path(dir_derived, "lines_aoi.rds")) |>   # all segments, incl. small fragments
  filter(!is.na(kv_class)) |>                         # 1 segment has no voltage
  left_join(corridor_classes |> select(kv_class, half_width_m, priority), by = "kv_class")

buffers <- lines |>
  select(lokalID, kV, kv_class, half_width_m, priority, level, eier, driftsatt) |>
  st_buffer(dist = lines$half_width_m, nQuadSegs = 4)   # round caps and joins

# clip to the AOI (only buffers that cross the boundary need cutting)
crosses <- lengths(st_intersects(buffers, aoi_line)) > 0
buffers <- bind_rows(
  buffers[!crosses, ],
  st_intersection(buffers[crosses, ], st_geometry(aoi)) |>
    st_collection_extract("POLYGON", warn = FALSE) |>
    group_by(across(-geometry)) |> summarise(.groups = "drop")
) |>
  filter(!st_is_empty(geometry)) |>
  mutate(nominal_m2 = as.numeric(st_area(geometry)))

## ---- dissolve-classes ----
# one dissolved polygon per class, then remove what higher-priority classes already cover
class_union <- buffers |>
  group_by(kv_class, priority) |>
  summarise(.groups = "drop") |>
  arrange(priority)

resolved <- vector("list", nrow(class_union))
claimed  <- NULL
for (i in seq_len(nrow(class_union))) {
  g <- st_geometry(class_union)[i]
  resolved[[i]] <- if (is.null(claimed)) g else st_difference(g, claimed)
  claimed <- if (is.null(claimed)) g else st_union(claimed, g)
}
corridors <- st_sf(
  kv_class = class_union$kv_class,
  geometry = do.call(c, resolved)
) |>
  left_join(corridor_classes |> select(kv_class, half_width_m), by = "kv_class") |>
  mutate(area_m2 = as.numeric(st_area(geometry)))

## ---- allocate-area ----
# Exact area per class x grid level x owner: each group's dissolved buffer
# intersected with its class's resolved corridor. Groups within a class can
# overlap each other, so their areas are scaled to sum to the class area.
groups <- buffers |>
  group_by(kv_class, level, eier) |>
  summarise(nominal_m2 = sum(nominal_m2), .groups = "drop")
groups$area_raw_m2 <- map_dbl(seq_len(nrow(groups)), \(i) {
  r <- st_geometry(corridors)[corridors$kv_class == groups$kv_class[i]]
  as.numeric(sum(st_area(st_intersection(st_geometry(groups)[i], r))))
})
groups <- groups |>
  st_drop_geometry() |>
  left_join(st_drop_geometry(corridors) |> select(kv_class, class_m2 = area_m2), by = "kv_class") |>
  group_by(kv_class) |>
  mutate(area_m2 = area_raw_m2 * class_m2 / sum(area_raw_m2)) |>
  ungroup()

# Segments inherit their group's area in proportion to their own buffer area
# (used for the breakdowns by kV value and commissioning year).
len_in_aoi <- readRDS(file.path(dir_derived, "lines_aoi_clip.rds")) |>
  st_drop_geometry() |>
  select(lokalID, len_in_aoi_m = len_m)
segments <- buffers |>
  st_drop_geometry() |>
  left_join(groups |> select(kv_class, level, eier, grp_nominal = nominal_m2, grp_area = area_m2),
            by = c("kv_class", "level", "eier")) |>
  mutate(area_m2 = grp_area * nominal_m2 / grp_nominal) |>
  select(-grp_nominal, -grp_area) |>
  left_join(len_in_aoi, by = "lokalID")

## ---- save-corridors ----
saveRDS(segments, file.path(dir_derived, "segments_area.rds"))

gpkg <- file.path(dir_derived, "kraftlinje_corridors.gpkg")
write_gpkg(corridors |> mutate(kv_class = as.character(kv_class), area_daa = area_m2 / 1000),
           gpkg, layer = "corridors_by_class")

stopifnot(abs(sum(segments$area_m2) - sum(corridors$area_m2)) < 1)

st_drop_geometry(corridors) |>
  left_join(segments |> group_by(kv_class) |>
              summarise(line_km = sum(len_in_aoi_m) / 1000, nominal_m2 = sum(nominal_m2)),
            by = "kv_class") |>
  transmute(kv_class, half_width_m, line_km,
            nominal_daa = nominal_m2 / 1000, area_daa = area_m2 / 1000,
            overlap_removed_daa = nominal_daa - area_daa) |>
  mutate(across(where(is.double), \(x) round(x, 1))) |>
  write_csv(file.path(dir_tables, "corridor_by_class.csv"))

message(sprintf("Clearing area: %s daa (%.2f%% of the AOI)",
                format(round(sum(corridors$area_m2) / 1000), big.mark = ","),
                100 * sum(corridors$area_m2) / as.numeric(sum(st_area(aoi)))))

## ---- width-lookup ----
# Lookup table of clearing widths for every voltage (spenningkV) in the study area
kv_notes <- c(`8.7` = "Unusual voltage, possibly an error in the NVE data",
              `9.5` = "Unusual voltage; imagery confirms it fits < 10 kV",
              `10` = "Not measured; assigned to nearest class",
              `22.798` = "Unusual voltage, possibly an error in the NVE data; over open land, no visible clearing",
              `55` = "Not measured; assigned to nearest class",
              `60` = "Not measured; assigned to nearest class")
segments |>
  group_by(spenningkV = kV, kv_class) |>
  summarise(n_segments = n(), line_km_in_aoi = round(sum(len_in_aoi_m) / 1000, 2), .groups = "drop") |>
  left_join(corridor_classes |> select(kv_class, half_width_m, priority), by = "kv_class") |>
  transmute(spenningkV, kv_class, clearing_width_m = 2 * half_width_m,
            buffer_per_side_m = half_width_m, overlap_priority = priority,
            n_segments, line_km_in_aoi,
            note = unname(coalesce(kv_notes[format(spenningkV, drop0trailing = TRUE)], ""))) |>
  arrange(spenningkV) -> width_lookup
write_csv(width_lookup, file.path(dir_tables, "clearing_width_lookup.csv"))   # tracked in git
write_csv(width_lookup, here("data", "clearing_width_lookup.csv"))           # copy next to the GIS data
