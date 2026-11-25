"""Descriptive figures for NVE overhead powerlines (kraftlinje_aoi.parquet).

Requires: geopandas, pyarrow, matplotlib
Writes PNGs + a summary CSV to ./pictures
"""
from pathlib import Path

import geopandas as gpd
import matplotlib.pyplot as plt
import matplotlib.ticker as mtick
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "pictures"
OUT.mkdir(exist_ok=True)

# ---- style --------------------------------------------------------------
SURFACE, INK, INK2, GRID = "#fcfcfb", "#0b0b0b", "#52514e", "#e4e3df"
BLUE = "#2a78d6"
# ordinal blue ramp (steps 250..700) - low -> high voltage
RAMP = ["#86b6ef", "#5598e7", "#2a78d6", "#1c5cab", "#104281", "#0d366b"]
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


# ---- data ---------------------------------------------------------------
g = gpd.read_parquet(ROOT / "kraftlinje_aoi.parquet")
g["kV"] = pd.to_numeric(g["spenningkV"].astype(str), errors="coerce")
g["len_m"] = g.geometry.length  # EPSG:25832, metres (2D)
g["len_km"] = g["len_m"] / 1000

bins = [0, 15, 24.5, 75, 150, 350, 1000]
labels = ["≤ 12 kV", "17–24 kV", "45–73 kV", "132–145 kV", "300 kV", "420 kV"]
g["kV_class"] = pd.cut(g["kV"], bins=bins, labels=labels)

level_map = {1: "Sentralnett (transmission)", 2: "Regionalnett", 3: "Distribusjonsnett",
             5: "Produksjonsnett", 7: "Jernbanenett", 0: "Unspecified"}
g["level"] = g["nveNettniv"].map(level_map).fillna("Unspecified")

# ---- summary table ------------------------------------------------------
def summarise(df, by):
    s = df.groupby(by, observed=True)["len_m"].agg(
        n_segments="count", total_km=lambda x: x.sum() / 1000, mean_m="mean",
        median_m="median", p10_m=lambda x: x.quantile(.1), p90_m=lambda x: x.quantile(.9),
        max_m="max")
    s["share_of_length_pct"] = 100 * s["total_km"] / s["total_km"].sum()
    return s.round(2)

tab_class = summarise(g, "kV_class")
tab_kv = summarise(g, "kV")
tab_class.to_csv(OUT / "summary_by_voltage_class.csv")
tab_kv.to_csv(OUT / "summary_by_voltage_kV.csv")
print(tab_class.to_string())
print(f"\nTotal: {len(g):,} segments, {g.len_km.sum():,.0f} km")

# ---- 1. total length + segment count by voltage class -------------------
def fig_length_count_by_class(df, file_sfx="", title_sfx=""):
    tc = summarise(df, "kV_class")
    fig, axes = plt.subplots(1, 2, figsize=(11, 4), sharey=True)
    y = np.arange(len(tc))
    for ax, col, title, fmt in [
        (axes[0], "total_km", "Total line length (km)", "{:,.0f} km"),
        (axes[1], "n_segments", "Number of segments", "{:,.0f}"),
    ]:
        vals = tc[col].values
        ax.barh(y, vals, color=RAMP, height=0.7, edgecolor=SURFACE, linewidth=2)
        for yi, v in zip(y, vals):
            ax.text(v, yi, "  " + fmt.format(v), va="center", fontsize=9, color=INK2)
        ax.set_title(title)
        ax.set_xlim(0, vals.max() * 1.22)
        ax.grid(axis="y", visible=False)
        ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
    axes[0].set_yticks(y, tc.index)
    axes[0].invert_yaxis()
    fig.suptitle(f"Overhead powerlines in the AOI by voltage class{title_sfx}", x=0.01, ha="left",
                 fontweight="bold", fontsize=13, y=1.03)
    save(fig, f"01_length_and_count_by_voltage_class{file_sfx}.png")

fig_length_count_by_class(g)

# ---- 2. total length by individual kV value -----------------------------
kv = tab_kv.sort_index()
fig, ax = plt.subplots(figsize=(11, 4))
x = np.arange(len(kv))
ax.bar(x, kv["total_km"], color=BLUE, width=0.75, edgecolor=SURFACE, linewidth=2)
ax.set_xticks(x, [f"{v:g}" for v in kv.index], rotation=45, ha="right")
ax.set_yscale("log")
ax.yaxis.set_major_formatter(mtick.FuncFormatter(lambda v, _: f"{v:,.0f}" if v >= 1 else f"{v:g}"))
ax.set_xlabel("Voltage (spenningkV)")
ax.set_ylabel("Total length (km, log scale)")
ax.set_title("Total line length per recorded voltage")
ax.grid(axis="x", visible=False)
save(fig, "02_length_by_kV_value.png")

# ---- 3. segment length distribution (all) -------------------------------
fig, ax = plt.subplots(figsize=(9, 4))
lb = np.logspace(np.log10(max(g.len_m.min(), 0.01)), np.log10(g.len_m.max()), 60)
ax.hist(g["len_m"], bins=lb, color=BLUE, edgecolor=SURFACE, linewidth=1)
ax.set_xscale("log")
ax.xaxis.set_major_formatter(mtick.FuncFormatter(lambda v, _: f"{v:,.0f}" if v >= 1 else f"{v:g}"))
for q, lab in [(0.5, "median")]:
    v = g.len_m.quantile(q)
    ax.axvline(v, color=INK, lw=1, ls="--")
    ax.text(v, ax.get_ylim()[1] * 0.95, f"  {lab} {v:,.0f} m", color=INK, fontsize=9, va="top")
ax.set_xlabel("Segment length (m, log scale)")
ax.set_ylabel("Number of segments")
ax.set_title(f"Segment length distribution (n = {len(g):,})")
ax.grid(axis="x", visible=False)
save(fig, "03_segment_length_histogram.png")

# ---- 4. segment length by voltage class (box plot) ----------------------
def fig_seglength_by_class(df, file_sfx="", title_sfx=""):
    fig, ax = plt.subplots(figsize=(9, 4.5))
    data = [df.loc[df.kV_class == c, "len_m"].values for c in labels]
    bp = ax.boxplot(data, orientation="horizontal", tick_labels=labels, patch_artist=True, widths=0.6,
                    flierprops=dict(marker="o", markersize=2, markerfacecolor=INK2,
                                    markeredgecolor="none", alpha=0.3),
                    medianprops=dict(color=INK, linewidth=1.5),
                    whiskerprops=dict(color=INK2), capprops=dict(color=INK2))
    for patch, c in zip(bp["boxes"], RAMP):
        patch.set(facecolor=c, edgecolor=INK2, linewidth=0.8)
    for i, d in enumerate(data, start=1):
        ax.text(d.max() * 1.6, i,
                f"n={len(d):,}  median={np.median(d):,.0f} m", va="center", fontsize=8.5, color=INK2)
    ax.set_xscale("log")
    ax.set_xlim(right=df.len_m.max() * 60)
    ax.xaxis.set_major_formatter(mtick.FuncFormatter(lambda v, _: f"{v:,.0f}" if v >= 1 else f"{v:g}"))
    ax.invert_yaxis()
    ax.set_xlabel("Segment length (m, log scale)")
    ax.set_title(f"Segment length by voltage class{title_sfx}")
    ax.grid(axis="y", visible=False)
    save(fig, f"04_segment_length_by_voltage_class_boxplot{file_sfx}.png")

fig_seglength_by_class(g)

# ---- 5. cumulative share of total length vs segment length --------------
fig, ax = plt.subplots(figsize=(9, 4))
s = np.sort(g.len_m.values)
ax.plot(s, np.cumsum(s) / s.sum() * 100, color=BLUE, lw=2, label="Share of total length")
ax.plot(s, np.arange(1, len(s) + 1) / len(s) * 100, color=INK2, lw=2, ls="--",
        label="Share of segments")
ax.set_xscale("log")
ax.xaxis.set_major_formatter(mtick.FuncFormatter(lambda v, _: f"{v:,.0f}" if v >= 1 else f"{v:g}"))
ax.yaxis.set_major_formatter(mtick.PercentFormatter())
ax.set_xlabel("Segment length (m, log scale)")
ax.set_ylabel("Cumulative %")
ax.set_title("Many short segments, but long segments hold most of the length")
ax.legend(frameon=False, loc="upper left")
save(fig, "05_cumulative_length_vs_segment_length.png")

# ---- 6. length by grid level --------------------------------------------
def fig_grid_level_and_owner(df, file_sfx="", title_sfx=""):
    lv = df.groupby("level")["len_km"].agg(["sum", "count"]).sort_values("sum")
    fig, ax = plt.subplots(figsize=(9, 3.5))
    ax.barh(lv.index, lv["sum"], color=BLUE, height=0.65, edgecolor=SURFACE, linewidth=2)
    for i, (v, n) in enumerate(zip(lv["sum"], lv["count"])):
        ax.text(v, i, f"  {v:,.0f} km  ({n:,} segments)", va="center", fontsize=9, color=INK2)
    ax.set_xlim(0, lv["sum"].max() * 1.35)
    ax.set_xlabel("Total length (km)")
    ax.set_title(f"Line length by grid level (nveNettniv){title_sfx}")
    ax.grid(axis="y", visible=False)
    save(fig, f"06_length_by_grid_level{file_sfx}.png")

    # ---- 7. top owners ------------------------------------------------------
    ow = df.groupby("eier")["len_km"].sum().sort_values(ascending=False)
    top = ow.head(12)
    if len(ow) > 12:
        top = pd.concat([top, pd.Series({"Other": ow.iloc[12:].sum()})])
    top = top[::-1]
    fig, ax = plt.subplots(figsize=(9, 5))
    ax.barh(top.index, top.values, color=[INK2 if i == "Other" else BLUE for i in top.index],
            height=0.65, edgecolor=SURFACE, linewidth=2)
    for i, v in enumerate(top.values):
        ax.text(v, i, f"  {v:,.0f} km", va="center", fontsize=9, color=INK2)
    ax.set_xlim(0, top.max() * 1.2)
    ax.set_xlabel("Total length (km)")
    ax.set_title(f"Line length by owner (top 12 of {len(ow)}){title_sfx}")
    ax.grid(axis="y", visible=False)
    save(fig, f"07_length_by_owner{file_sfx}.png")

fig_grid_level_and_owner(g)

# ---- 8. map by voltage class --------------------------------------------
fig, ax = plt.subplots(figsize=(8, 9))
for c, col, lw in zip(labels, RAMP, [0.3, 0.4, 0.8, 1.1, 1.5, 1.8]):
    sub = g[g.kV_class == c]
    if len(sub):
        sub.plot(ax=ax, color=col, linewidth=lw, label=f"{c} ({sub.len_km.sum():,.0f} km)")
aoi_path = ROOT / "aoi.shp"
if aoi_path.exists():
    gpd.read_file(aoi_path).to_crs(g.crs).boundary.plot(ax=ax, color=INK2, linewidth=0.8)
ax.set_aspect("equal")
ax.set_axis_off()
leg = ax.legend(frameon=False, loc="upper left", bbox_to_anchor=(1.0, 1.0), title="Voltage class", fontsize=9)
for l in leg.get_lines():
    l.set_linewidth(3)
ax.set_title("Overhead powerlines by voltage class (EPSG:25832)")
save(fig, "08_map_by_voltage_class.png")

# ---- 9. commissioning year (where recorded) -----------------------------
yr = g.dropna(subset=["driftsatt"])
if len(yr) > 20:
    fig, ax = plt.subplots(figsize=(9, 3.8))
    by = yr.groupby((yr.driftsatt // 5 * 5).astype(int))["len_km"].sum()
    ax.bar(by.index, by.values, width=4.2, color=BLUE, edgecolor=SURFACE, linewidth=1)
    ax.set_xlabel("Year in operation (driftsatt, 5-year bins)")
    ax.set_ylabel("Total length (km)")
    ax.set_title(f"Commissioning year — recorded for {len(yr):,} of {len(g):,} segments "
                 f"({yr.len_km.sum() / g.len_km.sum():.0%} of length)")
    ax.grid(axis="x", visible=False)
    save(fig, "09_length_by_commissioning_year.png")


# ---- 10. clipped to AOI: recompute figs 01, 04, 06, 07 -------------------
aoi = gpd.read_file(ROOT / "aoi.shp").to_crs(g.crs)
gc = g.clip(aoi)
gc = gc[gc.geom_type.isin(["LineString", "MultiLineString"])].copy()
gc["len_m"] = gc.geometry.length
gc = gc[gc["len_m"] > 0]
gc["len_km"] = gc["len_m"] / 1000
print(f"\nClipped to AOI: {len(gc):,} segments, {gc.len_km.sum():,.0f} km "
      f"(unclipped: {len(g):,} segments, {g.len_km.sum():,.0f} km)")
summarise(gc, "kV_class").to_csv(OUT / "summary_by_voltage_class_aoi_clipped.csv")
summarise(gc, "level").to_csv(OUT / "summary_by_grid_level_aoi_clipped.csv")
summarise(gc, "eier").sort_values("total_km", ascending=False).to_csv(
    OUT / "summary_by_owner_aoi_clipped.csv")
print(summarise(gc, "kV_class").to_string())
SFX, TSFX = "_aoi_clipped", " (clipped to AOI)"
fig_length_count_by_class(gc, SFX, TSFX)
fig_seglength_by_class(gc, SFX, TSFX)
fig_grid_level_and_owner(gc, SFX, TSFX)
