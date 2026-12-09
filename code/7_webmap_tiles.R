# 7. Vector tiles for the web map viewer (docs/, served with GitHub Pages)
#
# Writes one PMTiles file per layer to docs/tiles/. The viewer (docs/index.html) reads them
# straight from GitHub Pages with HTTP range requests, so no tile server is needed.
#
#   units.pmtiles  management units with priority and the values shown on click
#   lines.pmtiles  NVE Kraftlinje centrelines in the study area (spenningkV, owner)
#   masts.pmtiles  NVE masts in the study area
#   sr16.pmtiles   SR16 forest polygons, clipped to the corridor footprint + 30 m
#
# Input : data/derived/management/delivery/PolliNVE_management_units.gpkg,
#         span_polygons.rds, NVE Kraftlinje and Mast (27 Nov 2026), SR16 FGDB, data/aoi.shp
# Output: docs/tiles/*.pmtiles

source(here::here("_common.R"))
t_start <- Sys.time()
dir_web <- here("docs", "tiles")
dir.create(dir_web, showWarnings = FALSE, recursive = TRUE)
tmp <- file.path(tempdir(), "webmap"); dir.create(tmp, showWarnings = FALSE)
# build only some layers with e.g. WEB_LAYERS=units,sr16 (default: all)
layers <- strsplit(Sys.getenv("WEB_LAYERS", "units,lines,masts,sr16"), ",")[[1]]
# GitHub refuses files over 100 MB, so the tiles stop at zoom 14 (the viewer overzooms them)

# write a layer to PMTiles (GDAL reprojects to Web Mercator)
to_pmtiles <- function(x, name, minzoom, maxzoom, simplify = NULL) {
  src <- file.path(tmp, paste0(name, ".fgb"))
  if (file.exists(src)) unlink(src)
  st_write(st_transform(x, 4326), src, quiet = TRUE)
  out <- file.path(dir_web, paste0(name, ".pmtiles"))
  if (file.exists(out)) unlink(out)
  opts <- c("-f", "PMTiles", "-nln", name,
            "-dsco", paste0("MINZOOM=", minzoom), "-dsco", paste0("MAXZOOM=", maxzoom),
            "-dsco", "MAX_SIZE=1000000", "-dsco", "MAX_FEATURES=300000",
            if (!is.null(simplify)) c("-dsco", paste0("SIMPLIFICATION=", simplify)))
  sf::gdal_utils("vectortranslate", src, out, options = opts, quiet = TRUE)
  message(sprintf("%-6s %8s features  %6.1f MB", name, format(nrow(x), big.mark = ","), file.size(out) / 1e6))
}
r1 <- \(x, d = 1) round(x, d)
tidy_owner <- function(x) str_to_title(x) |> str_replace_all("\\b(As|Asa|Sf|Da|Ba|Ks|Ans)\\b", \(m) toupper(m))

## ---- web-units ----
if ("units" %in% layers) {
units <- st_read(file.path(dir_mgmt, "delivery", "PolliNVE_management_units.gpkg"), "management_units", quiet = TRUE)
units_web <- units |>
  transmute(id = polygon_id, priority, gain = r1(d_cutremove_vs_cut_median, 2), gain_p75 = r1(d_cutremove_vs_cut_p75, 2),
            sr_uncut = r1(control_median), sr_cut = r1(cut_median), sr_cutremove = r1(cut_remove_median),
            area_m2 = round(area_m2), kv = kV, kv_class, owner = tidy_owner(eier), grid_level, line_name,
            n_lines, owners_all = tidy_owner(eier_all), width_m = applied_width_m,
            mast_both = span_resolved,
            raster_cover = r1(raster_coverage, 2))
to_pmtiles(units_web, "units", 8, 14, simplify = 0.5)
}

## ---- web-lines-masts ----
aoi <- st_read(path_aoi, quiet = TRUE) |> st_transform(crs_mgmt) |> st_union()
if ("lines" %in% layers) {
lines <- st_read(path_lines_2711, quiet = TRUE) |> st_zm() |> st_transform(crs_mgmt)
lines <- lines[lengths(st_intersects(lines, aoi)) > 0, ] |>
  transmute(kv = spenningkV, label = paste(format(spenningkV, drop0trailing = TRUE), "kV"),
            owner = tidy_owner(eier), name = navn, grid_level = unname(grid_levels[as.character(nveNettniv)]),
            year = driftsatt, nve_id = lokalID)
to_pmtiles(lines, "lines", 9, 14)
}
if ("masts" %in% layers) {
masts <- st_read(path_masts_2711, quiet = TRUE) |> st_zm() |> st_transform(crs_mgmt)
masts <- masts[lengths(st_intersects(masts, aoi)) > 0, ] |>
  transmute(nve_id = lokalID, owner = tidy_owner(eier), name = navn)
to_pmtiles(masts, "masts", 13, 14)
}

## ---- web-sr16 ----
# SR16 polygons near the clearings: clipped to the corridor footprint plus 30 m, tile by tile
if ("sr16" %in% layers) {
span_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
cent <- st_coordinates(st_point_on_surface(st_geometry(span_poly)))
tiles <- split(seq_len(nrow(span_poly)), paste(floor(cent[, 1] / 10000), floor(cent[, 2] / 10000)))
# Norwegian labels: the viewer is in Norwegian
treslag <- c(`1` = "Gran", `2` = "Furu", `3` = "Blandet bartre", `4` = "Blandingsskog", `5` = "Lauv",
             `6` = "Ikke tresatt", `7` = "Ikke beregnet")
sr16 <- vector("list", length(tiles))
for (k in seq_along(tiles)) {
  zone <- st_buffer(st_union(st_geometry(span_poly)[tiles[[k]]]), 30)
  f <- st_read(path_sr16, sr16_layer, wkt_filter = st_as_text(st_as_sfc(st_bbox(zone))), quiet = TRUE)
  if (nrow(f) == 0) next
  f <- f |> distinct(gid, .keep_all = TRUE) |> st_set_geometry("geometry")
  f <- f[lengths(st_intersects(f, zone)) > 0, ]
  if (nrow(f) == 0) next
  # clip to the zone; if GEOS fails on an invalid polygon, keep the whole polygons of this tile
  f <- st_make_valid(f) |> st_collection_extract("POLYGON", warn = FALSE)
  f <- tryCatch(suppressWarnings(st_intersection(f, zone)) |> st_collection_extract("POLYGON", warn = FALSE),
                error = \(e) { message("tile ", k, ": clipping failed, polygons kept whole"); f })
  sr16[[k]] <- f |> transmute(gid, species = unname(treslag[as.character(srtreslagsam)]),
                              site_index = srbonitet, volume = srvolmb, height_m = r1(srhoydeo / 10),
                              age = srtrealder, crown_cover = srkronedek, harvest_year = hogst)
  if (k %% 100 == 0) message(sprintf("SR16 tile %d / %d", k, length(tiles)))
}
sr16 <- bind_rows(sr16)
saveRDS(sr16, file.path(dir_mgmt, "web_sr16_pieces.rds"))   # kept so a later failure does not cost the clipping
# a polygon can be read for two neighbouring tiles: merge its pieces
dup <- sr16$gid %in% sr16$gid[duplicated(sr16$gid)]
sr16 <- tryCatch(
  bind_rows(sr16[!dup, ],
            sr16[dup, ] |> group_by(gid, species, site_index, volume, height_m, age, crown_cover, harvest_year) |>
              summarise(.groups = "drop")),
  error = \(e) { message("merging pieces failed, they are kept separate"); sr16 })
to_pmtiles(sr16, "sr16", 12, 14, simplify = 0.5)
}

message(sprintf("Web map tiles written to docs/tiles in %.1f min", as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
