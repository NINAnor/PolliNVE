"""Remove small disconnected fragments from kraftlinje_aoi.parquet.

A fragment is a group of segments that touch each other (within SNAP_TOL)
but no other line, where the whole group's length is below MIN_GROUP_LEN.
Real isolated overhead stretches (e.g. between underground cable sections)
are longer than this and are kept.

Requires: geopandas, pyarrow, scipy
Writes:
  kraftlinje_aoi_clean.shp              cleaned lines
  kraftlinje_aoi_removed_fragments.shp  what was removed, for checking in QGIS
"""
from pathlib import Path

import geopandas as gpd
import numpy as np
import pandas as pd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

SNAP_TOL = 1.0        # m - segments closer than this count as connected
MIN_GROUP_LEN = 50.0  # m - isolated groups shorter than this are removed

ROOT = Path(__file__).resolve().parents[1]
g = gpd.read_parquet(ROOT / "kraftlinje_aoi.parquet").reset_index(drop=True)
g["seg_len_m"] = g.geometry.length

# connected groups of touching segments
left, right = g.sindex.query(g.geometry, predicate="dwithin", distance=SNAP_TOL)
adj = coo_matrix((np.ones(len(left)), (left, right)), shape=(len(g), len(g)))
n_groups, group = connected_components(adj, directed=False)
g["grp_id"] = group
g["grp_len_m"] = g.groupby("grp_id")["seg_len_m"].transform("sum")
g["grp_nseg"] = g.groupby("grp_id")["seg_len_m"].transform("size")

drop = g["grp_len_m"] < MIN_GROUP_LEN
clean, removed = g[~drop].copy(), g[drop].copy()

print(f"{n_groups:,} groups of connected segments (snap tolerance {SNAP_TOL} m)")
print(f"Removed {drop.sum():,} segments in {removed.grp_id.nunique():,} groups "
      f"shorter than {MIN_GROUP_LEN:g} m ({removed.seg_len_m.sum():,.1f} m in total)")
print(f"Kept {len(clean):,} segments, {clean.seg_len_m.sum() / 1000:,.1f} km")

pd.DataFrame({
    "snap_tol_m": [SNAP_TOL], "min_group_len_m": [MIN_GROUP_LEN],
    "n_groups": [n_groups], "n_segments_in": [len(g)],
    "removed_groups": [removed.grp_id.nunique()], "removed_segments": [len(removed)],
    "removed_m": [removed.seg_len_m.sum()],
    "kept_segments": [len(clean)], "kept_km": [clean.seg_len_m.sum() / 1000],
}).round(3).to_csv(ROOT / "pictures" / "clean_fragments_summary.csv", index=False)


def to_shapefile_types(df):
    """Shapefile/DBF cannot store Decimal or date objects - convert them."""
    df = df.copy()
    df["spenningkV"] = pd.to_numeric(df["spenningkV"].astype(str), errors="coerce")
    for c in ["nveOpprett", "nveEndret", "kildEndret", "uttakDato"]:
        df[c] = df[c].astype(str).replace({"None": None, "NaT": None})
    return df


to_shapefile_types(clean).to_file(ROOT / "kraftlinje_aoi_clean.shp", encoding="UTF-8")
to_shapefile_types(removed).to_file(ROOT / "kraftlinje_aoi_removed_fragments.shp", encoding="UTF-8")
print("saved kraftlinje_aoi_clean.shp and kraftlinje_aoi_removed_fragments.shp")
