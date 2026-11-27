# 2. Remove small disconnected fragments
#
# A fragment is a group of segments that touch each other (within snap_tol)
# but no other line, and whose total length is below min_group_len.
# Real isolated overhead stretches (e.g. between underground cable sections)
# are longer than this and are kept.
#
# Input : data/derived/lines_aoi.rds
# Output: data/derived/lines_clean.rds
#         data/derived/kraftlinje_aoi_clean.shp, kraftlinje_aoi_removed_fragments.shp
#         tables/fragments_*.csv

source(here::here("_common.R"))
library(igraph)

## ---- fragment-settings ----
snap_tol      <- 1    # m: segments closer than this are treated as connected
min_group_len <- 50   # m: isolated groups shorter than this are removed

## ---- find-fragments ----
lines_aoi <- readRDS(file.path(dir_derived, "lines_aoi.rds"))

# neighbour graph: an edge between every pair of segments within snap_tol.
# Candidate pairs come from the spatial index (bounding boxes grown by snap_tol),
# then the exact distance is checked for each pair.
geom  <- st_geometry(lines_aoi)
boxes <- st_as_sfc(lapply(geom, \(g) st_as_sfc(st_bbox(g))[[1]]), crs = st_crs(geom)) |>
  st_buffer(snap_tol, endCapStyle = "SQUARE", joinStyle = "MITRE")
cand  <- st_intersects(boxes, geom)
pairs <- cbind(rep(seq_along(cand), lengths(cand)), unlist(cand))
pairs <- pairs[pairs[, 1] < pairs[, 2], , drop = FALSE]
d     <- st_distance(geom[pairs[, 1]], geom[pairs[, 2]], by_element = TRUE)
edges <- rbind(pairs[as.numeric(d) <= snap_tol, , drop = FALSE],
               cbind(seq_along(geom), seq_along(geom)))     # every segment is its own node
graph <- graph_from_edgelist(edges, directed = FALSE)
lines_aoi$grp_id <- components(graph)$membership

lines_aoi <- lines_aoi |>
  group_by(grp_id) |>
  mutate(grp_len_m = sum(len_m), grp_nseg = n()) |>
  ungroup()

is_fragment   <- lines_aoi$grp_len_m < min_group_len
lines_clean   <- lines_aoi[!is_fragment, ]
lines_removed <- lines_aoi[is_fragment, ]

## ---- fragment-sensitivity ----
groups <- st_drop_geometry(lines_aoi) |>
  distinct(grp_id, grp_len_m, grp_nseg)
sensitivity <- map_dfr(c(25, 50, 100, 250), \(th) {
  g <- filter(groups, grp_len_m < th)
  tibble(cutoff_m = th, groups_removed = nrow(g),
         segments_removed = sum(g$grp_nseg), km_removed = round(sum(g$grp_len_m) / 1000, 2))
})

## ---- save-fragments ----
saveRDS(lines_clean, file.path(dir_derived, "lines_clean.rds"))

# shapefiles for checking in QGIS (field names <= 10 characters)
write_shp <- function(x, name) {
  path <- file.path(dir_derived, name)
  x |>
    select(objType:ekspType, kV, len_m, grp_id, grp_len_m, grp_nseg) |>
    mutate(across(where(is.factor), as.character)) |>
    st_write(path, delete_dsn = file.exists(path), quiet = TRUE,
             layer_options = "ENCODING=UTF-8")
}
write_shp(lines_clean, "kraftlinje_aoi_clean.shp")
write_shp(lines_removed, "kraftlinje_aoi_removed_fragments.shp")

tibble(
  snap_tol_m = snap_tol, min_group_len_m = min_group_len,
  n_groups = nrow(groups), n_segments_in = nrow(lines_aoi),
  removed_groups = n_distinct(lines_removed$grp_id), removed_segments = nrow(lines_removed),
  removed_m = round(sum(lines_removed$len_m), 1),
  kept_segments = nrow(lines_clean), kept_km = round(sum(lines_clean$len_m) / 1000, 1)
) |> write_csv(file.path(dir_tables, "fragments_summary.csv"))
write_csv(sensitivity, file.path(dir_tables, "fragments_sensitivity.csv"))

message(sprintf("Removed %d segments in %d groups (%.0f m); kept %s segments",
                nrow(lines_removed), n_distinct(lines_removed$grp_id),
                sum(lines_removed$len_m), format(nrow(lines_clean), big.mark = ",")))
