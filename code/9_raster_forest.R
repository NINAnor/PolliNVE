# 9. Predicted management effects, full extent, clipped to SR16 forest, as a Cloud Optimized GeoTIFF
#
# The SR16 forest polygons (NIBIO, vector version) are burnt onto the 50 m grid of the
# raster: a cell is forest if its centre lies inside an SR16 polygon. All other cells are
# set to NA. The raster is in WGS 84 / UTM 33N (EPSG:32633); ETRS89 and WGS 84 differ by
# < 1 m here, so it is relabelled to EPSG:25833 without resampling (as in code/5_raster_summary.R).
#
# Input : data/Predicted management effects.tif, the SR16 FGDB
# Output: data/derived/management/predicted_management_effects_sr16_forest_25833.tif

source(here::here("_common.R"))
library(terra)
t_start <- Sys.time()
tif_out <- file.path(dir_mgmt, "predicted_management_effects_sr16_forest_25833.tif")

## ---- forest-grid ----
r <- rast(path_mgmt_tif)
stopifnot(crs(r, describe = TRUE)$code == "32633", all(res(r) == 50))
band_names <- c(control = "BeeSRcontrol", cut = "BeeSRcut", cut_remove = "BeeSRcutANDremove",
                d_cutremove_vs_cut = "CutRemoveVsCut", d_cutremove_vs_control = "CutRemoveVsUnCut")
stopifnot(identical(unname(names(r)), unname(band_names)))

# SR16 (17 million polygons nationally) is read in 20 km tiles with a spatial filter and
# burnt onto the raster's own grid (cell centre inside a polygon = forest). Reading it all
# at once runs out of memory.
template <- rast(r[[1]])
crs(template) <- "EPSG:25833"             # same grid; SR16 is ETRS89, the raster WGS 84 (null shift)
tile_m <- 20000
e <- as.vector(ext(template))
xs <- seq(e[["xmin"]], e[["xmax"]] - 1, by = tile_m)
ys <- seq(e[["ymin"]], e[["ymax"]] - 1, by = tile_m)
tiles <- expand.grid(x = xs, y = ys)
sql <- paste("SELECT gid FROM", sr16_layer)
parts <- list()
for (k in seq_len(nrow(tiles))) {
  te <- ext(tiles$x[k], min(tiles$x[k] + tile_m, e[["xmax"]]),
            tiles$y[k], min(tiles$y[k] + tile_m, e[["ymax"]]))
  b <- as.vector(te)
  wkt <- st_as_text(st_as_sfc(st_bbox(b[c("xmin", "ymin", "xmax", "ymax")], crs = st_crs(crs_mgmt))))
  sr16 <- st_read(path_sr16, query = sql, wkt_filter = wkt, quiet = TRUE)
  if (nrow(sr16) == 0) next
  parts[[length(parts) + 1]] <- rasterize(vect(st_geometry(sr16)), crop(template, te), background = NA)
  if (k %% 25 == 0) message(sprintf("tile %d / %d (%.1f min)", k, nrow(tiles),
                                    as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}
forest <- merge(sprc(parts)) |> extend(template)
crs(forest) <- crs(r)
stopifnot(compareGeom(r, forest))

## ---- clip-to-forest ----
r_forest <- mask(r, forest)               # NA outside SR16 forest
names(r_forest) <- names(band_names)
crs(r_forest) <- "EPSG:25833"             # relabel only; see the note at the top

tmp <- file.path(tempdir(), basename(tif_out))   # write locally, then copy to the network drive
writeRaster(r_forest, tmp, filetype = "COG", overwrite = TRUE,
            gdal = c("COMPRESS=DEFLATE", "PREDICTOR=YES", "BIGTIFF=IF_SAFER"))
file.copy(tmp, tif_out, overwrite = TRUE)

n_in  <- global(r[[1]], "notNA")[[1]]
n_out <- global(r_forest[[1]], "notNA")[[1]]
message(sprintf("%s of %s cells with values are in SR16 forest (%.0f %%); written to %s; %.1f min",
                format(n_out, big.mark = ","), format(n_in, big.mark = ","), 100 * n_out / n_in,
                tif_out, as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
