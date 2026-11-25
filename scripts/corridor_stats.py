"""Powerline clearing (corridor) area: buffers, overlap resolution, stats, figures.

Input : kraftlinje_aoi_clean.shp (from clean_fragments.py), aoi.shp
Buffer per side (from field measurements on satellite imagery, upper value of range):
    < 10 kV            2.5 m
    10-22 kV (incl. 22.798)  7.5 m
    24 kV             10 m
    73 kV             10 m   (own class)
    45-60 kV          15 m   (55 & 60 kV assigned here)
    66-300 kV         15 m   (66, 132, 145, 300)
    420 kV            20 m
Overlapping corridors are dissolved; the overlap goes to the highest-voltage class.
Buffers use round caps/joins and are clipped to the AOI.

Requires: geopandas, pyarrow, matplotlib
Writes: kraftlinje_corridors.gpkg, pictures/corridor_*.png, pictures/corridor_*.csv
"""
import shutil
import tempfile
from pathlib import Path

import geopandas as gpd
import matplotlib.pyplot as plt
import matplotlib.ticker as mtick
import numpy as np
import pandas as pd
import shapely

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "pictures"
GPKG = ROOT / "kraftlinje_corridors.gpkg"

# ---- style --------------------------------------------------------------
SURFACE, INK, INK2, GRID = "#fcfcfb", "#0b0b0b", "#52514e", "#e4e3df"
BLUE = "#2a78d6"
plt.rcParams.update({
    "figure.facecolor": SURFACE, "axes.facecolor": SURFACE, "savefig.facecolor": SURFACE,
    "axes.edgecolor": GRID, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
    "text.color": INK, "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8,
    "axes.spines.top": False, "axes.spines.right": False, "axes.axisbelow": True,
    "font.size": 10, "axes.titlesize": 12, "axes.titleweight": "bold", "axes.titlelocation": "left",
})


def save(fig, name):
    fig.savefig(OUT / name, dpi=200, bbox_inches="tight")
    plt.close(fig)
    print("saved", OUT / name)


# ---- classes ------------------------------------------------------------
# display order = narrowest -> widest; PRIORITY = which class wins an overlap
CLASSES = ["< 10 kV", "10–22 kV", "24 kV", "73 kV", "45–60 kV", "66–300 kV", "420 kV"]
HALF_W = {"< 10 kV": 2.5, "10–22 kV": 7.5, "24 kV": 10, "73 kV": 10,
          "45–60 kV": 15, "66–300 kV": 15, "420 kV": 20}
PRIORITY = ["420 kV", "66–300 kV", "73 kV", "45–60 kV", "24 kV", "10–22 kV", "< 10 kV"]
RAMP = dict(zip(CLASSES, ["#86b6ef", "#6da7ec", "#3987e5", "#2a78d6",
                          "#1c5cab", "#104281", "#0d366b"]))


def kv_class(kv):
    if pd.isna(kv):
        return None
    if kv < 10:
        return "< 10 kV"
    if kv < 23:
        return "10–22 kV"
    if kv == 24:
        return "24 kV"
    if kv == 73:
        return "73 kV"
    if 45 <= kv <= 60:
        return "45–60 kV"
    if 66 <= kv <= 300:
        return "66–300 kV"
    if kv == 420:
        return "420 kV"
    raise ValueError(f"unassigned voltage {kv}")


LEVELS = {1: "Sentralnett", 2: "Regionalnett", 3: "Distribusjonsnett",
          5: "Produksjonsnett", 7: "Jernbanenett", 0: "Unspecified"}

# ---- build buffers ------------------------------------------------------
aoi = gpd.read_file(ROOT / "aoi.shp")
aoi_geom = aoi.union_all()
aoi_km2 = aoi_geom.area / 1e6

lines = gpd.read_file(ROOT / "kraftlinje_aoi_clean.shp").to_crs(aoi.crs)
lines["kv_class"] = lines["spenningkV"].map(kv_class)
n_null = lines["kv_class"].isna().sum()
lines = lines.dropna(subset=["kv_class"]).copy()
lines["level"] = lines["nveNettniv"].map(LEVELS).fillna("Unspecified")
lines["half_w"] = lines["kv_class"].map(HALF_W)
lines["geometry"] = shapely.force_2d(lines.geometry.values)

buf = lines[["kv_class", "level", "eier", "half_w", "geometry"]].copy()
buf["geometry"] = buf.geometry.buffer(buf["half_w"], quad_segs=4)
buf = gpd.clip(buf, aoi_geom)
buf = buf[~buf.is_empty]
buf["nominal_m2"] = buf.area   # per-segment area before dissolving
lines_in = gpd.clip(lines, aoi_geom)
lines_in["len_km"] = lines_in.length / 1000
print(f"{len(buf):,} segment buffers ({n_null} segment without voltage dropped)")

# ---- dissolve + resolve overlaps (highest kV wins) ----------------------
# Groups are dissolved by class/level/owner, then each group is cut by
# everything already claimed by a higher-priority group.
key = ["kv_class", "level", "eier"]
grp = buf.dissolve(by=key, as_index=False)[key + ["geometry"]]
own_len = lines_in.groupby("eier")["len_km"].sum()
grp["prio"] = grp["kv_class"].map(PRIORITY.index)
grp["own_rank"] = -grp["eier"].map(own_len).fillna(0)
grp = grp.sort_values(["prio", "own_rank"]).reset_index(drop=True)

claimed, out_geoms = None, []
for g_ in grp.geometry:
    piece = g_ if claimed is None else g_.difference(claimed)
    out_geoms.append(piece)
    claimed = g_ if claimed is None else shapely.union(claimed, g_)
grp["geometry"] = out_geoms
res = grp[~grp.is_empty].drop(columns=["prio", "own_rank"]).set_crs(aoi.crs)
res["area_m2"] = res.area
total_m2 = res["area_m2"].sum()
print(f"Dissolved clearing area: {total_m2 / 1e6:,.2f} km² "
      f"({100 * total_m2 / 1e6 / aoi_km2:.3f}% of AOI {aoi_km2:,.0f} km²)")

# ---- tables -------------------------------------------------------------
by_class = pd.DataFrame({
    "line_km": lines_in.groupby("kv_class")["len_km"].sum(),
    "buffer_per_side_m": pd.Series(HALF_W),
    "nominal_area_ha": buf.groupby("kv_class")["nominal_m2"].sum() / 1e4,
    "area_ha": res.groupby("kv_class")["area_m2"].sum() / 1e4,
}).reindex(CLASSES)
by_class["overlap_removed_ha"] = by_class["nominal_area_ha"] - by_class["area_ha"]
by_class["share_of_area_pct"] = 100 * by_class["area_ha"] / by_class["area_ha"].sum()
by_class["share_of_length_pct"] = 100 * by_class["line_km"] / by_class["line_km"].sum()
by_class["ha_per_km"] = by_class["area_ha"] / by_class["line_km"]
by_class.loc["Total"] = by_class.sum(numeric_only=True)
by_class.loc["Total", ["buffer_per_side_m"]] = np.nan
by_class.loc["Total", "ha_per_km"] = by_class.loc["Total", "area_ha"] / by_class.loc["Total", "line_km"]
by_class.round(2).to_csv(OUT / "corridor_area_by_voltage_class.csv")
print(by_class.round(1).to_string())

by_level = res.groupby("level")["area_m2"].sum().div(1e4).rename("area_ha").to_frame()
by_level["line_km"] = lines_in.groupby("level")["len_km"].sum()
by_level["share_of_area_pct"] = 100 * by_level["area_ha"] / by_level["area_ha"].sum()
by_level.sort_values("area_ha", ascending=False).round(2).to_csv(OUT / "corridor_area_by_grid_level.csv")

by_owner = res.groupby("eier")["area_m2"].sum().div(1e4).rename("area_ha").to_frame()
by_owner["line_km"] = own_len
by_owner["share_of_area_pct"] = 100 * by_owner["area_ha"] / by_owner["area_ha"].sum()
by_owner.sort_values("area_ha", ascending=False).round(2).to_csv(OUT / "corridor_area_by_owner.csv")

# contiguous clearing patches (all classes merged)
union = shapely.union_all(res.geometry.values)
patches = gpd.GeoDataFrame(geometry=list(getattr(union, "geoms", [union])), crs=aoi.crs)
patches["area_ha"] = patches.area / 1e4
pq = patches["area_ha"].describe(percentiles=[.1, .25, .5, .75, .9])
pq.round(3).to_csv(OUT / "corridor_patch_size_stats.csv")
print(f"\n{len(patches):,} contiguous clearing patches\n{pq.round(2).to_string()}")

# ---- save layers --------------------------------------------------------
by_class_geom = res.dissolve(by="kv_class", as_index=False)[["kv_class", "geometry"]]
by_class_geom["half_w_m"] = by_class_geom["kv_class"].map(HALF_W)
by_class_geom["area_ha"] = by_class_geom.area / 1e4
# GeoPackage (SQLite) can't lock files on the network drive: write locally, then copy
with tempfile.TemporaryDirectory() as tmp:
    tmp_gpkg = Path(tmp) / GPKG.name
    by_class_geom.to_file(tmp_gpkg, layer="corridors_by_class", driver="GPKG")
    res.to_file(tmp_gpkg, layer="corridors_by_class_level_owner", driver="GPKG")
    patches.to_file(tmp_gpkg, layer="corridor_patches", driver="GPKG")
    shutil.copyfile(tmp_gpkg, GPKG)
print("saved", GPKG)

# ---- figures ------------------------------------------------------------
bc = by_class.loc[CLASSES]
cols = [RAMP[c] for c in CLASSES]
ylab = [f"{c}  ({HALF_W[c]:g} m/side)" for c in CLASSES]
y = np.arange(len(CLASSES))

# 1. area by class + share of length vs share of area
fig, axes = plt.subplots(1, 2, figsize=(12, 4.3), sharey=True,
                         gridspec_kw={"width_ratios": [1.1, 1]})
ax = axes[0]
ax.barh(y, bc["area_ha"], color=cols, height=0.7, edgecolor=SURFACE, linewidth=2)
for yi, v in zip(y, bc["area_ha"]):
    ax.text(v, yi, f"  {v:,.0f} ha", va="center", fontsize=9, color=INK2)
ax.set_xlim(0, bc["area_ha"].max() * 1.25)
ax.set_title("Clearing area (ha)")
ax.xaxis.set_major_locator(mtick.MaxNLocator(4))
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
ax.set_yticks(y, ylab)
ax.invert_yaxis()
ax = axes[1]
h = 0.36
ax.barh(y - h / 2, bc["share_of_length_pct"], height=h, color=GRID, edgecolor=INK2,
        linewidth=0.6, label="Share of line length")
ax.barh(y + h / 2, bc["share_of_area_pct"], height=h, color=cols, edgecolor=SURFACE,
        linewidth=1, label="Share of clearing area")
for yi, (l_, a_) in enumerate(zip(bc["share_of_length_pct"], bc["share_of_area_pct"])):
    ax.text(l_, yi - h / 2, f" {l_:.1f}%", va="center", fontsize=8, color=INK2)
    ax.text(a_, yi + h / 2, f" {a_:.1f}%", va="center", fontsize=8, color=INK)
ax.xaxis.set_major_formatter(mtick.PercentFormatter(decimals=0))
ax.set_xlim(0, max(bc["share_of_length_pct"].max(), bc["share_of_area_pct"].max()) * 1.18)
ax.set_title("Share of length vs share of area")
ax.legend(frameon=False, loc="lower right", fontsize=9)
for a in axes:
    a.grid(axis="y", visible=False)
fig.suptitle(f"Powerline clearings in the AOI: {total_m2 / 1e4:,.0f} ha "
             f"({100 * total_m2 / 1e6 / aoi_km2:.2f}% of the AOI)",
             x=0.01, ha="left", fontweight="bold", fontsize=13, y=1.03)
save(fig, "corridor_01_area_by_voltage_class.png")

# 2. nominal vs dissolved (overlap) per class
fig, ax = plt.subplots(figsize=(9, 4.2))
ax.barh(y, bc["nominal_area_ha"], color=GRID, height=0.7, edgecolor=INK2, linewidth=0.6,
        label="Sum of individual buffers")
ax.barh(y, bc["area_ha"], color=cols, height=0.7, edgecolor=SURFACE, linewidth=1,
        label="After dissolving overlaps")
for yi, (n_, a_) in enumerate(zip(bc["nominal_area_ha"], bc["area_ha"])):
    ax.text(n_, yi, f"  −{100 * (1 - a_ / n_):.0f}%", va="center", fontsize=9, color=INK2)
ax.set_yticks(y, ylab)
ax.invert_yaxis()
ax.set_xlim(0, bc["nominal_area_ha"].max() * 1.15)
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
ax.set_xlabel("Area (ha)")
tot = by_class.loc["Total"]
ax.set_title(f"Overlap removed by dissolving: {tot.overlap_removed_ha:,.0f} ha "
             f"({100 * tot.overlap_removed_ha / tot.nominal_area_ha:.1f}% of summed buffers)")
ax.legend(frameon=False, loc="lower right", fontsize=9)
ax.grid(axis="y", visible=False)
save(fig, "corridor_02_overlap_by_voltage_class.png")

# 3. area by grid level
lv = by_level.sort_values("area_ha")
fig, ax = plt.subplots(figsize=(9, 3.5))
ax.barh(lv.index, lv["area_ha"], color=BLUE, height=0.65, edgecolor=SURFACE, linewidth=2)
for i, (v, s) in enumerate(zip(lv["area_ha"], lv["share_of_area_pct"])):
    ax.text(v, i, f"  {v:,.0f} ha  ({s:.1f}%)", va="center", fontsize=9, color=INK2)
ax.set_xlim(0, lv["area_ha"].max() * 1.3)
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
ax.set_xlabel("Clearing area (ha)")
ax.set_title("Clearing area by grid level")
ax.grid(axis="y", visible=False)
save(fig, "corridor_03_area_by_grid_level.png")

# 4. area by owner
ow = by_owner["area_ha"].sort_values(ascending=False)
top = ow.head(12)
if len(ow) > 12:
    top = pd.concat([top, pd.Series({f"Other ({len(ow) - 12} owners)": ow.iloc[12:].sum()})])
top = top[::-1]
fig, ax = plt.subplots(figsize=(9, 5))
ax.barh(top.index, top.values, height=0.65, edgecolor=SURFACE, linewidth=2,
        color=[INK2 if i.startswith("Other") else BLUE for i in top.index])
for i, v in enumerate(top.values):
    ax.text(v, i, f"  {v:,.0f} ha", va="center", fontsize=9, color=INK2)
ax.set_xlim(0, top.max() * 1.2)
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
ax.set_xlabel("Clearing area (ha)")
ax.set_title(f"Clearing area by owner (top 12 of {len(ow)})")
ax.grid(axis="y", visible=False)
save(fig, "corridor_04_area_by_owner.png")

# 5. patch size distribution
fig, ax = plt.subplots(figsize=(9, 4))
pb = np.logspace(np.log10(patches.area_ha.min()), np.log10(patches.area_ha.max()), 50)
ax.hist(patches["area_ha"], bins=pb, color=BLUE, edgecolor=SURFACE, linewidth=1)
ax.set_xscale("log")
ax.xaxis.set_major_formatter(mtick.FuncFormatter(lambda v, _: f"{v:,.0f}" if v >= 1 else f"{v:g}"))
med = patches["area_ha"].median()
ax.axvline(med, color=INK, lw=1, ls="--")
ax.text(med, ax.get_ylim()[1] * 0.95, f"  median {med:.2f} ha", fontsize=9, va="top")
big = patches["area_ha"].max()
ax.set_xlabel("Patch area (ha, log scale)")
ax.set_ylabel("Number of patches")
ax.set_title(f"Size of contiguous clearing patches (n = {len(patches):,}; "
             f"largest {big:,.0f} ha = {100 * big / patches.area_ha.sum():.0f}% of all clearing)")
ax.grid(axis="x", visible=False)
save(fig, "corridor_05_patch_size_distribution.png")

# 6. map: % of each 5 km cell covered by clearings + zoomed detail
CELL = 5000
xmin, ymin, xmax, ymax = aoi_geom.bounds
xs = np.arange(np.floor(xmin / CELL) * CELL, xmax, CELL)
ys = np.arange(np.floor(ymin / CELL) * CELL, ymax, CELL)
cells = gpd.GeoDataFrame(geometry=[shapely.box(x, y_, x + CELL, y_ + CELL) for x in xs for y_ in ys],
                         crs=aoi.crs)
cells = cells[cells.intersects(aoi_geom)].reset_index(drop=True)
cells["cell_m2"] = cells.intersection(aoi_geom).area
inter = gpd.overlay(cells.reset_index(), patches[["geometry"]], how="intersection",
                    keep_geom_type=True)
cells["clear_m2"] = inter.assign(a=inter.area).groupby("index")["a"].sum()
cells["clear_m2"] = cells["clear_m2"].fillna(0)
cells["pct"] = 100 * cells["clear_m2"] / cells["cell_m2"]
cells[["cell_m2", "clear_m2", "pct"]].describe().round(3).to_csv(OUT / "corridor_5km_cell_cover_stats.csv")

fig, (ax, ax2) = plt.subplots(1, 2, figsize=(14, 8), gridspec_kw={"width_ratios": [1.15, 1]})
cells_in = cells.copy()
cells_in["geometry"] = cells_in.intersection(aoi_geom)
cells_in.plot(ax=ax, column="pct", cmap="Blues", linewidth=0, legend=True,
           legend_kwds={"label": "% of cell that is powerline clearing", "shrink": 0.6})
aoi.boundary.plot(ax=ax, color=INK2, linewidth=0.8)
ax.set_axis_off()
ax.set_title(f"Clearing cover per {CELL // 1000} km cell")
# detail window: the 2 x 2 km window (inside the AOI) where most voltage classes meet
W = 2000
wx = np.arange(xmin, xmax - W, W / 2)
wy = np.arange(ymin, ymax - W, W / 2)
wins = shapely.box(*[a.ravel() for a in np.meshgrid(wx, wy)],
                   *[a.ravel() + W for a in np.meshgrid(wx, wy)])
wins = wins[shapely.contains(aoi_geom, wins)]
wi, bi = buf.sindex.query(wins, predicate="intersects")
score = (pd.DataFrame({"w": wi, "cl": buf["kv_class"].values[bi], "a": buf["nominal_m2"].values[bi]})
         .groupby("w").agg(ncl=("cl", "nunique"), a=("a", "sum"))
         .sort_values(["ncl", "a"], ascending=False))
win = wins[score.index[0]]
ax.plot(*win.exterior.xy, color="#e34948", lw=1.5)
sub = gpd.clip(res, win)
for cl in CLASSES:
    s = sub[sub.kv_class == cl]
    if len(s):
        s.plot(ax=ax2, color=RAMP[cl], linewidth=0, label=f"{cl} ({HALF_W[cl]:g} m/side)")
gpd.clip(lines_in, win).plot(ax=ax2, color=INK, linewidth=0.3)
ax2.set_xlim(win.bounds[0], win.bounds[2])
ax2.set_ylim(win.bounds[1], win.bounds[3])
ax2.set_aspect("equal")
ax2.set_xticks([]); ax2.set_yticks([])
ax2.set_xlabel(""); ax2.set_ylabel("")
for s_ in ax2.spines.values():
    s_.set_visible(True); s_.set_color("#e34948"); s_.set_linewidth(1.5)
ax2.grid(False)
handles = [plt.Rectangle((0, 0), 1, 1, color=RAMP[cl]) for cl in CLASSES if (sub.kv_class == cl).any()]
labs = [f"{cl} ({HALF_W[cl]:g} m/side)" for cl in CLASSES if (sub.kv_class == cl).any()]
ax2.legend(handles, labs, frameon=True, framealpha=0.9, loc="upper left", fontsize=8)
ax2.set_title("Detail: 2 × 2 km (red box), buffers by voltage class")
save(fig, "corridor_06_cover_map_and_detail.png")
