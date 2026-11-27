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
corridor_classes <- tribble(
  ~kv_class,    ~half_width_m, ~kv_values,                                  ~priority,
  "< 10 kV",     2.5,          "5, 6, 6.6, 8.7, 9.5",                       7,
  "10–22 kV",    7.5,          "10, 11, 12, 17, 18, 20, 21, 22, 22.798",    6,
  "24 kV",      10,            "24",                                        5,
  "73 kV",      10,            "73",                                        3,
  "45–60 kV",   15,            "45, 47, 50, 55, 60",                        4,
  "66–300 kV",  15,            "66, 132, 145, 300",                         2,
  "420 kV",     20,            "420",                                       1
) |>
  mutate(kv_class = factor(kv_class, levels = kv_class))
# priority: where corridors overlap, the class with the lowest number (highest kV) keeps the area

kv_to_class <- function(kv) {
  cls <- case_when(
    is.na(kv)               ~ NA_character_,
    kv < 10                 ~ "< 10 kV",
    kv < 23                 ~ "10–22 kV",
    kv == 24                ~ "24 kV",
    kv == 73                ~ "73 kV",
    kv >= 45 & kv <= 60     ~ "45–60 kV",
    kv >= 66 & kv <= 300    ~ "66–300 kV",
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
class_cols <- setNames(c("#86b6ef", "#6da7ec", "#3987e5", "#2a78d6", "#1c5cab", "#104281", "#0d366b"),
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
