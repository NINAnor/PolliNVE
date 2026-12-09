# Management units: one entry point for steps 3-6
#
#   pixi run management                                  # whole study area (about 2 h)
#   PILOT=255000,6640000,275000,6660000 pixi run management   # test box (EPSG:25833)
#
# 3_spans.R            corridors, shared centrelines, mast-to-mast span polygons
# 4_forest_units.R     spans x SR16 forest polygons -> management units
# 5_raster_summary.R   raster median / p75 per unit, GeoPackage, masked GeoTIFF, review table
# 6_management_summary.R  key figures for the report and the delivery methods note

steps <- c("3_spans.R", "4_forest_units.R", "5_raster_summary.R", "6_management_summary.R")
for (step in steps) {
  message("== ", step)
  source(here::here("code", step), local = new.env())
}
