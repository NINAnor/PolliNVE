# 8. Data delivery for Dataleveranser (Miljoedirektoratet's "Leveranseinstruks geografiske
#    data", v2.0.1, 2025, plus NINA's recommendations)
#
#   - two datasets, each in its own folder, ETRS89 / UTM 33N (EPSG:25833):
#       pollinator_skjoetselsenheter: management units, GeoPackage
#       bieprediksjoner: the predicted management effects clipped to SR16 forest,
#                        Cloud Optimized GeoTIFF (made by code/9_raster_forest.R)
#   - Norwegian letters replaced in all text values: æ = ae, ø = oe, å = aa
#   - valid geometries (no self-crossing lines or polygon boundaries)
#   - style rules: QGIS style stored in the GeoPackage (layer_styles) and as .sld, with the
#     same priority colours as the web map (docs/index.html)
#   - names: folder <ressurstittel>_<romligutstrekning>_<filformat>,
#            files  <ressurstittel>_<romligutstrekning>_<ressursdato>_<referansesystem>
# Only the management_units layer is delivered (span_footprints is left out).
# Scripts: the GitHub repository. Map project: the web map. Report: PDF, delivered separately.
#
# Input : data/derived/management/delivery/PolliNVE_management_units.gpkg (from code/5_raster_summary.R)
#         data/derived/management/predicted_management_effects_sr16_forest_25833.tif (code/9_raster_forest.R)
# Output: data/derived/management/delivery/dataleveranse/<folder>/

source(here::here("_common.R"))
ressurstittel <- "pollinator_skjoetselsenheter"   # temporary title, until one is given
romlig        <- "soeroestlandet"
ressursdato   <- "20261210"                       # date of the delivered dataset
base_name <- paste(ressurstittel, romlig, ressursdato, "25833", sep = "_")
dir_out <- file.path(dir_mgmt, "delivery", "dataleveranse",
                     paste(ressurstittel, romlig, "gpkg", sep = "_"))
dir.create(dir_out, recursive = TRUE, showWarnings = FALSE)
gpkg_in  <- file.path(dir_mgmt, "delivery", "PolliNVE_management_units.gpkg")
gpkg_out <- file.path(dir_out, paste0(base_name, ".gpkg"))
layer    <- "management_units"

## ---- ascii-values ----
no_letters <- c("æ" = "ae", "ø" = "oe", "å" = "aa", "Æ" = "AE", "Ø" = "OE", "Å" = "AA",
                "–" = "-", "—" = "-")
units <- st_read(gpkg_in, layer, quiet = TRUE) |>
  mutate(across(where(is.character), \(x) str_replace_all(x, no_letters)))

non_ascii <- st_drop_geometry(units) |>
  select(where(is.character)) |>
  map_int(\(x) sum(grepl("[^ -~]", x), na.rm = TRUE))
stopifnot(all(non_ascii == 0), !any(grepl("[^ -~]", names(units))),
          st_crs(units)$epsg == 25833, all(st_is_valid(units)))

## ---- layer-style ----
# Same colours as the web map: C = { low, med, high, none } in docs/index.html
prio_cols <- c(High = "#a84cb5", Medium = "#ec7c3a", Low = "#fbe38a", "No raster value" = "#b9b5ab")
prio_lab  <- c(High = "High priority", Medium = "Medium priority", Low = "Low priority",
               "No raster value" = "No prediction")
rgba <- \(hex, a = 255) paste(c(col2rgb(hex), a), collapse = ",")

qml_symbol <- function(i, hex) sprintf('
      <symbol name="%d" type="fill" alpha="1" clip_to_extent="1" force_rhr="0">
        <layer class="SimpleFill" enabled="1" locked="0" pass="0">
          <Option type="Map">
            <Option name="color" type="QString" value="%s"/>
            <Option name="outline_style" type="QString" value="no"/>
            <Option name="style" type="QString" value="solid"/>
          </Option>
        </layer>
        <layer class="SimpleLine" enabled="1" locked="0" pass="0">
          <Option type="Map">
            <Option name="line_color" type="QString" value="40,36,30,115"/>
            <Option name="line_width" type="QString" value="1.1"/>
            <Option name="line_width_unit" type="QString" value="MM"/>
            <Option name="joinstyle" type="QString" value="round"/>
          </Option>
        </layer>
        <layer class="SimpleLine" enabled="1" locked="0" pass="0">
          <Option type="Map">
            <Option name="line_color" type="QString" value="%s"/>
            <Option name="line_width" type="QString" value="0.6"/>
            <Option name="line_width_unit" type="QString" value="MM"/>
            <Option name="joinstyle" type="QString" value="round"/>
          </Option>
        </layer>
      </symbol>', i, rgba(hex, 90), rgba(hex))

qml <- paste0(
  '<!DOCTYPE qgis PUBLIC \'http://mrcc.com/qgis.dtd\' \'SYSTEM\'>\n<qgis version="3.34" styleCategories="Symbology">\n',
  '  <renderer-v2 type="categorizedSymbol" attr="priority" symbollevels="0" enableorderby="0" forceraster="0">\n',
  '    <categories>\n',
  paste(sprintf('      <category value="%s" label="%s" symbol="%d" render="true"/>',
                names(prio_cols), prio_lab, seq_along(prio_cols) - 1), collapse = "\n"),
  '\n    </categories>\n    <symbols>',
  paste(map2_chr(seq_along(prio_cols) - 1, prio_cols, qml_symbol), collapse = ""),
  '\n    </symbols>\n  </renderer-v2>\n</qgis>\n')

sld_rule <- \(val, lab, hex) sprintf('
        <se:Rule>
          <se:Name>%s</se:Name>
          <ogc:Filter><ogc:PropertyIsEqualTo><ogc:PropertyName>priority</ogc:PropertyName><ogc:Literal>%s</ogc:Literal></ogc:PropertyIsEqualTo></ogc:Filter>
          <se:PolygonSymbolizer>
            <se:Stroke><se:SvgParameter name="stroke">#28241e</se:SvgParameter><se:SvgParameter name="stroke-opacity">0.45</se:SvgParameter><se:SvgParameter name="stroke-width">4</se:SvgParameter><se:SvgParameter name="stroke-linejoin">round</se:SvgParameter></se:Stroke>
          </se:PolygonSymbolizer>
          <se:PolygonSymbolizer>
            <se:Fill><se:SvgParameter name="fill">%s</se:SvgParameter><se:SvgParameter name="fill-opacity">0.35</se:SvgParameter></se:Fill>
            <se:Stroke><se:SvgParameter name="stroke">%s</se:SvgParameter><se:SvgParameter name="stroke-width">2</se:SvgParameter></se:Stroke>
          </se:PolygonSymbolizer>
        </se:Rule>', lab, val, hex, hex)
sld <- paste0(
  '<?xml version="1.0" encoding="UTF-8"?>\n<StyledLayerDescriptor version="1.1.0" xmlns="http://www.opengis.net/sld" ',
  'xmlns:se="http://www.opengis.net/se" xmlns:ogc="http://www.opengis.net/ogc">\n',
  '  <NamedLayer><se:Name>', layer, '</se:Name>\n    <UserStyle><se:Name>priority</se:Name>\n      <se:FeatureTypeStyle>',
  paste(pmap_chr(list(names(prio_cols), prio_lab, prio_cols), sld_rule), collapse = ""),
  '\n      </se:FeatureTypeStyle>\n    </UserStyle>\n  </NamedLayer>\n</StyledLayerDescriptor>\n')

layer_styles <- data.frame(
  f_table_catalog = "", f_table_schema = "", f_table_name = layer, f_geometry_column = "geom",
  styleName = "priority", styleQML = qml, styleSLD = sld, useAsDefault = TRUE,
  description = "Priority for removing logging residue (same colours as the PolliNVE web map)",
  owner = "", ui = NA_character_, update_time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S")
)

## ---- write-delivery ----
# built in a local temp file (SQLite cannot lock files on the network drive), then copied
tmp <- file.path(tempdir(), basename(gpkg_out))
if (file.exists(tmp)) unlink(tmp)
st_write(units, tmp, layer = layer, quiet = TRUE)
st_write(layer_styles, tmp, layer = "layer_styles", append = TRUE, quiet = TRUE)
file.copy(tmp, gpkg_out, overwrite = TRUE)
writeLines(sld, file.path(dir_out, paste0(base_name, ".sld")))   # style also as a file, for other tools

stopifnot(all(!grepl("[A-Z]", basename(list.files(dir_out)))))   # lowercase file names
message(sprintf("%s units written to %s:\n  %s", format(nrow(units), big.mark = ","), dir_out,
                paste(list.files(dir_out), collapse = "\n  ")))

## ---- bee-predictions ----
# second dataset: the five raster bands for all SR16 forest, copied unchanged
tif_in  <- file.path(dir_mgmt, "predicted_management_effects_sr16_forest_25833.tif")
dir_tif <- file.path(dir_mgmt, "delivery", "dataleveranse",
                     paste("bieprediksjoner", romlig, "geotiff", sep = "_"))
tif_out <- file.path(dir_tif, paste("bieprediksjoner", romlig, ressursdato, "25833.tif", sep = "_"))
if (file.exists(tif_in)) {
  dir.create(dir_tif, recursive = TRUE, showWarnings = FALSE)
  if (!file.exists(tif_out) || file.mtime(tif_in) > file.mtime(tif_out))
    file.copy(tif_in, tif_out, overwrite = TRUE)
  stopifnot(file.size(tif_out) == file.size(tif_in))
  message("Bee predictions copied to ", tif_out)
} else {
  warning("No bee-prediction raster: run `pixi run raster-forest` first")
}

## ---- bee-prediction-styles ----
# One style per band (QGIS .qml and .sld): viridis, dark purple = lowest, yellow = highest.
# The values have long tails (a few cells reach 34-53), so the ramp runs between rounded
# 2nd and 98th percentiles of the forest cells; values outside get the end colours.
# The three species-richness bands share one scale so they can be compared.
band_style <- tribble(
  ~band, ~name, ~label, ~lo, ~hi,
  1, "control", "Bee species, uncut forest", 0, 10,
  2, "cut", "Bee species, cut (wood left)", 0, 10,
  3, "cut_remove", "Bee species, cut and wood removed", 0, 10,
  4, "d_cutremove_vs_cut", "Gain from removing the wood, vs cut", -2, 1.5,
  5, "d_cutremove_vs_control", "Gain from cut and remove, vs uncut", -1, 5
)
ramp <- substr(viridisLite::viridis(9), 1, 7)
rgb_q <- \(h) paste(col2rgb(h), collapse = ",")
for (i in seq_len(nrow(band_style))) {
  b <- band_style[i, ]
  q <- seq(b$lo, b$hi, length.out = length(ramp))
  qml_items <- paste(sprintf('          <item alpha="255" value="%s" color="%s" label="%s"/>',
                             signif(q, 3), ramp, signif(q, 3)), collapse = "\n")
  qml_r <- paste0(
    '<!DOCTYPE qgis PUBLIC \'http://mrcc.com/qgis.dtd\' \'SYSTEM\'>\n<qgis version="3.34" styleCategories="Symbology">\n',
    '  <pipe>\n    <rasterrenderer type="singlebandpseudocolor" band="', b$band, '" opacity="1" alphaBand="-1"',
    ' classificationMin="', b$lo, '" classificationMax="', b$hi, '">\n',
    '      <rastershader>\n        <colorrampshader colorRampType="INTERPOLATED" classificationMode="2" clip="0"',
    ' minimumValue="', b$lo, '" maximumValue="', b$hi, '">\n', qml_items,
    '\n        </colorrampshader>\n      </rastershader>\n    </rasterrenderer>\n  </pipe>\n</qgis>\n')
  sld_r <- paste0(
    '<?xml version="1.0" encoding="UTF-8"?>\n<StyledLayerDescriptor version="1.0.0" xmlns="http://www.opengis.net/sld" ',
    'xmlns:ogc="http://www.opengis.net/ogc">\n  <NamedLayer><Name>', b$name, '</Name>\n    <UserStyle>\n',
    '      <Title>', b$label, '</Title>\n      <FeatureTypeStyle><Rule><RasterSymbolizer>\n',
    '        <ChannelSelection><GrayChannel><SourceChannelName>', b$band, '</SourceChannelName></GrayChannel></ChannelSelection>\n',
    '        <ColorMap type="ramp">\n',
    paste(sprintf('          <ColorMapEntry color="%s" quantity="%s" label="%s"/>', ramp, signif(q, 3), signif(q, 3)), collapse = "\n"),
    '\n        </ColorMap>\n      </RasterSymbolizer></Rule></FeatureTypeStyle>\n    </UserStyle>\n  </NamedLayer>\n</StyledLayerDescriptor>\n')
  stem <- file.path(dir_tif, paste("bieprediksjoner", romlig, ressursdato, "25833", b$name, sep = "_"))
  writeLines(qml_r, paste0(stem, ".qml"))
  writeLines(sld_r, paste0(stem, ".sld"))
}
message("Raster styles written: ", nrow(band_style), " bands x (.qml, .sld)")
