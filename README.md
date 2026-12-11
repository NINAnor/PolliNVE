# Making map layers available for wild-bee-friendly management of powerline clearings in south-eastern Norway
Megan Nowell
2026-12-11

- [1. Introduction](#1-introduction)
- [2. Data sources](#2-data-sources)
- [3. Method](#3-method)
- [4. Map technical specifications](#4-map-technical-specifications)
- [5. Technical interventions](#5-technical-interventions)
- [6. How to interpret the maps](#6-how-to-interpret-the-maps)
- [7. Examples](#7-examples)
- [8. Map limitations](#8-map-limitations)
- [9. Licence and citation](#9-licence-and-citation)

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
| **Bee prediction models** | Sydenham, Moe & Eldegard (2020), *Landscape and Urban Planning* 193, 103673 ([peer-reviewed paper](https://www.sciencedirect.com/science/article/pii/S0169204619301185)) |
| **Interactive map** | <https://ninanor.github.io/PolliNVE/> |

## 1. Introduction

<!--# Written by Megan Nowell -->

Wild bees are important pollinators of wild plants and crops, and many
species are in decline, both globally and in Norway. In the 2015
Norwegian Red List, 30 % of the 208 bee species assessed were
red-listed. The main threats are the loss and fragmentation of
flower-rich habitat, pesticides, harmful alien species and climate
change.

Norway’s *National pollinator strategy* ([Norwegian Ministries
2018](https://www.regjeringen.no/contentassets/3e16b8410e704d54af40bcb3e687fb4e/national-pollinator-strategy.pdf))
aims to secure viable populations of wild bees and other pollinating
insects. It lists land beneath power lines among the areas that are
important for pollinators, and asks the energy sector to prioritise
consideration for pollinators in how it manages its land. The land under
power lines has to be cleared regularly to keep it from becoming
overgrown, and the strategy notes that it can be good habitat for
pollinators if it is managed in a way that favours flowering plants. It
points to field experiments in eastern Norway in which clearings where
the branches and trees were cut *and removed* had the most bee species
(Sydenham et al. 2016, 2020).

This project builds on that work. It combines the prediction maps of
[Sydenham et
al. (2020)](https://www.sciencedirect.com/science/article/pii/S0169204619301185)
with NVE’s map of the power grid to show where, within the existing
powerline clearings in forest in south-eastern Norway, removing the cut
wood would give the largest additional benefit for wild bees. The
management treatments are described in section 5.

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
are 50 m and the CRS is WGS 84 / UTM zone 33N (EPSG:32633). WGS 84 and
ETRS89 differ by less than 1 m in the study area, so the raster is used
on its own grid and only relabelled to EPSG:25833 (section 3.4, step 8).

The raster comes from Sydenham, Moe & Eldegard
([2020](https://www.sciencedirect.com/science/article/pii/S0169204619301185)),
*When context matters: Spatial prediction models of environmental
conditions can identify target areas for wild bee habitat management
interventions* (Landscape and Urban Planning 193, 103673). It predicts
the number of wild bee species in powerline clearings in south-eastern
Norway under three management regimes, which were tested in a field
experiment in 19 clearings (plots 30 m long across the full width of the
clearing, with bees caught in window traps in 2013):

- **Uncut** (control): the trees and shrubs are left standing.
- **Cut**: the standard maintenance clearing, with the cut wood left on
  the ground.
- **Cut and remove**: the clearing is cut and the cut wood is removed.

Section 5 describes the three treatments and how this project uses them.

Removing the debris gave the largest increase in bee species richness
(Sydenham et al. [2016](https://doi.org/10.1002/ece3.1963), 2020), but
only where the vegetation is dominated by forbs, on productive soils at
low elevation. Where the vegetation is dominated by dwarf shrubs (poor
soils, higher elevation), the gain was small or absent. The plant
community (the first axis of an NMDS ordination, from dwarf-shrub to
forb dominated) was predicted for every 50 m cell from elevation,
terrain ruggedness, site productivity (AR50), climate, tree cover and
wetlands in the surroundings, and the width of the clearing. Combined
with the experiment, this gives the predicted bee species richness under
each regime, and the difference between them, for every cell
(<a href="#tbl-mgmt" class="quarto-xref">Table 2</a>). The difference
*cut and remove* minus *cut* (`CutRemoveVsCut`) is the expected gain
from removing the debris after the normal clearing, and is used here to
set the management priority (section 4.3). The predictions apply to
powerline clearings in forest in this region, and are based on a limited
number of experimental sites.

<div id="tbl-mgmt">

Table 2: Bands in *Predicted management effects.tif* (Sydenham et
al. 2020). Values are predicted numbers of wild bee species.

<div class="cell-output-display">

| Band | Name | Min | Max | Description |
|---:|:---|---:|---:|:---|
| 1 | BeeSRcontrol | 0.00 | 6.51 | Predicted bee species richness, uncut (control) |
| 2 | BeeSRcut | 0.00 | 19.09 | Predicted bee species richness, cut and left on the ground (standard clearing) |
| 3 | BeeSRcutANDremove | 0.00 | 56.41 | Predicted bee species richness, cut and debris removed |
| 4 | CutRemoveVsCut | -3.20 | 37.32 | Difference: cut and remove minus cut (gain from removing the debris); used for the priority |
| 5 | CutRemoveVsUnCut | -1.45 | 50.45 | Difference: cut and remove minus uncut |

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

### 3.4 Management units: mast-to-mast spans in forest

Sections 3.1–3.3 describe the clearing area. For the management maps,
the clearings are split into units that can be managed separately: the
stretch between two masts (a span), within forest. This workflow uses
the NVE download of 27 November 2026 (lines and masts) and is run in
ETRS89 / UTM zone 33N (EPSG:25833), the CRS of the forest data and the
delivery. To rerun it:

``` bash
pixi run management   # code/3_spans.R, 4_forest_units.R, 5_raster_summary.R, 6_management_summary.R
```

SR16 is not included in the repository. Point to your own copy of the
SR16 file geodatabase with `SR16_GDB=/path/to/sr16.gdb` in a `.Renviron`
file in the project folder (git-ignored), or place it at
`data/sr16.gdb`.

**1. Inputs and checks.** The lines are joined to the clearing width
lookup (section 2.4). The lookup gives both the total width and the
buffer per side, and the script checks that one is half the other. Lines
with no voltage, or a voltage not in the lookup, are excluded and listed
for review.

<details class="code-fold">
<summary>Code</summary>

``` r
aoi <- st_read(path_aoi, quiet = TRUE) |> st_transform(crs_mgmt) |> st_union() |> st_make_valid()
box <- pilot_box()
area_sel <- if (is.null(box)) aoi else st_intersection(aoi, box)

lookup <- read_csv(path_width_lookup, show_col_types = FALSE)
stopifnot(all(c("spenningkV", "buffer_per_side_m", "clearing_width_m") %in% names(lookup)))
# the lookup gives both: buffer_per_side_m = clearing_width_m / 2 is used for the buffer
stopifnot(isTRUE(all.equal(lookup$buffer_per_side_m, lookup$clearing_width_m / 2)))

lines_raw <- st_read(path_lines_2711, quiet = TRUE)
stopifnot(st_crs(lines_raw)$epsg == 25832)
lines <- lines_raw |>
  st_zm() |>
  st_transform(crs_mgmt)
lines <- lines[lengths(st_intersects(lines, area_sel)) > 0, ] |>
  mutate(kV = as.numeric(spenningkV)) |>
  left_join(lookup |> select(spenningkV, kv_class, half_width_m = buffer_per_side_m),
            by = c("kV" = "spenningkV"))

review_lines <- bind_rows(
  lines |> st_drop_geometry() |> filter(is.na(kV)) |>
    transmute(lokalID, issue = "missing voltage", detail = "excluded"),
  lines |> st_drop_geometry() |> filter(!is.na(kV), is.na(half_width_m)) |>
    transmute(lokalID, issue = "voltage not in lookup", detail = paste(kV, "kV; excluded"))
)
unmatched_lookup <- setdiff(lookup$spenningkV, lines$kV)
lines <- lines |> filter(!is.na(half_width_m)) |> st_cast("LINESTRING", warn = FALSE)
lines$seg <- seq_len(nrow(lines))

masts <- st_read(path_masts_2711, quiet = TRUE) |> st_zm() |> st_transform(crs_mgmt)
masts <- masts[lengths(st_intersects(masts, st_buffer(area_sel, 1000))) > 0, ] |>
  select(mast_id = lokalID, mast_eier = eier, mast_nettniv = nveNettniv, mast_navn = navn)
mxy <- st_coordinates(masts)
masts$mast_x <- mxy[, 1]; masts$mast_y <- mxy[, 2]
```

</details>

**2. Split the lines and match the masts.** Each line is split at every
vertex. In the NVE data most vertices sit on a mast, so a piece is
usually one span or part of one. A vertex is on a mast if a mast lies
within 5 m.

<details class="code-fold">
<summary>Code</summary>

``` r
cc <- as_tibble(st_coordinates(lines)[, c("X", "Y", "L1")])
pieces <- cc |>
  group_by(L1) |>
  mutate(vi = row_number(), x1 = lead(X), y1 = lead(Y)) |>
  ungroup() |>
  filter(!is.na(x1)) |>
  transmute(seg = L1, vi, x0 = X, y0 = Y, x1, y1) |>
  mutate(len = sqrt((x1 - x0)^2 + (y1 - y0)^2)) |>
  filter(len > 0.01) |>
  left_join(st_drop_geometry(lines) |>
              select(seg, lokalID, kV, kv_class, half_width_m, eier, nveNettniv, malemetode),
            by = "seg") |>
  mutate(pid = row_number(),
         k0 = vkey(x0, y0), k1 = vkey(x1, y1),
         mx = (x0 + x1) / 2, my = (y0 + y1) / 2,
         bearing = (atan2(y1 - y0, x1 - x0) * 180 / pi) %% 180)

# vertex degree: number of piece ends meeting at a vertex (2 = simple continuation)
ends   <- bind_rows(pieces |> select(pid, key = k0), pieces |> select(pid, key = k1))
degree <- count(ends, key, name = "deg")
```

</details>

<details class="code-fold">
<summary>Code</summary>

``` r
verts <- bind_rows(pieces |> transmute(key = k0, x = x0, y = y0, eier),
                   pieces |> transmute(key = k1, x = x1, y = y1, eier)) |>
  distinct(key, .keep_all = TRUE)
vpts <- st_as_sf(verts, coords = c("x", "y"), crs = crs_mgmt, remove = FALSE)
nn <- st_nearest_feature(vpts, masts)
verts <- verts |>
  mutate(mast_row = nn,
         mast_dist = as.numeric(st_distance(vpts, masts[nn, ], by_element = TRUE)),
         n_masts_tol = lengths(st_is_within_distance(vpts, masts, mast_tol)),
         on_mast = mast_dist <= mast_tol,
         mast_id = ifelse(on_mast, masts$mast_id[mast_row], NA),
         owner_match = ifelse(on_mast, masts$mast_eier[mast_row] == eier, NA))
rm(vpts)
```

</details>

**3. Find lines that share a corridor.** Two pieces of different lines
run in parallel if their bearings differ by less than 20° and the
mid-point of at least one of them lies alongside the other piece (it
projects onto it), within the sum of the two half-widths. This also
catches lines whose masts are not opposite each other (a short piece
lies alongside a long one), and lines digitised on top of each other.
Pieces that only continue each other end to end do not overlap and are
not paired. Pieces linked by parallel pairs, and joined end to end along
each line, form a shared corridor. Without this step, the span seeds of
lines in the same clearing alternate, and the corridor is cut into a
saw-tooth of small pieces.

<details class="code-fold">
<summary>Code</summary>

``` r
# candidate pairs from piece bounding boxes expanded by the largest possible distance
max_d <- 2 * max(pieces$half_width_m)
xa <- pmin(pieces$x0, pieces$x1) - max_d; xb <- pmax(pieces$x0, pieces$x1) + max_d
ya <- pmin(pieces$y0, pieces$y1) - max_d; yb <- pmax(pieces$y0, pieces$y1) + max_d
bb <- st_sfc(lapply(seq_along(xa), \(i) st_polygon(list(matrix(
  c(xa[i], xb[i], xb[i], xa[i], xa[i], ya[i], ya[i], yb[i], yb[i], ya[i]), ncol = 2))))
  , crs = crs_mgmt)
cand <- st_intersects(bb, bb)
rm(bb)
pairs <- tibble(i = rep(seq_along(cand), lengths(cand)), j = unlist(cand)) |> filter(i < j)
rm(cand)
P <- pieces
# two pieces of different lines are parallel if their bearings differ by less than angle_tol
# and the midpoint of at least one of them lies alongside the other (its projection falls
# inside the other piece) within the two half-widths. Pieces that only continue each other
# end to end do not overlap and are not paired; pieces with offset masts are, because the
# shorter piece lies alongside the longer one.
along <- function(px, py, ax, ay, bx, by) {        # position of the projection on a -> b (0-1)
  dx <- bx - ax; dy <- by - ay
  ((px - ax) * dx + (py - ay) * dy) / pmax(dx^2 + dy^2, 1e-9)
}
pairs <- pairs |>
  filter(P$seg[i] != P$seg[j]) |>
  mutate(dang = abs(P$bearing[i] - P$bearing[j]), dang = pmin(dang, 180 - dang)) |>
  filter(dang < angle_tol) |>
  mutate(D = P$half_width_m[i] + P$half_width_m[j],
         d_ij = pt_seg(P$mx[i], P$my[i], P$x0[j], P$y0[j], P$x1[j], P$y1[j])$d,
         d_ji = pt_seg(P$mx[j], P$my[j], P$x0[i], P$y0[i], P$x1[i], P$y1[i])$d,
         t_ij = along(P$mx[i], P$my[i], P$x0[j], P$y0[j], P$x1[j], P$y1[j]),
         t_ji = along(P$mx[j], P$my[j], P$x0[i], P$y0[i], P$x1[i], P$y1[i]),
         ok_ij = t_ij > 0 & t_ij < 1 & d_ij <= D,
         ok_ji = t_ji > 0 & t_ji < 1 & d_ji <= D) |>
  filter(ok_ij | ok_ji) |>
  mutate(sep = pmin(ifelse(ok_ij, d_ij, Inf), ifelse(ok_ji, d_ji, Inf))) |>
  select(-t_ij, -t_ji, -ok_ij, -ok_ji)

# pieces with a parallel partner, joined end to end at simple (degree-2) vertices, form
# chains (one per line); chains linked by parallel pairs form a shared-corridor group
has_par <- unique(c(pairs$i, pairs$j))
ends_p <- ends |> filter(pid %in% has_par) |> left_join(degree, by = "key") |> filter(deg == 2)
touch <- ends_p |> inner_join(ends_p, by = "key", relationship = "many-to-many") |>
  filter(pid.x < pid.y) |> transmute(from = pid.x, to = pid.y)
vtx <- tibble(name = has_par)
pieces$chain <- NA_integer_
pieces$chain[has_par] <- components(graph_from_data_frame(touch, directed = FALSE, vertices = vtx))$membership
pieces$group <- NA_integer_
pieces$group[has_par] <- components(graph_from_data_frame(
  bind_rows(touch, pairs |> transmute(from = i, to = j)), directed = FALSE, vertices = vtx))$membership
```

</details>

**4. Choose a reference line and make a shared centreline.** In each
shared corridor, the best-mapped line is the reference: the line with
the most vertices on a mast of the same owner, weighted by length. The
parallel lines it covers do not get their own spans. The shared
centreline is the reference line with each vertex moved to the mean of
itself and the nearest point on each parallel line. The masts on the
reference line are moved with it, and their original positions are kept
as attributes. Where parallel lines have different widths, the highest
voltage’s width is recorded as the applied width.

<details class="code-fold">
<summary>Code</summary>

``` r
on_mast <- setNames(verts$on_mast & coalesce(verts$owner_match, FALSE), verts$key)
pieces <- pieces |> mutate(mast_ok = (on_mast[k0] + on_mast[k1]) / 2)

# greedy cover: in each group, take the best-mapped chain as reference; pieces parallel
# to it are covered; repeat until every piece in the group is either reference or covered
pieces$role <- ifelse(is.na(pieces$group), "single", NA)
pair_both <- bind_rows(pairs |> select(a = i, b = j), pairs |> select(a = j, b = i))
for (round in 1:50) {
  open <- pieces |> filter(!is.na(group), is.na(role))
  if (nrow(open) == 0) break
  best <- open |>
    group_by(group, chain) |>
    summarise(score = sum(len) * (0.5 + mean(mast_ok)), kv = max(kV), .groups = "drop") |>
    arrange(group, desc(score), desc(kv)) |>
    distinct(group, .keep_all = TRUE)
  new_ref <- open |> semi_join(best, by = c("group", "chain")) |> pull(pid)
  pieces$role[new_ref] <- "reference"
  covered <- pair_both |> filter(a %in% new_ref) |> pull(b) |> unique()
  covered <- covered[is.na(pieces$role[covered])]
  pieces$role[covered] <- "covered"
}
stopifnot(!anyNA(pieces$role))
```

</details>

<details class="code-fold">
<summary>Code</summary>

``` r
# each reference vertex is moved to the mean of itself and the nearest point on each
# parallel chain (one point per chain, only chains within clearing distance)
ref_pairs <- pair_both |>
  filter(pieces$role[a] == "reference", pieces$role[b] == "covered")
proj <- bind_rows(
  ref_pairs |> mutate(key = pieces$k0[a], vx = pieces$x0[a], vy = pieces$y0[a]),
  ref_pairs |> mutate(key = pieces$k1[a], vx = pieces$x1[a], vy = pieces$y1[a])
) |>
  mutate(D = pieces$half_width_m[a] + pieces$half_width_m[b], chain_b = pieces$chain[b])
pr <- pt_seg(proj$vx, proj$vy, pieces$x0[proj$b], pieces$y0[proj$b], pieces$x1[proj$b], pieces$y1[proj$b])
shift <- proj |>
  mutate(d = pr$d, qx = pr$qx, qy = pr$qy) |>
  filter(d <= D) |>
  group_by(key, chain_b) |> slice_min(d, n = 1, with_ties = FALSE) |> ungroup() |>
  group_by(key) |>
  summarise(vx = first(vx), vy = first(vy), n_par = n(),
            cx = (first(vx) + sum(qx)) / (n() + 1), cy = (first(vy) + sum(qy)) / (n() + 1),
            .groups = "drop") |>
  mutate(shift_m = sqrt((cx - vx)^2 + (cy - vy)^2))
sx <- setNames(shift$cx, shift$key); sy <- setNames(shift$cy, shift$key)
pieces <- pieces |>
  mutate(cx0 = coalesce(unname(sx[k0]), x0), cy0 = coalesce(unname(sy[k0]), y0),
         cx1 = coalesce(unname(sx[k1]), x1), cy1 = coalesce(unname(sy[k1]), y1))

# applied width and contributing lines for each reference piece (highest voltage wins)
contrib <- pair_both |> filter(pieces$role[a] == "reference") |>
  group_by(a) |>
  summarise(par_half = max(pieces$half_width_m[b]),
            par_ids = paste(unique(pieces$lokalID[b]), collapse = ";"),
            par_kv  = paste(sort(unique(pieces$kV[b])), collapse = ";"), .groups = "drop")
pieces <- pieces |>
  left_join(contrib, by = c("pid" = "a")) |>
  mutate(applied_half_m = pmax(half_width_m, coalesce(par_half, 0)),
         mixed_width = !is.na(par_half) & par_half != half_width_m)
```

</details>

**5. Make the spans.** Along each reference line or single line, a span
runs from one mast to the next. A span also ends where a line starts or
ends, or enters or leaves a shared corridor. Some lines have two
vertices a metre or two apart at the same mast, so a mast only starts a
new span if it is at least 10 m along the line from the previous break,
is not the same mast again, and is at least 10 m before the next forced
break (line end or corridor change). Without this, many spans would be
only a few metres long. Shared corridors get a corridor ID starting with
`P`. Single lines between junctions get one starting with `S`.

<details class="code-fold">
<summary>Code</summary>

``` r
# A span breaks where a line starts, has a gap, or enters or leaves a shared corridor
# (forced breaks), and at masts. Some lines have two vertices a metre or two apart at the
# same mast, which would make spans of a few metres; a mast vertex therefore only starts a
# new span if it is at least min_span_m along the line from the previous break, is not the
# same mast as the previous break, and is at least min_span_m before the next forced break.
mast_breaks <- function(d0, len, forced, cand, mast) {
  n <- length(d0); brk <- forced
  d_end <- d0 + len
  # start of the next forced break (or the end of the run) for every piece
  nxt <- rev(cummin(rev(ifelse(c(forced[-1], TRUE), c(d0[-1], d_end[n]), Inf))))
  last_d <- d0[1]; last_m <- NA_character_
  for (k in seq_len(n)) {
    if (forced[k]) { last_d <- d0[k]; last_m <- mast[k]; next }
    if (cand[k] && d0[k] - last_d >= min_span_m && nxt[k] - d0[k] >= min_span_m &&
        !identical(mast[k], last_m)) {
      brk[k] <- TRUE; last_d <- d0[k]; last_m <- mast[k]
    }
  }
  brk
}
seeds <- pieces |>
  filter(role != "covered") |>
  arrange(seg, vi) |>
  group_by(seg) |>
  mutate(forced = row_number() == 1 | vi != lag(vi) + 1 |
           coalesce(group != lag(group), !is.na(group) | !is.na(lag(group))),
         cand = verts$on_mast[match(k0, verts$key)],
         mast0 = verts$mast_id[match(k0, verts$key)],
         d0 = cumsum(len) - len,
         brk = mast_breaks(d0, len, forced, cand, mast0)) |>
  ungroup() |>
  select(-forced, -cand, -mast0, -d0) |>
  mutate(span_id = cumsum(brk))

# corridors: shared-corridor groups, and chains of single pieces between junctions
singles <- seeds |> filter(role == "single")
ends_s <- bind_rows(singles |> select(pid, key = k0), singles |> select(pid, key = k1)) |>
  left_join(degree, by = "key") |> filter(deg == 2)
touch_s <- ends_s |> inner_join(ends_s, by = "key", relationship = "many-to-many") |>
  filter(pid.x < pid.y)
gs <- graph_from_data_frame(touch_s |> transmute(from = pid.x, to = pid.y), directed = FALSE,
                            vertices = tibble(name = singles$pid))
single_corr <- setNames(components(gs)$membership, singles$pid)
seeds <- seeds |>
  mutate(corridor_id = ifelse(is.na(group), sprintf("S%06d", single_corr[as.character(pid)]),
                              sprintf("P%06d", group)))

vinfo <- verts |> select(key, mast_id, mast_dist, mast_row, n_masts_tol, owner_match)
spans <- seeds |>
  group_by(span_id) |>
  summarise(corridor_id = first(corridor_id), lokalID = first(lokalID), kV = first(kV),
            kv_class = first(kv_class), role = first(role),
            applied_half_m = max(applied_half_m), mixed_width = any(mixed_width),
            par_ids = paste(setdiff(unique(unlist(strsplit(par_ids, ";"))), NA), collapse = ";"),
            par_kv = paste(setdiff(unique(unlist(strsplit(par_kv, ";"))), NA), collapse = ";"),
            key_from = first(k0), key_to = last(k1), length_m = sum(len), n_pieces = n(),
            .groups = "drop") |>
  left_join(vinfo |> rename_with(\(x) paste0(x, "_from"), -key), by = c("key_from" = "key")) |>
  left_join(vinfo |> rename_with(\(x) paste0(x, "_to"), -key), by = c("key_to" = "key")) |>
  mutate(mast_from_id = ifelse(mast_dist_from <= mast_tol, mast_id_from, NA),
         mast_to_id   = ifelse(mast_dist_to   <= mast_tol, mast_id_to,   NA),
         mast_from_x = ifelse(is.na(mast_from_id), NA, masts$mast_x[mast_row_from]),
         mast_from_y = ifelse(is.na(mast_from_id), NA, masts$mast_y[mast_row_from]),
         mast_to_x   = ifelse(is.na(mast_to_id),   NA, masts$mast_x[mast_row_to]),
         mast_to_y   = ifelse(is.na(mast_to_id),   NA, masts$mast_y[mast_row_to]),
         offset_from_m = ifelse(is.na(mast_from_id), NA, mast_dist_from),
         offset_to_m   = ifelse(is.na(mast_to_id),   NA, mast_dist_to),
         span_resolved = !is.na(mast_from_id) & !is.na(mast_to_id)) |>
  select(-starts_with("mast_id_"), -starts_with("mast_dist_"), -starts_with("mast_row_"))
```

</details>

**6. Split the corridor footprint into spans.** The footprint is the
union of every line’s clearing buffer, including the parallel lines.
This keeps the full combined clearing where lines run side by side,
rather than a single width around the centreline. Each part of the
footprint is given to the nearest span, using a Voronoi partition of
points placed every 5 m along the spans. Neighbouring spans therefore
share a boundary at each mast, do not overlap, and together cover the
whole footprint. Where corridors cross, the area is split by distance to
each line.

<details class="code-fold">
<summary>Code</summary>

``` r
# footprint = union of every line's clearing buffer (also the covered parallel lines);
# each part of it goes to the nearest span seed (Voronoi of points along the spans)
piece_geom <- function(d, x0, y0, x1, y1) st_sfc(lapply(seq_len(nrow(d)), \(i)
  st_linestring(matrix(c(d[[x0]][i], d[[x1]][i], d[[y0]][i], d[[y1]][i]), 2))), crs = crs_mgmt)

sp <- seeds |> mutate(len_c = sqrt((cx1 - cx0)^2 + (cy1 - cy0)^2), n = pmax(1, floor(len_c / 5)))
seed_pts <- sp[rep(seq_len(nrow(sp)), sp$n), c("span_id", "cx0", "cy0", "cx1", "cy1", "n")] |>
  group_by(span_id, cx0, cy0) |>
  mutate(t = (row_number() - 0.5) / n) |>
  ungroup() |>
  transmute(span_id, x = cx0 + t * (cx1 - cx0), y = cy0 + t * (cy1 - cy0)) |>
  distinct(x = round(x, 2), y = round(y, 2), .keep_all = TRUE)

tiles <- st_make_grid(area_sel, cellsize = tile_size)
tiles <- tiles[lengths(st_intersects(tiles, area_sel)) > 0]
pieces_sf <- st_sf(pieces |> select(pid, half_width_m), geometry = piece_geom(pieces, "x0", "y0", "x1", "y1"))
piece_tile <- st_intersects(tiles, pieces_sf)

span_parts <- vector("list", length(tiles))
for (k in seq_along(tiles)) {
  if (length(piece_tile[[k]]) == 0) next
  tile <- tiles[k]
  fp <- pieces_sf[piece_tile[[k]], ]
  fp <- st_buffer(fp, dist = fp$half_width_m, nQuadSegs = 4) |> st_union()
  fp <- st_intersection(fp, st_intersection(tile, area_sel))
  if (length(fp) == 0 || st_is_empty(fp)) next
  bb <- st_bbox(st_buffer(tile, 300))
  pts <- seed_pts |> filter(x >= bb$xmin, x <= bb$xmax, y >= bb$ymin, y <= bb$ymax)
  if (nrow(pts) < 2) { message("tile ", k, ": footprint without nearby span seeds"); next }
  pts <- st_as_sf(pts, coords = c("x", "y"), crs = crs_mgmt)
  cells <- st_voronoi(st_union(pts), envelope = st_as_sfc(bb)) |>
    st_collection_extract("POLYGON") |> st_sf(geometry = _)
  cells$span_id <- pts$span_id[vapply(st_intersects(cells, pts), \(x) x[1], integer(1))]
  cells <- cells |> group_by(span_id) |> summarise(.groups = "drop")
  part <- suppressWarnings(st_intersection(cells, fp)) |>
    st_collection_extract("POLYGON", warn = FALSE)
  span_parts[[k]] <- part |> group_by(span_id) |> summarise(.groups = "drop")
  if (k %% 50 == 0) message(sprintf("tile %d / %d", k, length(tiles)))
}
span_poly <- bind_rows(span_parts)
multi <- span_poly$span_id %in% span_poly$span_id[duplicated(span_poly$span_id)]
span_poly <- bind_rows(
  span_poly[!multi, ],
  span_poly[multi, ] |> group_by(span_id) |> summarise(.groups = "drop")
) |>
  st_make_valid() |>
  left_join(spans |> select(span_id, corridor_id), by = "span_id") |>
  mutate(area_m2 = as.numeric(st_area(geometry)))
```

</details>

**7. Intersect with forest.** Forest is taken from *Skogressurskart
SR16* (NIBIO, vector version 2025, EPSG:25833). Only the geometry is
used: the SR16 polygons are dissolved into one forest mask, and no SR16
attributes are carried over. Each span is overlaid with the mask, and
each connected piece of forest in a span becomes one management unit
with its own `polygon_id`. The units are therefore the corridor in
forested areas. Pieces in the same span share a `span_id`. The owner and
grid level of the line are added from Kraftlinje. In a shared corridor,
the owners of all the parallel lines are listed as well.

<details class="code-fold">
<summary>Code</summary>

``` r
span_poly <- readRDS(file.path(dir_mgmt, "span_polygons.rds"))
spans     <- readRDS(file.path(dir_mgmt, "spans.rds"))
stopifnot(st_crs(span_poly)$epsg == crs_mgmt)
sr16_info <- st_layers(path_sr16)
stopifnot(sr16_layer %in% sr16_info$name,
          st_crs(sr16_info$crs[[match(sr16_layer, sr16_info$name)]])$epsg == crs_mgmt)

# each span goes to the tile that holds its centroid; forest is read for the
# bounding box of those spans, so spans are not cut at tile edges
cent <- st_coordinates(st_point_on_surface(st_geometry(span_poly)))
span_poly$tile <- paste(floor(cent[, 1] / tile_size), floor(cent[, 2] / tile_size))
tiles <- split(seq_len(nrow(span_poly)), span_poly$tile)

units <- vector("list", length(tiles))
for (k in seq_along(tiles)) {
  sp <- span_poly[tiles[[k]], ]
  bb <- st_as_sfc(st_bbox(sp))
  forest <- st_read(path_sr16, query = paste("SELECT gid FROM", sr16_layer),
                    wkt_filter = st_as_text(bb), quiet = TRUE)
  if (nrow(forest) == 0) next
  forest <- st_geometry(forest)
  forest <- forest[lengths(st_intersects(forest, sp)) > 0]
  if (length(forest) == 0) next
  # dissolve SR16 into one forest mask, then overlay with the spans (geometry only)
  mask <- forest |> st_make_valid() |> st_crop(st_bbox(sp)) |> st_union() |> st_make_valid()
  x <- suppressWarnings(st_intersection(sp |> select(span_id), mask))
  # one unit per span and connected piece of forest
  units[[k]] <- x |> st_collection_extract("POLYGON", warn = FALSE) |>
    group_by(span_id) |> summarise(.groups = "drop") |>
    st_cast("MULTIPOLYGON") |> st_cast("POLYGON", warn = FALSE)
  if (k %% 50 == 0) message(sprintf("tile %d / %d (%.1f min)", k, length(tiles),
                                    as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
}

# line attributes: owner and grid level of the reference (or single) line, and the
# owners of the parallel lines it covers in a shared corridor
line_attr <- st_read(path_lines_2711, quiet = TRUE) |> st_drop_geometry() |>
  transmute(lokalID, eier, eierOrgnr, nettnivaa, nveNettniv,
            grid_level = unname(grid_levels[as.character(nveNettniv)]), line_name = navn)
stopifnot(!anyDuplicated(line_attr$lokalID))
par_owner <- spans |> select(span_id, lokalID, par_ids) |>
  mutate(ids = strsplit(paste(lokalID, par_ids, sep = ";"), ";")) |>
  select(span_id, ids) |> unnest(ids) |> filter(ids != "") |>
  left_join(line_attr |> select(lokalID, eier, nveNettniv), by = c("ids" = "lokalID")) |>
  group_by(span_id) |>
  summarise(n_lines = n_distinct(ids),
            eier_all = paste(sort(unique(na.omit(eier))), collapse = ";"),
            nveNettniv_all = paste(sort(unique(na.omit(nveNettniv))), collapse = ";"), .groups = "drop")

units <- bind_rows(units) |>
  mutate(area_m2 = as.numeric(st_area(geometry))) |>
  filter(area_m2 >= 1) |>                                  # slivers from the intersection
  arrange(span_id) |>
  mutate(polygon_id = sprintf("U%07d", row_number())) |>
  left_join(spans |> select(span_id, corridor_id, lokalID, kV, kv_class, role, applied_half_m,
                            mast_from_id, mast_from_x, mast_from_y, mast_to_id, mast_to_x, mast_to_y,
                            span_resolved), by = "span_id") |>
  left_join(line_attr, by = "lokalID") |>
  left_join(par_owner, by = "span_id")
```

</details>

**8. Summarise the predicted management effects.** For each unit and
each of the five bands
(<a href="#tbl-mgmt" class="quarto-xref">Table 2</a>), `exactextractr`
calculates the median and 75th percentile, weighting each 50 m cell by
the share of it that lies in the unit. The source grid is used as it is.
It is in WGS 84 / UTM 33N, which differs from ETRS89 by less than 1 m
here, so the units are not resampled.

<details class="code-fold">
<summary>Code</summary>

``` r
units <- readRDS(file.path(dir_mgmt, "units.rds"))
r <- rast(path_mgmt_tif)
band_names <- c(control = "BeeSRcontrol", cut = "BeeSRcut", cut_remove = "BeeSRcutANDremove",
                d_cutremove_vs_cut = "CutRemoveVsCut", d_cutremove_vs_control = "CutRemoveVsUnCut")
stopifnot(identical(unname(names(r)), unname(band_names)), crs(r, describe = TRUE)$code == "32633")
names(r) <- names(band_names)
cell_m2 <- prod(res(r))

# coverage-weighted median and 75th percentile of each band for a set of units
summarise_raster <- function(u) {
  u_r <- st_transform(u, crs(r))   # ETRS89 -> WGS 84: null transformation, coordinates unchanged
  stats <- exact_extract(r, u_r, fun = c("median", "quantile", "count"), quantiles = 0.75,
                         progress = FALSE)
  names(stats) <- names(stats) |>
    str_replace("^median\\.(.*)$", "\\1_median") |>
    str_replace("^q75\\.(.*)$", "\\1_p75") |>
    str_replace("^count\\.(.*)$", "\\1_count")
  u |>
    select(-any_of(c(names(stats), "raster_coverage", "cells_covered"))) |>
    bind_cols(stats) |>
    mutate(raster_coverage = pmin(1, control_count * cell_m2 / area_m2),   # share of the unit with raster values
           cells_covered = round(control_count, 2),
           across(ends_with("_median") | ends_with("_p75"), \(x) ifelse(control_count > 0, x, NA))) |>
    select(-ends_with("_count"))
}
units <- summarise_raster(units)
units_pre_ids <- units$polygon_id
```

</details>

### 3.5 Bee predictions for all forest

The predicted management effects are also delivered as a raster for all
forest in the study area, not only the powerline clearings. This shows
the predicted gain wherever a clearing might be made in future, and lets
users summarise the predictions over their own areas. The values are
predictions for a powerline clearing at that place, not for the forest
as it stands (section 2.3). The raster is made by
`code/9_raster_forest.R` (`pixi run raster-forest`, about one hour).

**1. Burn SR16 onto the raster grid.** The SR16 forest polygons (the
same source as step 7 in section 3.4) are read in 20 km tiles with a
spatial filter, because SR16 holds about 17 million polygons nationally
and reading them all at once runs out of memory. Each tile is burnt onto
the 50 m grid of *Predicted management effects*. A cell counts as forest
if its centre lies inside an SR16 polygon.

<details class="code-fold">
<summary>Code</summary>

``` r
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
```

</details>

**2. Clip and write.** All five bands
(<a href="#tbl-mgmt" class="quarto-xref">Table 2</a>) are set to NA
outside forest. The values in forest are unchanged, and the grid is not
resampled. As in section 3.4, the raster is relabelled from WGS 84 / UTM
33N to ETRS89 / UTM 33N (EPSG:25833). It is written as a Cloud Optimized
GeoTIFF with DEFLATE compression and internal overviews.

<details class="code-fold">
<summary>Code</summary>

``` r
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
```

</details>

Of the 18.1 million cells with predictions, 12.9 million (71 %) are in
SR16 forest. A cell on the edge of a forest is kept or dropped as a
whole, so the forest edge follows the 50 m grid.

## 4. Map technical specifications

### 4.1 Delivery to Dataleveranser

The data are delivered to Miljødirektoratet’s Dataleveranser, following
its *Leveranseinstruks geografiske data* (v2.0.1, 2025). The delivery
files are made by `code/8_delivery_gpkg.R` (`pixi run delivery`) in
`data/derived/management/delivery/dataleveranse/`. There are two
datasets, each in its own folder:

<div id="tbl-dataleveranse">

Table 6: Datasets delivered to Dataleveranser. Both use ETRS89 / UTM
zone 33N (EPSG:25833). `pollinator_skjoetselsenheter` is a temporary
resource title.

<div class="cell-output-display">

| Folder | File | Content |
|:---|:---|:---|
| pollinator_skjoetselsenheter_soeroestlandet_gpkg | pollinator_skjoetselsenheter_soeroestlandet_20261210_25833.gpkg | The management units (layer `skjoetselsenheter`), with 20 fields with Norwegian names (<a href="#tbl-delivery-fields" class="quarto-xref">Table 7</a>), a table `feltbeskrivelse` that describes each field in Norwegian, and a QGIS style for `prioritet` stored in the GeoPackage (same colours as the web map). Norwegian letters in text values are replaced (æ = ae, ø = oe, å = aa). |
|  | pollinator_skjoetselsenheter_soeroestlandet_20261210_25833.sld | The same style as an SLD file. |
| bieprediksjoner_soeroestlandet_geotiff | bieprediksjoner_soeroestlandet_20261210_25833.tif | Bee predictions for all SR16 forest (section 3.5): the five bands of *Predicted management effects* (<a href="#tbl-mgmt" class="quarto-xref">Table 2</a>), 50 m cells, Cloud Optimized GeoTIFF. |
|  | bieprediksjoner_soeroestlandet_20261210_25833\_<band>.qml / .sld | One style per band: viridis from dark purple (lowest) to yellow (highest). The ramp runs between rounded 2nd and 98th percentiles of the forest cells (0 to 10 species for the three richness bands, which share a scale; -2 to 1.5 for `d_cutremove_vs_cut`; -1 to 5 for `d_cutremove_vs_control`). Values outside get the end colours. |

</div>

</div>

<div id="tbl-delivery-fields">

Table 7: Fields in the delivered layer `skjoetselsenheter`. NVE’s own
field names are kept as they are.

<div class="cell-output-display">

| Field | Content |
|:---|:---|
| enhet_id | ID of the management unit. |
| spenn_id | ID of the span (mast to mast). Units in the same span share it. |
| kraftgate_id | ID of the corridor: `P` for a shared corridor of parallel lines, `S` for a single line. |
| lokalID | NVE ID of the line segment (the reference line in a shared corridor). |
| spenningkV | Voltage (kV). |
| spenningsklasse | Voltage class used for the clearing width. |
| rolle | `Enkel ledning` (one line) or `Parallelle ledninger` (lines sharing a corridor). |
| ryddebredde_m | Total clearing width applied (m). |
| eier, eierOrgnr | Owner of the line and its organisation number (NVE). |
| nettnivaa, nveNettniv | Grid level (NVE). |
| ledningsnavn | Name of the line (NVE). |
| antall_ledninger | Number of lines in the corridor. |
| eiere_alle, nveNettniv_alle | Owners and grid levels of all lines in a shared corridor, separated by `;`. |
| areal_m2 | Area of the unit (m²). |
| biearter_hogd_fjernet_median | Median predicted number of bee species after cutting and removing the wood (`BeeSRcutANDremove`). |
| gevinst_fjerning_median | Median predicted gain in bee species from removing the wood, compared with normal cutting (`CutRemoveVsCut`). The basis of the priority. |
| prioritet | Priority for removing the wood, from `gevinst_fjerning_median`: Hoey (1 or more), Middels (0 to 1), Lav (below 0) or Ingen prediksjon (no raster values) (section 4.3). |

</div>

</div>

The scripts are delivered through this GitHub repository, the map
project is the web map, and the report is delivered as a PDF.

### 4.2 Working files

The working files of the management-unit workflow are in
`data/derived/management/delivery/`. All use ETRS89 / UTM zone 33N
(EPSG:25833) and ASCII file and field names.

<div id="tbl-delivery">

Table 8: Delivered files.

<div class="cell-output-display">

| File | Content |
|:---|:---|
| PolliNVE_management_units.gpkg | Layer `management_units`: one polygon per management unit (span × connected piece of forest), with line owner and grid level, mast IDs and positions, and raster statistics. Layer `span_footprints`: the spans before intersection with forest. |
| PolliNVE_management_effects_masked.tif | The five bands of *Predicted management effects*, 50 m cells, kept only where a cell touches a management unit. |
| PolliNVE_corridor_line_lookup.csv | Every NVE line segment: corridor ID, role (single, reference or covered) and applied clearing width. |
| PolliNVE_clearing_width_lookup.csv | Clearing width for each voltage (section 2.4). |
| PolliNVE_review.csv | Spans, masts and units that need checking (<a href="#tbl-review" class="quarto-xref">Table 12</a>). |
| PolliNVE_methods_note.md | Short methods note. |

</div>

</div>

<div id="tbl-unit-fields">

Table 9: Fields in the `management_units` layer.

<div class="cell-output-display">

| Field | Description |
|:---|:---|
| polygon_id | Unique ID of the management unit |
| span_id, corridor_id | Span and corridor the unit belongs to (`P` = shared corridor, `S` = single line) |
| lokalID, kV, kv_class | NVE ID and voltage of the reference (or single) line |
| role | single, or reference line of a shared corridor |
| applied_width_m | Clearing width applied (highest voltage where parallel lines differ) |
| eier, eierOrgnr, line_name | Owner, owner organisation number and name of the reference (or single) line (Kraftlinje) |
| nettnivaa, nveNettniv, grid_level | Grid level of the line as given by NVE (`nettnivaa` is often empty; `nveNettniv` is the code, `grid_level` its label) |
| n_lines, eier_all, nveNettniv_all | Number of lines in the span (more than 1 in shared corridors), and all their owners and grid-level codes |
| mast_from_id, mast_to_id | NVE `lokalID` of the masts at each end of the span (empty if no mast) |
| mast_from_x/y, mast_to_x/y | Original mast positions (EPSG:25833) |
| span_resolved | TRUE if the span has a mast at both ends |
| area_m2 | Area of the unit |
| raster_coverage | Share of the unit covered by raster cells with values |
| <band>\_median, <band>\_p75 | Coverage-weighted median and 75th percentile for each band: control, cut, cut_remove, d_cutremove_vs_cut, d_cutremove_vs_control |
| priority | Management priority from `d_cutremove_vs_cut_median`: Low (\< 0), Medium (0 to \< 1), High (≥ 1) or No raster value (provisional thresholds) |
| n_parts | Number of parts: more than 1 where a small fragment was merged into the unit |

</div>

</div>

<a href="#tbl-mgmt-summary" class="quarto-xref">Table 10</a> gives the
key figures of the run. The overlapping unit pairs are rounding slivers
where neighbouring spans meet (each less than 0.000001 m²), not real
overlaps.

<div id="tbl-mgmt-summary">

Table 10: Key figures of the management-unit workflow.

<div class="cell-output-display">

|  | Value |
|:---|---:|
| Line pieces (vertex to vertex) | 238,404 |
| Parallel piece pairs | 71,176 |
| Shared-corridor groups | 6,717 |
| Line length in shared corridors (km) | 8,178.8 |
| Line length, total (km) | 25,122.1 |
| Centreline shift, median (m) | 1.5 |
| Centreline shift, 95th percentile (m) | 15.1 |
| Masts within 1 km of the AOI | 234,554 |
| Masts used as span ends | 142,766 |
| Spans | 152,637 |
| Spans with a mast at both ends | 141,569 |
| Spans dropped (outside the AOI) | 882 |
| Corridor footprint (daa) | 407,502 |
| Spans with forest | 116,858 |
| Small fragments dropped (\< 100 m2, value \< 1 or missing) | 31,344 |
| Small fragments merged into the nearest unit (\< 100 m2, value \>= 1) | 1,071 |
| Management units | 131,989 |
| Units of high priority | 6,533 |
| Units of medium priority | 46,853 |
| Units of low priority | 74,369 |
| Management unit area (daa) | 234,713 |
| Forest share of footprint (%) | 57.9 |
| Units with no raster values | 4,234 |
| Invalid geometries | 0 |
| Overlapping unit pairs | 32 |

</div>

</div>

<div id="tbl-mgmt-class">

Table 11: Management units by voltage class, with the median over the
units of each unit’s median predicted species richness (control and cut
with dead wood removed) and gain.

<div class="cell-output-display">

| Voltage class | Units | Spans | Area (daa) | Spans with masts at both ends (%) | Control | Cut and remove | Gain |
|:---|---:|---:|---:|---:|---:|---:|---:|
| 10–22 kV | 93,525 | 79,030 | 89,070 | 94.3 | 3.77 | 5.49 | 1.91 |
| 132–300 kV | 12,446 | 6,287 | 73,645 | 63.0 | 3.16 | 4.60 | 1.28 |
| 24–73 kV | 21,280 | 15,368 | 36,021 | 75.4 | 4.85 | 7.05 | 2.36 |
| 420 kV | 4,634 | 2,826 | 35,931 | 98.6 | 3.33 | 3.79 | 0.36 |
| \< 10 kV | 104 | 85 | 46 | 2.9 | 5.88 | 6.19 | 0.46 |

</div>

</div>

<div id="tbl-review">

Table 12: Items listed for review in `PolliNVE_review.csv`.

<div class="cell-output-display">

| Issue                                            |      N |
|:-------------------------------------------------|-------:|
| ambiguous mast match                             | 20,214 |
| span end without mast                            | 11,068 |
| raster covers less than half of the unit         |  6,455 |
| line drawn on top of another line (\< 1 m apart) |  5,628 |
| duplicate mast (another mast within 1 m)         |  3,683 |
| parallel lines with different widths             |  3,486 |
| mast owner differs from line owner               |    659 |
| missing voltage                                  |      1 |

</div>

</div>

### 4.3 Management priority (provisional)

The priority of each unit is set by `d_cutremove_vs_cut_median`: the
median predicted gain in bee species richness from cutting *and*
removing the woody debris, compared with the standard clearing where the
cut material is left on the ground (section 2.3). Below 0 is **low**
priority (removal is not predicted to help), 0 to below 1 is **medium**,
and 1 or more is **high** (at least one more species predicted). Units
smaller than 100 m² were first dropped (value below 1 or missing) or
merged into the nearest unit of the same span (value 1 or more).

<div id="fig-priority-hist">

![](img/fig-priority-hist-1.png)

Figure 9: Distribution of `d_cutremove_vs_cut_median` over the
management units, weighted by unit area (bins of 0.1). The dashed lines
mark the priority thresholds at 0 and 1. Units with no raster value are
not shown.

</div>

<div id="fig-priority-totals">

![](img/fig-priority-totals-1.png)

Figure 10: Number of management units and their area by priority class.

</div>

<div id="fig-priority-groups">

![](img/fig-priority-groups-1.png)

Figure 11: Share of management-unit area in each priority class, by
voltage class and by grid level.

</div>

<div id="fig-priority-owner">

![](img/fig-priority-owner-1.png)

Figure 12: Share of management-unit area in each priority class for the
12 owners with the most unit area (owner of the reference or single
line; the rest are grouped as Other). The total unit area is given on
the right.

</div>

<div id="fig-priority-map">

![](img/fig-priority-map-1.png)

Figure 13: Management units by priority class (one point per unit; high
priority drawn on top). Data: NVE Kraftnett, SR16 (NIBIO), predicted
management effects.

</div>

<a href="#tbl-priority-sens" class="quarto-xref">Table 13</a> shows how
the classes change with other thresholds. A threshold applied to the
75th percentile (`d_cutremove_vs_cut_p75`) instead of the median picks
out units where at least a quarter of the unit is predicted to gain.

<div id="tbl-priority-sens">

Table 13: Share of management-unit area (%) in each priority class for
alternative thresholds. Units with no raster value (1.7 % of the area)
are left out of the shares.

<div class="cell-output-display">

| Rule                               |  Low | Medium | High |
|:-----------------------------------|-----:|-------:|-----:|
| Median: \< 0 / 0–1 / ≥ 1 (current) | 68.1 |   26.6 |  5.3 |
| Median: \< 0 / 0–0.5 / ≥ 0.5       | 68.1 |   14.9 | 17.1 |
| Median: \< -0.5 / -0.5–0.5 / ≥ 0.5 | 52.2 |   30.8 | 17.1 |
| Median: \< 0.5 / 0.5–1 / ≥ 1       | 82.9 |   11.7 |  5.3 |
| 75th percentile: \< 0 / 0–1 / ≥ 1  | 63.9 |   28.2 |  7.9 |

</div>

</div>

## 5. Technical interventions

Clearing forest for powerlines has environmental costs. The clearings
fragment the forest, create long forest edges, expose the remaining
trees to wind, and break the connections between the root systems and
fungal networks of the trees on either side. Once a line is built, its
clearing has to be kept free of tall trees for the safety of the line,
so the operators clear it at regular intervals. This project looks at
that maintenance: how the existing clearings can be managed so that they
give more to wild bees, a group that is declining both globally and in
Norway (IPBES 2016; Norwegian Red List, Artsdatabanken 2021). The field
experiment behind the bee predictions (Sydenham et
al. [2016](https://doi.org/10.1002/ece3.1963),
[2020](https://www.sciencedirect.com/science/article/pii/S0169204619301185))
compared three ways of treating a clearing:

| Treatment | What is done | Role in this project |
|:---|:---|:---|
| **Uncut** | Nothing. The trees and shrubs keep growing. | Reference only. Not an option under a powerline, because the clearing has to be maintained. |
| **Cut** | The trees and shrubs are cut and the cut wood (the biomass) is left lying where it falls. | The standard clearing done today. The baseline that the intervention is compared with. |
| **Cut and remove** | The trees and shrubs are cut as usual, and the cut wood is then removed from the clearing. | **The intervention.** This is the extra step that NVE and the grid owners can add to the clearing they already do. |

**Why removing the cut wood can help bees.** When the cut wood is left
in the clearing, it forms a thick layer of branches and stems that
shades and covers the ground. Most wild bees in Norway nest in bare or
sparsely vegetated soil, and all of them depend on flowers. The debris
covers nest sites and the flowering field layer, and the stems are too
thin to be used by bees that nest in cavities in dead wood. Removing the
cut wood opens up the ground for flowering plants and for ground-nesting
bees, and in the experiment *cut and remove* gave the most bee species
(Sydenham et al. 2016, 2020).

**Why it does not help everywhere.** The experiment (Sydenham et
al. 2016, 2020) showed that removing the cut wood gave the most bee
species where the clearing is dominated by flowering herbs, on
productive soils at low elevation. Where the field layer is dominated by
dwarf shrubs such as heather and bilberry (poor soils, higher
elevation), removing the wood gave little or no gain. Because these
conditions can be predicted from maps, Sydenham et al. (2020) predicted
the effect of each treatment for every 50 m cell in the region (section
2.3).

**What this project identifies.** The question here is not whether
forest should be cleared, nor whether an existing clearing should be
maintained, since it will be cut anyway. The question is: *where does
removing the cut wood give an additional benefit for wild bees, compared
with leaving it on the ground?* The answer for each management unit is
the predicted difference *cut and remove* minus *cut*
(`d_cutremove_vs_cut_median`, from the `CutRemoveVsCut` band). This
difference sets the priority (section 4.3):

- **High priority**: removing the cut wood is predicted to give at least
  one extra bee species.
- **Medium priority**: a small predicted gain (0 to 1 species).
- **Low priority**: no gain predicted. Leaving the cut wood on the
  ground, as today, gives the same or a better result for bees.

The difference *cut and remove* minus *uncut* (`CutRemoveVsUnCut`) is
also in the raster but is not used for the priority, because leaving a
clearing uncut is not an option.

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
- The raster is in WGS 84 / UTM 33N (EPSG:32633). The management units
  are in ETRS89 / UTM 33N (EPSG:25833). The two differ by less than 1 m,
  so the raster was used on its own grid and relabelled, not resampled.

**Management units**

- **Masts are missing for Elvia’s regional lines.** The NVE Mast layer
  has almost no masts for these lines (47, 66 and 132 kV), so their
  spans cannot be cut at masts. They are bounded by the ends of the NVE
  line segments instead and listed for review (`span end without mast`).
- About 10 % of the masts are more than 400 m from any line in
  Kraftlinje. They are probably low-voltage masts, whose lines are not
  in the data, and are not used.
- The masts have no field that links them to a line, and most have no
  name. Matching is by distance (5 m) and owner only.
- The shared centreline is an average of the parallel lines. It is used
  to order the masts and cut the spans. The footprint itself is the
  union of each line’s clearing, so the combined width of parallel lines
  is kept.
- Where corridors cross, the overlap is split by distance to each line,
  not by voltage.
- Forest is the SR16 extent. SR16 is based on laser or image data of a
  given year, so it may lag behind recent clearing or regrowth. No
  forest attributes (tree species, height, site index) are included in
  the units.
- Many units are narrower than one 50 m raster cell, so their statistics
  are mostly based on cells that also cover the surrounding land.
- The priority thresholds (0 and 1 for `d_cutremove_vs_cut_median`) are
  provisional. The value is a median over 50 m cells, many of which
  extend beyond the corridor.
- Units under 100 m² were dropped when their value was below 1 or
  missing. Where the value was 1 or more, they were merged into the
  nearest unit of the same span (or, for very short spans with no larger
  unit, into a touching unit of a neighbouring span on the same line
  where possible), whose value was then recalculated, so the fragment’s
  own high value may be diluted.

## 9. Licence and citation

The code, documentation and figures in this repository are © 2026 Norsk
institutt for naturforskning (NINA) and Norges vassdrags- og
energidirektorat (NVE), who commissioned the work. They are licensed
under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/)
(see [`LICENSE`](LICENSE)): they may be shared and adapted for
non-commercial purposes, with credit. Commercial use is not allowed.
Third-party data (NVE Kraftnett, NIBIO SR16, Kartverket and
OpenStreetMap map tiles) keep their own licences.

If you use this work, please cite both the analysis and the bee
prediction models it is built on:

- Nowell, M.S. & Sydenham, M.A.K. 2026. Tilgjengeliggjøring og
  dokumentering av kartlag for villbie-vennlig skjøtsel i kraftgater på
  Sørøstlandet. NINA Prosjektnotat 819. Norsk institutt for
  naturforskning (NINA). Code: <https://github.com/NINAnor/PolliNVE>
- Sydenham, M.A.K., Moe, S.R. & Eldegard, K. 2020. When context matters:
  Spatial prediction models of environmental conditions can identify
  target areas for wild bee habitat management interventions. *Landscape
  and Urban Planning* 193: 103673.
  <https://doi.org/10.1016/j.landurbplan.2019.103673>

GitHub’s “Cite this repository” button gives the same references from
[`CITATION.cff`](CITATION.cff).
