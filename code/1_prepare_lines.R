# 1. Select NVE overhead powerlines that intersect the AOI
#
# Input : NVE Kraftnett download (2026-10-20), data/aoi.shp
# Output: data/derived/lines_aoi.rds       all segments that touch the AOI (not clipped)
#         data/derived/lines_aoi_clip.rds  the same segments clipped to the AOI
#         tables/lines_*.csv               summary tables

source(here::here("_common.R"))

## ---- read-lines ----
aoi   <- st_read(path_aoi, quiet = TRUE)
lines <- st_read(path_nve_lines, quiet = TRUE)        # EPSG:25832, 3D LineString
stopifnot(st_crs(lines) == st_crs(aoi))

# keep every segment that touches the AOI
lines_aoi <- lines[lengths(st_intersects(lines, aoi)) > 0, ] |>
  st_zm() |>
  mutate(
    kV       = as.numeric(spenningkV),
    kv_class = kv_to_class(kV),
    level    = recode(as.character(nveNettniv), !!!grid_levels, .default = "Unspecified"),
    len_m    = as.numeric(st_length(geometry))
  )

## ---- clip-lines ----
# only segments that cross the AOI boundary need cutting
crosses <- lengths(st_intersects(lines_aoi, st_cast(st_geometry(aoi), "MULTILINESTRING"))) > 0
cut <- st_intersection(lines_aoi[crosses, ], st_geometry(aoi)) |>
  st_collection_extract("LINESTRING", warn = FALSE) |>
  group_by(lokalID) |>                       # re-assemble pieces of the same segment
  summarise(across(-geometry, first), do_union = TRUE, .groups = "drop")
lines_aoi_clip <- bind_rows(lines_aoi[!crosses, ], cut) |>
  mutate(len_m = as.numeric(st_length(geometry)))

## ---- save-lines ----
saveRDS(lines_aoi, file.path(dir_derived, "lines_aoi.rds"))
saveRDS(lines_aoi_clip, file.path(dir_derived, "lines_aoi_clip.rds"))

st_drop_geometry(lines_aoi) |> length_summary(kv_class) |>
  mutate(across(where(is.double), \(x) round(x, 2))) |>
  write_csv(file.path(dir_tables, "lines_by_class.csv"))
st_drop_geometry(lines_aoi_clip) |> length_summary(kv_class) |>
  mutate(across(where(is.double), \(x) round(x, 2))) |>
  write_csv(file.path(dir_tables, "lines_by_class_clipped.csv"))

message(sprintf("%s segments touch the AOI: %s km in total, %s km inside the AOI",
                format(nrow(lines_aoi), big.mark = ","),
                format(round(sum(lines_aoi$len_m) / 1000), big.mark = ","),
                format(round(sum(lines_aoi_clip$len_m) / 1000), big.mark = ",")))
