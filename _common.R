# Shared settings for the PolliNVE scripts (code/) and the report (PolliNVE.qmd)

suppressPackageStartupMessages({
  library(here)
  library(sf)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(purrr)
  library(stringr)
  library(forcats)
  library(ggplot2)
  library(scales)
})

# ---- paths --------------------------------------------------------------------
# data/ is on the NINA project drive and is not tracked in git
path_nve_lines <- here("data", "NVE_20oct2026", "NVEKartdata", "NVEData", "Kraftnett",
                       "Kraftnett_Kraftlinje.shp")
path_aoi       <- here("data", "aoi.shp")
path_mgmt_tif  <- here("data", "Predicted management effects.tif")
dir_derived    <- here("data", "derived")     # intermediate and output layers
dir_tables     <- here("tables")              # small summary tables (tracked)
dir.create(dir_derived, showWarnings = FALSE, recursive = TRUE)
dir.create(dir_tables, showWarnings = FALSE, recursive = TRUE)

nve_download_date <- as.Date("2026-10-20")

# ---- voltage classes and clearing widths --------------------------------------
# Widths were measured on Google satellite imagery in QGIS (edge to edge,
# perpendicular to the line) and halved to give the buffer on each side.
# Where the measurements gave a range, the upper value is used.
# 45–66 kV lines often run in parallel (combined clearings 20–30 m); a single line
# has a 15–20 m clearing, the same as 24 and 73 kV, so 24–73 kV is one class (10 m per side).
corridor_classes <- tribble(
  ~kv_class,    ~half_width_m, ~kv_values,                                  ~priority,
  "< 10 kV",     2.5,          "5, 6, 6.6, 8.7, 9.5",                       5,
  "10–22 kV",    7.5,          "10, 11, 12, 17, 18, 20, 21, 22, 22.798",    4,
  "24–73 kV",   10,            "24, 45, 47, 50, 55, 60, 66, 73",            3,
  "132–300 kV", 15,            "132, 145, 300",                             2,
  "420 kV",     20,            "420",                                       1
) |>
  mutate(kv_class = factor(kv_class, levels = kv_class))
# priority: where corridors overlap, the class with the lowest number (highest kV) keeps the area

kv_to_class <- function(kv) {
  cls <- case_when(
    is.na(kv)               ~ NA_character_,
    kv < 10                 ~ "< 10 kV",
    kv < 23                 ~ "10–22 kV",
    kv == 24 | kv == 73 |
      (kv >= 45 & kv <= 66) ~ "24–73 kV",
    kv >= 132 & kv <= 300   ~ "132–300 kV",
    kv == 420               ~ "420 kV",
    TRUE                    ~ "unassigned"
  )
  if (any(cls == "unassigned", na.rm = TRUE)) {
    stop("Voltage(s) without a corridor class: ",
         paste(unique(kv[cls == "unassigned"]), collapse = ", "))
  }
  factor(cls, levels = levels(corridor_classes$kv_class))
}

grid_levels <- c(`1` = "Transmission (Sentralnett)", `2` = "Regional (Regionalnett)",
                 `3` = "Distribution (Distribusjonsnett)", `5` = "Production (Produksjonsnett)",
                 `7` = "Railway (Jernbanenett)", `0` = "Unspecified")

# ---- figure style -------------------------------------------------------------
col_ink    <- "#0b0b0b"
col_ink2   <- "#52514e"
col_grid   <- "#e4e3df"
col_blue   <- "#2a78d6"
col_accent <- "#e34948"
# ordinal blue ramp, low -> high voltage
class_cols <- setNames(c("#86b6ef", "#3987e5", "#1c5cab", "#104281", "#0d366b"),
                       levels(corridor_classes$kv_class))

theme_report <- function(base_size = 11) {
  theme_minimal(base_size = base_size) +
    theme(
      panel.grid.minor   = element_blank(),
      panel.grid.major   = element_line(colour = col_grid, linewidth = 0.4),
      axis.text          = element_text(colour = col_ink2),
      axis.title         = element_text(colour = col_ink2),
      plot.title         = element_text(face = "bold", colour = col_ink),
      plot.title.position = "plot",
      strip.text         = element_text(face = "bold", hjust = 0),
      legend.position    = "bottom"
    )
}
theme_set(theme_report())

lab_num <- label_number(big.mark = ",")

# ---- helpers ------------------------------------------------------------------
# GeoPackage (SQLite) cannot lock files on the network drive:
# write to a local temp file, then copy into place.
write_gpkg <- function(x, path, layer, append = FALSE) {
  tmp <- file.path(tempdir(), basename(path))
  if (append && file.exists(path)) file.copy(path, tmp, overwrite = TRUE)
  if (!append && file.exists(tmp)) unlink(tmp)
  st_write(x, tmp, layer = layer, append = append, quiet = TRUE,
           delete_layer = !append)
  file.copy(tmp, path, overwrite = TRUE)
  invisible(path)
}

# Summary statistics of segment lengths
length_summary <- function(df, ...) {
  df |>
    group_by(...) |>
    summarise(
      n_segments = n(),
      total_km   = sum(len_m) / 1000,
      mean_m     = mean(len_m),
      median_m   = median(len_m),
      p10_m      = quantile(len_m, 0.1),
      p90_m      = quantile(len_m, 0.9),
      max_m      = max(len_m),
      .groups = "drop"
    ) |>
    mutate(share_of_length_pct = 100 * total_km / sum(total_km))
}

# ---- management-unit workflow (code/3_* to 5_*) ---------------------------------
crs_mgmt        <- 25833                                     # ETRS89 / UTM 33N, geometry and delivery
dir_nve_2711    <- here("data", "NVE_27nov2026", "NVEKartdata", "NVEData", "Kraftnett")
path_lines_2711 <- file.path(dir_nve_2711, "Kraftnett_Kraftlinje.shp")
path_masts_2711 <- file.path(dir_nve_2711, "Kraftnett_Mast.shp")
path_width_lookup <- here("data", "clearing_width_lookup.csv")
# Forest: Skogressurskart SR16 (NIBIO), vector version, ETRS89 / UTM 33N
# the location is machine-specific: set SR16_GDB in .Renviron (git-ignored), otherwise data/sr16.gdb
path_sr16  <- Sys.getenv("SR16_GDB", unset = here("data", "sr16.gdb"))
sr16_layer <- "sr16"
# only the SR16 geometry is used: all polygons are dissolved into one forest mask
# a pilot run (PILOT set, see pilot_box) writes to its own folder so it never overwrites the full run
dir_mgmt        <- here("data", "derived", if (Sys.getenv("PILOT") == "") "management" else "management_pilot")
dir.create(dir_mgmt, showWarnings = FALSE, recursive = TRUE)

# Optional pilot run on a small box: Sys.setenv(PILOT = "xmin,ymin,xmax,ymax") in EPSG:25833
pilot_box <- function() {
  b <- Sys.getenv("PILOT")
  if (b == "") return(NULL)
  b <- as.numeric(strsplit(b, ",")[[1]])
  st_as_sfc(st_bbox(c(xmin = b[1], ymin = b[2], xmax = b[3], ymax = b[4]), crs = st_crs(crs_mgmt)))
}

# Distance from points (px, py) to segments (a -> b), and the nearest point on the segment
pt_seg <- function(px, py, ax, ay, bx, by) {
  dx <- bx - ax; dy <- by - ay
  l2 <- dx^2 + dy^2
  t  <- ifelse(l2 > 0, pmax(0, pmin(1, ((px - ax) * dx + (py - ay) * dy) / l2)), 0)
  qx <- ax + t * dx; qy <- ay + t * dy
  list(d = sqrt((px - qx)^2 + (py - qy)^2), qx = qx, qy = qy)
}
vkey <- function(x, y) paste(round(x, 1), round(y, 1))   # vertex key (0.1 m)

# ---- management priority ---------------------------------------------------------
# Priority from d_cutremove_vs_cut_median: the predicted gain in bee species richness
# of cutting AND removing the cut material, compared with cutting only.
priority_breaks <- c(0, 1)                    # < 0 low, 0 to < 1 medium, >= 1 high
priority_levels <- c("Low", "Medium", "High", "No raster value")
priority_class <- function(x, breaks = priority_breaks) {
  p <- cut(x, c(-Inf, breaks, Inf), right = FALSE, labels = priority_levels[1:3])
  factor(ifelse(is.na(x), priority_levels[4], as.character(p)), levels = priority_levels)
}
# ordinal blue ramp (light = low priority), grey = no value
priority_cols <- setNames(c("#84b9f3", "#257de0", "#0f4a96", "#bdbcb8"), priority_levels)
# small fragments (code/5_raster_summary.R): units under frag_min_m2 are dropped if the
# priority value is below frag_merge_value or missing, otherwise merged into the span's nearest unit
frag_min_m2      <- 100
frag_merge_value <- 1
