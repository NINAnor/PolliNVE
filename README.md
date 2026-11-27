# Making map layers available for wild-bee-friendly management of powerline clearings in south-eastern Norway
Megan Nowell
2026-11-27

- [1. Introduction](#1-introduction)
- [2. Data sources](#2-data-sources)
- [3. Method](#3-method)
- [4. Map technical specifications](#4-map-technical-specifications)
- [5. Technical interventions](#5-technical-interventions)
- [6. How to interpret the maps](#6-how-to-interpret-the-maps)
- [7. Examples](#7-examples)
- [8. Map limitations](#8-map-limitations)

> [!NOTE]
>
> This page is generated from [`PolliNVE.qmd`](PolliNVE.qmd). Do not
> edit `README.md` directly. To update it, run `pixi run analysis` (the
> scripts in [`code/`](code/)) and then `pixi run render`.

|  |  |
|:---|:---|
| **Full project name** | Tilgjengeliggjøring og dokumentering av kartlag for villbie-vennlig skjøtsel i kraftgater på Sørøstlandet |
| **Principal investigator (NINA)** | Markus A.K. Sydenham |
| **Contractor** | NVE (Randi Osen) |
| **Analysis by** | Megan Nowell (NINA) |

## 1. Introduction

<!--# Written by Megan Nowell -->

*To be written.*

## 2. Data sources

### 2.1 Powerlines

The powerlines come from NVE’s *Kraftnett* dataset, which contains the
centrelines of overhead powerlines (`EL_Luftlinje`). It was downloaded
on 20 October 2026 from NVE’s download service ([NVE
Nedlastning](https://nedlasting.nve.no/gis/)). We kept every segment
that intersects the study area.

<div id="tbl-sources">

Table 1: Input data.

<div class="cell-output-display">

| Dataset | Source | Details |
|:---|:---|:---|
| Kraftnett, Kraftlinje (overhead powerlines) | NVE, downloaded 2026-10-20 | Line segments, ETRS89 / UTM 32N. 56,584 of 146,053 segments intersect the AOI |
| Study area (AOI) | NINA | 1 polygon, 60,490 km² |
| Predicted management effects | NINA | Raster with 5 bands, 50 m cells, WGS 84 / UTM 33N (see 2.3) |

</div>

</div>

The layer contains 56,584 segments. Together they are 25,093 km long, of
which 24,180 km lie inside the study area. Lines that cross the boundary
are cut at the AOI before any length or area is calculated.
<a href="#fig-map" class="quarto-xref">Figure 1</a> shows the lines by
the voltage classes used for the clearing widths (section 2.4).

<div id="fig-map">

![](img/fig-map-1.png)

Figure 1: Overhead powerlines in the study area, by voltage class. Line
widths are exaggerated for the higher voltages. Data: NVE Kraftnett,
2026-10-20.

</div>

### 2.2 Study area

The study area (AOI) is a 60,490 km² polygon covering south-eastern
Norway (`data/aoi.shp`, ETRS89 / UTM zone 32N).

### 2.3 Predicted management effects

`Predicted management effects.tif` is a raster with 5 bands. The cells
are 50 m and the CRS is WGS 84 / UTM zone 33N (EPSG:32633). That is a
different CRS from the powerline data, so the raster has to be
reprojected before the two are combined.

<div id="tbl-mgmt">

Table 2: Bands in *Predicted management effects.tif*. The descriptions
are to be completed.

<div class="cell-output-display">

| Band | Name              |   Min |   Max | Description |
|-----:|:------------------|------:|------:|:------------|
|    1 | BeeSRcontrol      |  0.00 |  6.51 |             |
|    2 | BeeSRcut          |  0.00 | 19.09 |             |
|    3 | BeeSRcutANDremove |  0.00 | 56.41 |             |
|    4 | CutRemoveVsCut    | -3.20 | 37.32 |             |
|    5 | CutRemoveVsUnCut  | -1.45 | 50.45 |             |

</div>

</div>

### 2.4 Powerline clearing widths

The NVE layer only holds the centreline of each powerline, so the width
of the clearing had to be estimated. We overlaid the Kraftlinje layer on
Google satellite imagery in QGIS
(<a href="#fig-imagery" class="quarto-xref">Figure 2</a>). Each voltage
(`spenningkV`) was assessed separately, at many locations across the
landscape, so that the measurements capture the range of clearing widths
for that voltage. At each location we measured the width of the visible
clearing from edge to edge, perpendicular to the line. Afterwards,
voltages with similar clearing widths were grouped together, and each
width was halved to give the buffer distance on either side of the
centreline. Throughout this report, widths are given both as the total
clearing width and as the buffer on each side of the line
(<a href="#tbl-widths-measured" class="quarto-xref">Table 3</a>).

<div id="fig-imagery">

<div class="cell-output-display">

<div id="fig-imagery-1">

<img src="pictures/data_exploration/22kv.jpeg"
data-ref-parent="fig-imagery" />

(a) 22 kV

</div>

</div>

<div class="cell-output-display">

<div id="fig-imagery-2">

<img src="pictures/data_exploration/66kV.jpeg"
data-ref-parent="fig-imagery" />

(b) 66 kV

</div>

</div>

<div class="cell-output-display">

<div id="fig-imagery-3">

<img src="pictures/data_exploration/132kv.jpeg"
data-ref-parent="fig-imagery" />

(c) 132 kV (two parallel lines)

</div>

</div>

<div class="cell-output-display">

<div id="fig-imagery-4">

<img src="pictures/data_exploration/300kv.jpeg"
data-ref-parent="fig-imagery" />

(d) 300 kV

</div>

</div>

Figure 2: Examples of powerline clearings on satellite imagery, with the
NVE centrelines and their voltage in yellow. Imagery: © Google.

</div>

<div id="fig-intersection">

<img src="pictures/data_exploration/intersection_labelled.jpeg"
style="width:80.0%" />

Figure 3: Where several lines meet (here, near a power station), their
clearings overlap. When the corridors are dissolved, overlapping ground
is only counted once. Imagery: © Google.

</div>

<div id="tbl-widths-measured">

Table 3: Clearing widths measured on satellite imagery.

<div class="cell-output-display">

| Voltage range or class | Total corridor width | QGIS buffer per side |
|:-----------------------|:---------------------|:---------------------|
| Below 10 kV            | 3–5 m                | 1.5–2.5 m            |
| 11–22 kV               | 10–15 m              | 5–7.5 m              |
| 24 or 73 kV            | 15–20 m              | 7.5–10 m             |
| 45–50 kV               | 15–30 m              | 7.5–15 m             |
| 66, 132 or 300 kV      | 30 m                 | 15 m                 |
| 420 kV                 | 40 m                 | 20 m                 |

</div>

</div>

To use the measurements, we made the following decisions on 25 November
2026:

- Where a class has a range of widths, the **upper value** is used.
- 24–73 kV is **one class**, with a **20 m clearing (10 m per side)**.
  It holds 24, 45–66 and 73 kV:
  - 24 and 73 kV lines had 15–20 m clearings on the imagery.
  - Lines of 45–66 kV almost always run as several parallel lines, or
    alongside a higher-voltage line. The 20–30 m clearings measured for
    them therefore hold more than one line, and a single line has a
    clearing of about 15–20 m. This fits the 16 m clearing given for a
    single 47 kV line in Lørenskog (Hafslund Nett). Each line is
    buffered separately and the buffers are dissolved (section 3.2), so
    where lines run in parallel the combined clearing is wider.
- Some voltages had not been measured. They were assigned as follows:
  - 10 kV and 22.798 kV join the 10–22 kV class.
  - 55 and 60 kV join the 24–73 kV class.
- 145 kV lines also have clearings of about 30 m on the imagery and are
  in the 132–300 kV class (30 m clearing, 15 m per side).
- The one segment with no voltage is excluded.
- 9.5 kV is an unusual voltage, but visual inspection of the imagery
  confirmed that the 9.5 kV lines have clearings that fit the \< 10 kV
  class (5 m clearing, 2.5 m per side).
- Some voltages in the NVE data are unusual: 8.7 kV (1 segment, 68 m),
  22.798 kV (1 segment, 25 m). We are not sure whether these are real
  voltages or errors in the data downloaded from NVE. They are kept and
  assigned to the nearest class. The 22.798 kV segment is a short
  section over open land with no visible clearing, so its width could
  not be checked on the imagery.

<a href="#tbl-widths" class="quarto-xref">Table 4</a> shows the
resulting classes. The clearing width for each voltage (`spenningkV`) is
also given as a lookup table in
[`tables/clearing_width_lookup.csv`](tables/clearing_width_lookup.csv),
which can be joined to the Kraftlinje layer.

<div id="tbl-widths">

Table 4: Voltage classes and buffer distances used for the clearings.

<div class="cell-output-display">

| Voltage class | kV values (spenningkV) | Clearing width (m) | Buffer per side (m) |
|:---|:---|---:|---:|
| \< 10 kV | 5, 6, 6.6, 8.7, 9.5 | 5 | 2.5 |
| 10–22 kV | 10, 11, 12, 17, 18, 20, 21, 22, 22.798 | 15 | 7.5 |
| 24–73 kV | 24, 45, 47, 50, 55, 60, 66, 73 | 20 | 10.0 |
| 132–300 kV | 132, 145, 300 | 30 | 15.0 |
| 420 kV | 420 | 40 | 20.0 |

</div>

</div>

### 2.5 Line length and clearing area

Within the study area, the powerline clearings cover **407,171 daa**
(dekar; 1 daa = 1,000 m²). That is 0.67 % of the AOI, from 24,180 km of
line (<a href="#fig-class" class="quarto-xref">Figure 4</a>).

<div id="fig-class">

![](img/fig-class-1.png)

Figure 4: Line length and clearing area in the study area, by voltage
class (total clearing width and buffer per side in brackets).

</div>

<div id="fig-kv">

![](img/fig-kv-1.png)

Figure 5: Line length and clearing area for each recorded voltage,
grouped by voltage class.

</div>

<div id="fig-level">

![](img/fig-level-1.png)

Figure 6: Line length and clearing area by grid level (nveNettniv).

</div>

<div id="fig-owner">

![](img/fig-owner-1.png)

Figure 7: Line length and clearing area by owner (the 12 owners with the
most clearing area; the rest are grouped as Other).

</div>

<div id="fig-year">

![](img/fig-year-1.png)

Figure 8: Line length and clearing area by decade the line was put into
operation (driftsatt). The year is recorded for 56 % of the line length;
segments without a year are not shown. The earliest value, 1900, may be
a placeholder.

</div>

## 3. Method

The analysis is done in R. Each step is a script in [`code/`](code/),
and the code below is read directly from those scripts. The software
environment is defined in [`pixi.toml`](pixi.toml) (R 4.5.3, sf, terra,
ggplot2 and Quarto). To rerun everything:

``` bash
pixi run analysis   # code/1_prepare_lines.R, code/2_corridors.R
pixi run render     # this report -> README.md and PolliNVE.html
```

### 3.1 Select the powerlines in the study area

Every segment that intersects the AOI is kept, including very short
pieces that are not connected to any other line. Line lengths in the
study area come from a copy of the segments clipped to the AOI. Only
segments that cross the boundary need to be cut, which keeps this step
fast.

``` r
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
```

``` r
# only segments that cross the AOI boundary need cutting
crosses <- lengths(st_intersects(lines_aoi, st_cast(st_geometry(aoi), "MULTILINESTRING"))) > 0
cut <- st_intersection(lines_aoi[crosses, ], st_geometry(aoi)) |>
  st_collection_extract("LINESTRING", warn = FALSE) |>
  group_by(lokalID) |>                       # re-assemble pieces of the same segment
  summarise(across(-geometry, first), do_union = TRUE, .groups = "drop")
lines_aoi_clip <- bind_rows(lines_aoi[!crosses, ], cut) |>
  mutate(len_m = as.numeric(st_length(geometry)))
```

### 3.2 Buffer, clip and dissolve the clearings

Each segment is buffered on both sides by half the clearing width of its
voltage class (<a href="#tbl-widths" class="quarto-xref">Table 4</a>).
For example, a 20 m clearing is a 10 m buffer on each side of the
centreline. The buffers have round caps and joins. The buffers are made
**before** clipping to the AOI, so corridors at the boundary are cut
correctly. Overlapping corridors are dissolved, so that ground is only
counted once. Where classes overlap, the area goes to the
**highest-voltage** class.

``` r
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
```

``` r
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
```

Dissolving removed 108,340 daa. That is 21.0 % of the area you would get
by adding up the buffers of all segments
(<a href="#tbl-corridor-class" class="quarto-xref">Table 5</a>).
Relative to their length, the overlap is largest for the 24–73 kV and
132–300 kV lines, which often share a corridor with each other or with a
higher-voltage line.

<div id="tbl-corridor-class">

Table 5: Line length and clearing area by voltage class. “Summed
buffers” adds up the buffer of every segment; “Clearing area” is the
dissolved area, with overlaps counted once.

<div class="cell-output-display">

| Voltage class | Clearing width (m) | Buffer per side (m) | Line length (km) | Summed buffers (daa) | Clearing area (daa) | Overlap removed (%) |
|:---|---:|---:|---:|---:|---:|---:|
| \< 10 kV | 5 | 2.5 | 20 | 101 | 68 | 31.9 |
| 10–22 kV | 15 | 7.5 | 12,283 | 191,259 | 176,721 | 7.6 |
| 24–73 kV | 20 | 10.0 | 4,998 | 104,373 | 72,348 | 30.7 |
| 132–300 kV | 30 | 15.0 | 5,550 | 166,750 | 110,810 | 33.5 |
| 420 kV | 40 | 20.0 | 1,329 | 53,028 | 47,223 | 10.9 |

</div>

</div>

### 3.3 Attribute the clearing area to owner, grid level, kV and year

The clearing area is exact for each voltage class. For each class × grid
level × owner group, the dissolved buffer is intersected with the
class’s corridor. Groups within the same class can overlap, so their
areas are scaled to add up to the class total.

For the breakdowns by kV value and commissioning year, each segment gets
a share of its group’s area in proportion to the area of its own buffer.

``` r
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
```

The corridor polygons are saved in
`data/derived/kraftlinje_corridors.gpkg`.

## 4. Map technical specifications

<!--# Metadata for each map layer: format, CRS, resolution, extent, attributes, class descriptions. -->

*To be written once the map products are final.*

## 5. Technical interventions

<!--# Description of the technical interventions for each of the 5 categories of tiltak. -->

*To be written.*

## 6. How to interpret the maps

*To be written.*

## 7. Examples

<!--# A few case studies showing how to read the maps and which interventions are recommended. -->

*To be written.*

## 8. Map limitations

**Powerline data**

- NVE Kraftnett contains overhead lines only. Underground and sea cables
  do not have a clearing and are not included.
- Positional accuracy varies between segments (`noyaktighe` and
  `malemetode`, which are often empty).
- The commissioning year is missing for about a third of the line
  length.
- The voltages 8.7 and 22.798 kV may be errors in the NVE data rather
  than real voltages (section 2.4). They affect only a small length of
  line.
- All segments are kept, including some very short pieces that are not
  connected to any other line. Some may be digitising errors (for
  example, three segments of about 5 m stacked on the same spot), but
  they add very little area.

**Clearing widths**

- The widths come from visual inspection of Google imagery. The images
  date from different years, and clearings may have been cut or grown
  back since.
- The **upper** value of each measured range is used, so the clearing
  area is an upper estimate.
- The voltages that were not measured (10, 55 and 60 kV) were assigned
  to the nearest class and need to be checked against imagery.
- The clearing is a fixed-width corridor along the centreline. It does
  not account for:
  - where the line crosses water, farmland or built-up areas that were
    never forest
  - corridors that are wider or narrower than the class width
  - corridors that have grown back

**Raster data**

- *Predicted management effects* has 50 m cells, which is wider than
  most of the clearings (5–40 m). Summarising it within corridors will
  mix in values from the surrounding land.
- The raster is in a different CRS (UTM 33N) from the vector data (UTM
  32N).
