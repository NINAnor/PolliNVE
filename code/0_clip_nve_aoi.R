# Clip the NVE Kraftnett layers (Kraftlinje and Mast) to the AOI.
# Input:  data/NVE_27nov2026/NVEKartdata/NVEData/Kraftnett/  (downloaded 2026-11-27)
# Output: data/NVE_27nov2026/Kraftnett_Kraftlinje_aoi.shp
#         data/NVE_27nov2026/Kraftnett_Mast_aoi.shp
# CRS is kept as ETRS89 / UTM 32N (EPSG:25832).

source(here::here("_common.R"))

dir_in  <- here("data", "NVE_27nov2026", "NVEKartdata", "NVEData", "Kraftnett")
dir_out <- here("data", "NVE_27nov2026")

## ---- clip-nve ----
aoi <- st_read(path_aoi, quiet = TRUE) |> st_transform(25832) |> st_union() |> st_make_valid()

# Z values are kept (3D lines -> ARCZ, 3D points -> POINTZ)
write_shp <- function(x, path, shpt) {
  st_write(x, path, delete_dsn = file.exists(path), quiet = TRUE,
           layer_options = c("ENCODING=UTF-8", paste0("SHPT=", shpt)))
}

# Lines: keep lines that touch the AOI; cut only those that cross the boundary
lines <- st_read(file.path(dir_in, "Kraftnett_Kraftlinje.shp"), quiet = TRUE)
stopifnot(st_crs(lines)$epsg == 25832)
lines <- lines[lengths(st_intersects(lines, aoi)) > 0, ]
inside <- lengths(st_within(lines, aoi)) > 0
lines_clip <- rbind(
  lines[inside, ],
  suppressWarnings(st_intersection(lines[!inside, ], aoi)) |>
    st_collection_extract("LINESTRING")
)
write_shp(lines_clip, file.path(dir_out, "Kraftnett_Kraftlinje_aoi.shp"), "ARCZ")

# Masts: points inside the AOI
mast <- st_read(file.path(dir_in, "Kraftnett_Mast.shp"), quiet = TRUE)
stopifnot(st_crs(mast)$epsg == 25832)
mast_aoi <- mast[lengths(st_intersects(mast, aoi)) > 0, ]
write_shp(mast_aoi, file.path(dir_out, "Kraftnett_Mast_aoi.shp"), "POINTZ")

message(sprintf("Kraftlinje: %d features (%.0f km) | Mast: %d of %d points",
                nrow(lines_clip), sum(st_length(st_zm(lines_clip))) / 1000,
                nrow(mast_aoi), nrow(mast)))
