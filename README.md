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
(<a href="#fig-imagery" class="quarto-xref">Figure 2</a>). At visually
inspected locations, we measured the width of the visible clearing from
edge to edge, perpendicular to the line. The widths were grouped by
voltage (`spenningkV`), and each was halved to give the buffer distance
on either side of the centreline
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
- 73 kV is treated as **its own class**, with 10 m per side. It was
  measured together with 24 kV, but it is unclear why it would be
  narrower than 66 kV.
- Some voltages had not been measured. They were assigned as follows:
  - 10 kV and 22.798 kV join the 10–22 kV class.
  - 55 and 60 kV get 15 m per side.
  - 145 kV is treated like 132 kV.
- The one segment with no voltage is excluded.

<a href="#tbl-widths" class="quarto-xref">Table 4</a> shows the
resulting classes.

<div id="tbl-widths">

Table 4: Voltage classes and buffer distances used for the clearings.

<div class="cell-output-display">

| Voltage class | kV values (spenningkV) | Buffer per side (m) | Total width (m) |
|:---|:---|---:|---:|
| \< 10 kV | 5, 6, 6.6, 8.7, 9.5 | 2.5 | 5 |
| 10–22 kV | 10, 11, 12, 17, 18, 20, 21, 22, 22.798 | 7.5 | 15 |
| 24 kV | 24 | 10.0 | 20 |
| 73 kV | 73 | 10.0 | 20 |
| 45–60 kV | 45, 47, 50, 55, 60 | 15.0 | 30 |
| 66–300 kV | 66, 132, 145, 300 | 15.0 | 30 |
| 420 kV | 420 | 20.0 | 40 |

</div>

</div>

### 2.5 Line length and clearing area

Within the study area, the powerline clearings cover **422,020 daa**
(dekar; 1 daa = 1,000 m²). That is 0.70 % of the AOI, from 24,179 km of
line (<a href="#fig-class" class="quarto-xref">Figure 4</a>).

<div id="fig-class">

![](img/fig-class-1.png)

Figure 4: Line length and clearing area in the study area, by voltage
class (buffer per side in brackets).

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
igraph, ggplot2 and Quarto). To rerun everything:

``` bash
pixi run analysis   # code/1_prepare_lines.R, code/2_clean_fragments.R, code/3_corridors.R
pixi run render     # this report -> README.md and PolliNVE.html
```

### 3.1 Select the powerlines in the study area

Every segment that intersects the AOI is kept. Line lengths in the study
area come from a copy of the segments clipped to the AOI. Only segments
that cross the boundary need to be cut, which keeps this step fast.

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

### 3.2 Remove small disconnected fragments

The data contain small stubs that are not connected to any other line.
For example, three segments of about 5 m are stacked on the same spot,
about 115 m from the nearest line.

Segments that lie within 1 m of each other are treated as connected, and
the connected groups are found with a graph (igraph). A group is removed
if its **total** length is under 50 m.

Being disconnected is not enough on its own to remove a group. The
network splits into 2,995 separate groups, because overhead lines stop
wherever the line goes underground, and underground cables are not in
this layer. A 50 m cutoff is shorter than one span between poles, so
only pieces too short to be a real line are removed: 76 segments in 50
groups, 1,270 m in total
(<a href="#tbl-fragments" class="quarto-xref">Table 5</a>).

``` r
snap_tol      <- 1    # m: segments closer than this are treated as connected
min_group_len <- 50   # m: isolated groups shorter than this are removed
```

``` r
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
```

<div id="tbl-fragments">

Table 5: How much would be removed with different cutoffs for the
minimum group length (snap tolerance 1 m). 50 m is used.

<div class="cell-output-display">

| Cutoff (m) | Groups removed | Segments removed | Length removed (km) |
|-----------:|---------------:|-----------------:|--------------------:|
|         25 |             24 |               27 |                0.23 |
|         50 |             50 |               76 |                1.27 |
|        100 |            123 |              155 |                6.69 |
|        250 |            438 |              577 |               63.89 |

</div>

</div>

### 3.3 Buffer, clip and dissolve the clearings

Each segment is buffered by the half-width of its voltage class
(<a href="#tbl-widths" class="quarto-xref">Table 4</a>), with round caps
and joins. The buffers are made **before** clipping to the AOI, so
corridors at the boundary are cut correctly. Overlapping corridors are
dissolved, so that ground is only counted once. Where classes overlap,
the area goes to the **highest-voltage** class.

``` r
aoi        <- st_read(path_aoi, quiet = TRUE)
aoi_line   <- st_cast(st_geometry(aoi), "MULTILINESTRING")
lines      <- readRDS(file.path(dir_derived, "lines_clean.rds")) |>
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

Dissolving removed 125,268 daa. That is 22.9 % of the area you would get
by adding up the buffers of all segments
(<a href="#tbl-corridor-class" class="quarto-xref">Table 6</a>). The
overlap is largest for the 45–60 kV and 66–300 kV lines, which often
share a corridor with each other or with a higher-voltage line.

<div id="tbl-corridor-class">

Table 6: Line length and clearing area by voltage class. “Summed
buffers” adds up the buffer of every segment; “Clearing area” is the
dissolved area, with overlaps counted once.

<div class="cell-output-display">

| Voltage class | Buffer per side (m) | Line length (km) | Summed buffers (daa) | Clearing area (daa) | Overlap removed (%) |
|:---|---:|---:|---:|---:|---:|
| \< 10 kV | 2.5 | 20 | 101 | 68 | 31.9 |
| 10–22 kV | 7.5 | 12,282 | 191,237 | 175,779 | 8.1 |
| 24 kV | 10.0 | 1,787 | 39,884 | 34,503 | 13.5 |
| 73 kV | 10.0 | 62 | 1,234 | 961 | 22.1 |
| 45–60 kV | 15.0 | 1,681 | 50,723 | 23,517 | 53.6 |
| 66–300 kV | 15.0 | 7,018 | 211,081 | 139,968 | 33.7 |
| 420 kV | 20.0 | 1,329 | 53,028 | 47,223 | 10.9 |

</div>

</div>

### 3.4 Attribute the clearing area to owner, grid level, kV and year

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
`data/derived/kraftlinje_corridors.gpkg`. The cleaned lines are in
`data/derived/kraftlinje_aoi_clean.shp`, and the removed fragments are
in `kraftlinje_aoi_removed_fragments.shp` so they can be checked.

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
- 76 small isolated fragments were removed (section 3.2). The removed
  pieces are saved so they can be checked.

**Clearing widths**

- The widths come from a limited number of visually inspected locations
  on Google imagery. The images date from different years, and clearings
  may have been cut or grown back since.
- The **upper** value of each measured range is used, so the clearing
  area is an upper estimate.
- 73 kV and the voltages that were not measured (10, 55, 60 and 145 kV)
  need to be checked against imagery.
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
