# 3. Corridor footprints, shared centrelines, mast matching and mast-to-mast spans
#
# Lines are split into vertex-to-vertex pieces (NVE vertices mostly sit on masts).
# Pieces of different lines that run in parallel within each other's clearing are
# grouped into a shared corridor. In each group one well-mapped reference line is
# chosen, and a shared centreline is made by averaging it with the parallel lines.
# Masts are matched to the reference/centreline vertices and the corridor footprint
# (the union of every line's clearing buffer) is split into mast-to-mast spans by
# assigning each part of the footprint to the nearest span (a Voronoi partition).
#
# Input : NVE Kraftnett 2026-11-27 (Kraftlinje, Mast), data/aoi.shp,
#         data/clearing_width_lookup.csv
# Output: data/derived/management/spans.rds, span_polygons.rds, pieces.rds,
#         review_*.csv and corridor_line_lookup.csv

source(here::here("_common.R"))
suppressPackageStartupMessages({ library(igraph) })
t_start <- Sys.time()
mast_tol  <- 5     # m, a vertex is on a mast if the mast is this close
angle_tol <- 20    # degrees, maximum bearing difference for parallel pieces
min_span_m <- 10   # m, a mast closer than this to the previous break does not start a new span
tile_size <- 10000 # m, tiles for the Voronoi partition

## ---- read-inputs ----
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

## ---- split-pieces ----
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

## ---- match-masts ----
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

## ---- find-parallel ----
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

## ---- choose-reference ----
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

## ---- shared-centreline ----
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

## ---- build-spans ----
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

## ---- span-polygons ----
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

## ---- review-spans ----
used_masts <- unique(c(spans$mast_from_id, spans$mast_to_id))
dup_masts <- st_is_within_distance(masts, masts, 1)
review <- bind_rows(
  review_lines,
  spans |> filter(is.na(mast_from_id) | is.na(mast_to_id)) |>
    transmute(span_id, corridor_id, lokalID, issue = "span end without mast",
              detail = paste0(ifelse(is.na(mast_from_id), "from ", ""), ifelse(is.na(mast_to_id), "to", ""))),
  spans |> filter(coalesce(n_masts_tol_from, 0) > 1 | coalesce(n_masts_tol_to, 0) > 1) |>
    transmute(span_id, corridor_id, lokalID, issue = "ambiguous mast match",
              detail = paste("masts within", mast_tol, "m:", pmax(n_masts_tol_from, n_masts_tol_to))),
  spans |> filter(owner_match_from %in% FALSE | owner_match_to %in% FALSE) |>
    transmute(span_id, corridor_id, lokalID, issue = "mast owner differs from line owner", detail = ""),
  spans |> filter(mixed_width) |>
    transmute(span_id, corridor_id, lokalID, issue = "parallel lines with different widths",
              detail = paste0("applied highest: ", 2 * applied_half_m, " m; parallel kV ", par_kv)),
  tibble(mast_id = masts$mast_id[lengths(dup_masts) > 1], issue = "duplicate mast (another mast within 1 m)")
)
pairs_dup <- pairs |> filter(sep < 1)
review <- bind_rows(review, tibble(
  lokalID = unique(c(pieces$lokalID[pairs_dup$i], pieces$lokalID[pairs_dup$j])),
  issue = "line drawn on top of another line (< 1 m apart)"))

# corridor-to-line lookup: every NVE line segment, its corridor, role and applied width
corridor_line <- pieces |>
  left_join(seeds |> select(pid, span_id, corridor_id), by = "pid") |>
  group_by(lokalID, kV, kv_class, half_width_m, role) |>
  summarise(corridor_id = paste(unique(corridor_id[!is.na(corridor_id)]), collapse = ";"),
            group = first(group), length_m = sum(len),
            applied_half_m = max(applied_half_m), .groups = "drop") |>
  mutate(corridor_id = ifelse(corridor_id == "" & !is.na(group), sprintf("P%06d", group), corridor_id),
         clearing_width_m = 2 * half_width_m, applied_width_m = 2 * applied_half_m) |>
  select(lokalID, kV, kv_class, clearing_width_m, role, corridor_id, applied_width_m, length_m)

## ---- save-spans ----
spans_dropped <- sum(!spans$span_id %in% span_poly$span_id)   # spans outside the AOI
spans <- spans |> filter(span_id %in% span_poly$span_id)
review <- review |> filter(is.na(span_id) | span_id %in% spans$span_id)
saveRDS(spans, file.path(dir_mgmt, "spans.rds"))
saveRDS(span_poly, file.path(dir_mgmt, "span_polygons.rds"))
saveRDS(pieces, file.path(dir_mgmt, "pieces.rds"))
saveRDS(list(n_masts = nrow(masts), n_masts_used = sum(!is.na(used_masts)), spans_dropped = spans_dropped,
             unmatched_lookup = unmatched_lookup, shift = shift, pairs = nrow(pairs)),
        file.path(dir_mgmt, "spans_info.rds"))
write_csv(review, file.path(dir_mgmt, "review_spans.csv"), na = "")
write_csv(corridor_line, file.path(dir_mgmt, "corridor_line_lookup.csv"), na = "")

message(sprintf(
  "%s pieces, %s parallel pairs, %s shared-corridor groups; %s spans (%s resolved), %s span polygons; footprint %s daa; %.1f min",
  nrow(pieces), nrow(pairs), n_distinct(na.omit(pieces$group)), nrow(spans), sum(spans$span_resolved),
  nrow(span_poly), format(round(sum(span_poly$area_m2) / 1000), big.mark = ","),
  as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
