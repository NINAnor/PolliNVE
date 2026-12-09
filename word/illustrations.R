# Hand-drawn style illustrations for the Word report (word/PolliNVE_report.qmd)
#
# Soft, painterly scenes drawn with grid: layered watercolour washes, rounded trees,
# a powerline clearing with flowers and bees. Everything is generated, no external art.
#
# Output: word/img/ill_*.png (REPORT_LANG=nb: Norwegian labels, ill_*_nb.png)

source(here::here("_common.R"))   # corridor_classes (clearing width by voltage)
source(here::here("word", "ill_helpers.R"))

# ---- 1. landscape: a powerline clearing through the forest -----------------------
canvas("ill_landscape.png")
W <- 16; H <- 9
sky(W, H)
for (k in 1:4) cloud(runif(1, 1, 15), runif(1, 6.9, 8.4), runif(1, 0.45, 0.8))
xs <- seq(0, W, length.out = 200)
wash(c(0, xs, W), c(0, ridge(xs, 5.3, 0.55, 0.55, 1), 0), pal$mount1, jit = 0.04)
wash(c(0, xs, W), c(0, ridge(xs, 4.7, 0.45, 0.8, 3), 0), pal$mount2, jit = 0.04)
hill_top <- function(x) ridge(x, 4.1, 0.35, 0.5, 0.4)
wash(c(0, xs, W), c(0, hill_top(xs), 0), pal$hill1, jit = 0.03)
# corridor: from the bottom left into the distance
cl <- function(y) 2.2 + (9.6 - 2.2) * (y / 4.0)                  # centreline x at height y
hw <- function(y) 1.9 * (1 - y / 4.3) + 0.06                      # half width (perspective)
yy <- seq(0, 3.95, length.out = 80)
wash(c(cl(yy) - hw(yy), rev(cl(yy) + hw(yy))), c(yy, rev(yy)), pal$meadow, jit = 0.02, base = 0.85)
in_corr <- function(x, y) abs(x - cl(y)) < hw(y) * 0.95 & y < 3.95
flowers(700, c(0, W), c(0, 3.9), s = 0.1, inside = in_corr)
# trees outside the corridor, from the back to the front
tx <- runif(1300, -0.3, W + 0.3); ty <- runif(1300, 0, 4.1)
keep <- ty < hill_top(tx) - 0.05 & abs(tx - cl(ty)) > hw(ty) * 1.12
tx <- tx[keep]; ty <- ty[keep]
o <- order(-ty)
for (i in o) tree(tx[i], ty[i], 0.25 + 1.25 * (1 - ty[i] / 4.3)^1.6)
# pylons along the corridor and the wires between them
py <- c(0.25, 1.35, 2.25, 2.95, 3.45, 3.78)
arms <- lapply(rev(py), \(y) pylon(cl(y) + hw(y) * 0.05, y, 0.25 + 2.3 * (1 - y / 4.3)^1.5))
arms <- rev(arms)
for (k in seq_len(length(arms) - 1)) for (s in 1:2) {
  a <- arms[[k]]; b <- arms[[k + 1]]
  wire(a[s], a[4], b[s], b[4], sag = 0.12 * (1 - py[k] / 4.3))
}
# bees in the foreground meadow
bee(4.2, 1.2, 0.18, 10); bee(5.6, 0.75, 0.22, -15); bee(3.1, 0.55, 0.15, 25)
grid.lines(c(3.6, 3.9, 4.05), c(0.9, 1.05, 1.15), default.units = "native", gp = gpar(col = adjustcolor(pal$ink2, 0.6), lty = 3, lwd = 1.2))
paper_grain(W, H)
done()

# ---- 2. three management regimes (Sydenham et al. 2020) --------------------------
canvas("ill_treatments.png", w = 16, h = 6.4)
W <- 16; H <- 6.4
panel <- function(x0, kind, title, sub) {
  pw <- 5; ground <- 1.2
  grid.roundrect(x0 + pw / 2, H / 2 + 0.05, width = pw - 0.25, height = H - 0.5, r = unit(0.25, "in"),
                 default.units = "native", gp = gpar(fill = adjustcolor(pal$sky_low, 0.6), col = adjustcolor(pal$ink2, 0.35), lwd = 1.2))
  xs <- seq(x0 + 0.2, x0 + pw - 0.2, length.out = 60)
  wash(c(x0 + 0.2, xs, x0 + pw - 0.2), c(ground, ridge(xs, 2.6, 0.25, 1.3, x0), ground), pal$mount2, jit = 0.02)
  wash(c(x0 + 0.2, x0 + pw - 0.2, x0 + pw - 0.2, x0 + 0.2), c(0.45, 0.45, ground + 0.15, ground + 0.15), pal$meadow2, jit = 0.015)
  # forest edges on both sides
  for (s in c(0, 1)) {
    ex <- if (s == 0) runif(10, x0 + 0.25, x0 + 1.05) else runif(10, x0 + pw - 1.05, x0 + pw - 0.25)
    for (x in sort(ex)) spruce(x, ground + runif(1, -0.1, 0.15), runif(1, 1.6, 2.4))
  }
  pylon(x0 + pw / 2, ground + 0.1, 2.9)
  mid <- c(x0 + 1.25, x0 + pw - 1.25)
  if (kind == "uncut") {
    for (x in seq(mid[1], mid[2], length.out = 9)) if (abs(x - (x0 + pw / 2)) > 0.18)
      tree(x + runif(1, -0.08, 0.08), ground - 0.05 + runif(1, -0.05, 0.1), runif(1, 0.7, 1.3))
  }
  if (kind %in% c("cut", "remove")) {
    for (x in seq(mid[1], mid[2], length.out = 7))   # stumps
      grid.rect(x, ground + 0.03, width = 0.1, height = 0.12, default.units = "native", gp = gpar(fill = pal$trunk, col = NA))
  }
  if (kind == "cut") {                                  # a thick layer of branches over the ground
    for (i in 1:160) {
      x <- runif(1, mid[1] - 0.2, mid[2] + 0.2); y <- runif(1, 0.45, ground + 0.25); a <- runif(1, -0.5, 0.5); l <- runif(1, 0.2, 0.55)
      grid.lines(c(x, x + l * cos(a)), c(y, y + l * sin(a) * 0.5), default.units = "native",
                 gp = gpar(col = sample(pal$debris, 1), lwd = runif(1, 1.2, 3), lineend = "round"))
    }
  }
  if (kind == "remove") {                               # open ground with flowers and bees
    flowers(110, c(mid[1] - 0.2, mid[2] + 0.2), c(0.55, ground + 0.15), s = 0.13)
    bee(x0 + 2.0, ground + 0.75, 0.13, 15); bee(x0 + 3.2, ground + 0.55, 0.15, -10); bee(x0 + 2.7, ground + 1.15, 0.11, 30)
  }
  label(x0 + pw / 2, H - 0.75, title, size = 30)
  label(x0 + pw / 2, 0.75, sub, size = 16, col = pal$ink, bg = TRUE)
}
panel(0.33, "uncut", tr("Uncut", "Uhogd"), tr("trees and shrubs grow back", "trær og busker vokser opp igjen"))
panel(5.5, "cut", tr("Cut", "Hogd"), tr("standard clearing: branches left lying", "vanlig rydding: kvisten blir liggende"))
panel(10.67, "remove", tr("Cut and remove", "Hogd og fjernet"), tr("debris removed: open, flowery ground", "kvisten fjernet: åpen, blomsterrik bakke"))
done()

# ---- 3. stacking the map layers -------------------------------------------------
canvas("ill_layers.png", w = 16, h = 10)
W <- 16; H <- 10
# map local (u, v) in [0, 1] onto a slanted sheet at height z
sheet_xy <- function(u, v, z) list(x = 1.0 + 6.6 * u + 2.4 * v, y = z + 1.25 * v - 0.1 * u)
sheet <- function(z, fill, title, credit, draw) {
  c4 <- sheet_xy(c(0, 1, 1, 0), c(0, 0, 1, 1), z)
  grid.polygon(c4$x + 0.08, c4$y - 0.1, default.units = "native", gp = gpar(fill = adjustcolor(pal$ink, 0.08), col = NA))
  grid.polygon(c4$x, c4$y, default.units = "native", gp = gpar(fill = adjustcolor(fill, 0.92), col = adjustcolor(pal$ink2, 0.5), lwd = 1.2))
  draw(\(u, v) sheet_xy(u, v, z))
  label(10.4, z + 0.75, title, size = 26, hjust = 0)
  label(10.4, z + 0.25, credit, size = 15, col = pal$ink2, hjust = 0, font = body)
}
line_u <- seq(0.02, 0.98, length.out = 50)
line_v1 <- 0.55 + 0.18 * sin(line_u * 5)
line_v2 <- 0.3 + 0.35 * line_u
draw_lines <- function(f, col = pal$ink, lwd = 2, masts = TRUE) {
  for (lv in list(line_v1, line_v2)) {
    p <- f(line_u, lv); grid.lines(p$x, p$y, default.units = "native", gp = gpar(col = col, lwd = lwd))
    if (masts) { k <- seq(1, 50, by = 6); grid.points(p$x[k], p$y[k], pch = 16, size = unit(5, "pt"), default.units = "native", gp = gpar(col = col)) }
  }
}
band <- function(f, v, w, col) {
  p1 <- f(line_u, v - w); p2 <- f(rev(line_u), rev(v + w))
  grid.polygon(c(p1$x, p2$x), c(p1$y, p2$y), default.units = "native", gp = gpar(fill = col, col = NA))
}
forest_blobs <- function(f, n = 26) {
  for (i in 1:n) {
    u <- runif(1, 0.05, 0.95); v <- runif(1, 0.08, 0.92); r <- runif(1, 0.05, 0.11)
    a <- seq(0, 2 * pi, length.out = 30); rr <- r * (1 + 0.15 * sin(3 * a + i))
    p <- f(u + rr * cos(a), v + rr * 1.6 * sin(a))
    grid.polygon(p$x, p$y, default.units = "native", gp = gpar(fill = adjustcolor(sample(pal$spruce, 1), 0.75), col = NA))
  }
}
gain_cells <- function(f) {
  cols <- colorRampPalette(c("#f4ecd6", pal$low, pal$med, pal$high))(9)
  for (i in 0:13) for (j in 0:6) {
    u <- i / 14; v <- j / 7; val <- (sin(i * 0.7) + cos(j * 1.1 + i * 0.3) + 2) / 4
    p <- f(c(u, u + 1 / 14, u + 1 / 14, u), c(v, v, v + 1 / 7, v + 1 / 7))
    grid.polygon(p$x, p$y, default.units = "native", gp = gpar(fill = cols[1 + floor(val * 8)], col = adjustcolor("white", 0.5), lwd = 0.5))
  }
}
sheet(7.6, "#eef3f6", tr("1  Power lines and masts", "1  Kraftledninger og master"), "NVE Kraftnett", \(f) draw_lines(f))
sheet(5.6, "#eef3f6", tr("2  Clearing width by voltage", "2  Bredde etter spenning"), tr("measured on aerial images", "målt på flybilder"), \(f) {
  band(f, line_v1, 0.07, adjustcolor(pal$meadow2, 0.9)); band(f, line_v2, 0.045, adjustcolor(pal$meadow2, 0.9)); draw_lines(f, pal$ink2, 1, FALSE) })
sheet(3.6, "#f1f4ea", tr("3  Forest", "3  Skog"), tr("SR16 forest map, NIBIO", "skogkartet SR16, NIBIO"), \(f) forest_blobs(f))
sheet(1.6, "#fbf3e6", tr("4  Predicted gain in bee species", "4  Gevinst i antall biearter"), tr("Sydenham et al. 2020", "Sydenham mfl. 2020"), \(f) gain_cells(f))
label(10.4, 9.55, tr("Map layers stacked on top of each other", "Kartlagene lagt oppå hverandre"), size = 20, col = pal$ink2, hjust = 0, font = body, face = 3)
done()

# ---- 4. from corridor to management units --------------------------------------
canvas("ill_units.png", w = 16, h = 7.2)
W <- 16; H <- 7.2
y0 <- 3.4; hwid <- 1.05
xs <- seq(0.6, 15.4, length.out = 300)
yc <- y0 + 0.35 * sin(xs / 2.3)
# forest on both sides, and patches inside the corridor (the rest is farmland or bog)
wash(c(0.3, 15.7, 15.7, 0.3), c(0.3, 0.3, 6.9, 6.9), "#e9eccf", jit = 0.02, base = 0.9)
for (i in 1:240) {
  x <- runif(1, 0.5, 15.5); y <- runif(1, 0.5, 6.7)
  if (abs(y - (y0 + 0.35 * sin(x / 2.3))) < hwid + 0.25) next
  grid.circle(x, y, runif(1, 0.16, 0.3), default.units = "native", gp = gpar(fill = adjustcolor(sample(pal$spruce, 1), 0.7), col = NA))
}
grid.polygon(c(xs, rev(xs)), c(yc - hwid, rev(yc + hwid)), default.units = "native", gp = gpar(fill = pal$meadow, col = NA))
# forest inside the corridor: everything except two open gaps
gaps <- list(c(4.3, 5.6), c(10.2, 11.0))
open <- function(x) any(vapply(gaps, \(g) x > g[1] & x < g[2], TRUE))
masts <- c(0.6, 3.3, 6.2, 9.0, 11.8, 15.4)
prio <- c(pal$low, pal$high, pal$med, pal$low, pal$med)
for (k in seq_len(length(masts) - 1)) {
  seg <- xs[xs >= masts[k] & xs <= masts[k + 1]]
  runs <- split(seg, cumsum(c(1, diff(vapply(seg, open, TRUE)) != 0)))
  for (r in runs) {
    if (open(r[1]) || length(r) < 3) next
    yy <- y0 + 0.35 * sin(r / 2.3)
    grid.polygon(c(r, rev(r)), c(yy - hwid, rev(yy + hwid)), default.units = "native",
                 gp = gpar(fill = adjustcolor("#a9c99a", 0.55), col = prio[k], lwd = 4.5, linejoin = "round"))
  }
}
for (g in gaps) label(mean(g), y0 + 0.35 * sin(mean(g) / 2.3) + 0.55, tr("open field", "åpen mark"), size = 15, col = pal$ink2)
# the line and the masts (top view)
grid.lines(xs, yc, default.units = "native", gp = gpar(col = pal$ink, lwd = 1.6))
for (m in masts[-c(1, length(masts))]) {
  ym <- y0 + 0.35 * sin(m / 2.3)
  grid.lines(c(m, m), c(ym - hwid - 0.15, ym + hwid + 0.15), default.units = "native", gp = gpar(col = pal$ink2, lwd = 1.2, lty = 2))
  grid.points(m, ym, pch = 4, size = unit(14, "pt"), default.units = "native", gp = gpar(col = pal$ink, lwd = 2.5))
}
label(3.3, 6.55, "mast", size = 20, bg = TRUE); arrow_hand(3.3, 6.25, 3.3, y0 + 0.35 * sin(3.3 / 2.3) + 0.35)
label(7.6, 0.75, tr("span: from one mast to the next", "spenn: fra én mast til den neste"), size = 20, bg = TRUE); arrow_hand(7.6, 1.05, 7.6, y0 + 0.35 * sin(7.6 / 2.3) - 1.1)
label(12.9, 6.45, tr("management unit:\nthe clearing where it runs through forest", "skjøtselsenhet:\nkraftgata der den går gjennom skog"), size = 18, bg = TRUE)
arrow_hand(13.2, 5.85, 13.2, y0 + 0.35 * sin(13.2 / 2.3) + 1.15)
# legend
lx <- 0.9; ly <- 0.75
grid.roundrect(2.45, 0.98, width = 4.7, height = 1.15, r = unit(0.1, "in"), default.units = "native", gp = gpar(fill = adjustcolor(pal$paper, 0.9), col = NA))
for (k in 1:3) {
  grid.roundrect(lx + (k - 1) * 1.6, ly, width = 0.5, height = 0.32, r = unit(0.05, "in"), default.units = "native",
                 gp = gpar(fill = NA, col = c(pal$low, pal$med, pal$high)[k], lwd = 4))
  label(lx + (k - 1) * 1.6 + 0.35, ly, tr(c("low", "medium", "high"), c("lav", "middels", "høy"))[k], size = 17, hjust = 0)
}
label(lx - 0.25, ly + 0.5, tr("priority", "prioritet"), size = 17, hjust = 0, col = pal$ink2)
done()
# ---- 5. clearing width by voltage (cross-sections, all to the same scale) -------------
canvas("ill_widths.png", w = 16, h = 5.7)
W <- 16; H <- 5.7
sc <- 2.1 / 40                                    # drawing units per metre (40 m clearing = 2.1)
ground <- 1.35
wc <- corridor_classes |> dplyr::mutate(total = 2 * half_width_m,
  mast = c("pole", "pole", "h", "lattice", "lattice"), mast_h = c(9, 11, 15, 30, 40))
pw <- 3.05
for (k in seq_len(nrow(wc))) {
  x0 <- 0.3 + (k - 1) * (pw + 0.07); xc <- x0 + pw / 2
  grid.roundrect(xc, (H + 0.35) / 2, width = pw, height = H - 0.65, r = unit(0.2, "in"), default.units = "native",
                 gp = gpar(fill = adjustcolor(pal$sky_low, 0.55), col = adjustcolor(pal$ink2, 0.3), lwd = 1.1))
  hw <- wc$half_width_m[k] * sc
  # ground: meadow in the clearing, forest floor outside
  wash(c(x0 + 0.1, x0 + pw - 0.1, x0 + pw - 0.1, x0 + 0.1), c(0.58, 0.58, ground, ground), pal$hill1, jit = 0.01, base = 0.5)
  wash(c(xc - hw, xc + hw, xc + hw, xc - hw), c(ground - 0.12, ground - 0.12, ground + 0.03, ground + 0.03), pal$meadow, jit = 0.008, base = 0.9)
  flowers(round(14 * hw), c(xc - hw + 0.03, xc + hw - 0.03), c(ground - 0.06, ground + 0.06), s = 0.07)
  # trees (about 20 m tall at the same scale) on both sides of the clearing
  for (side in c(-1, 1)) {
    from <- xc + side * (hw + 0.17); to <- if (side < 0) x0 + 0.22 else x0 + pw - 0.22
    xs_t <- if (side * (to - from) >= 0) seq(from, to, by = side * 0.28) else numeric(0)
    for (x in xs_t) spruce(x, ground - 0.02, runif(1, 17, 23) * sc, pal$spruce[1 + (round(x * 10) %% 3)])
  }
  # the mast, to scale
  mh <- wc$mast_h[k] * sc
  if (wc$mast[k] == "lattice") {
    pylon(xc, ground, mh)
  } else {
    gp <- gpar(col = pal$trunk, lwd = 3, lineend = "round")
    xs_p <- if (wc$mast[k] == "h") xc + c(-0.09, 0.09) else xc
    for (x in xs_p) grid.lines(c(x, x), c(ground, ground + mh), default.units = "native", gp = gp)
    aw <- if (wc$mast[k] == "h") 0.22 else 0.13
    grid.lines(c(xc - aw, xc + aw), rep(ground + mh * 0.93, 2), default.units = "native", gp = gpar(col = pal$trunk, lwd = 2.2))
  }
  # width arrow and labels
  ya <- ground + 2.55
  for (sx in c(xc - hw, xc + hw)) grid.lines(c(sx, sx), c(ground + 0.05, ya + 0.12), default.units = "native",
                                             gp = gpar(col = adjustcolor(pal$ink2, 0.55), lwd = 1, lty = 2))
  grid.lines(c(xc - hw, xc + hw), c(ya, ya), default.units = "native",
             arrow = arrow(ends = "both", length = unit(0.08, "in"), type = "open"), gp = gpar(col = pal$ink, lwd = 1.6))
  label(xc, ya + 0.38, sprintf("%s m", format(wc$total[k])), size = 26)
  label(xc, ya + 0.85, as.character(wc$kv_class[k]), size = 30, col = pal$ink)
  label(xc, 1.03, tr(sprintf("%s m each side", format(wc$half_width_m[k], decimal.mark = ".")),
                     sprintf("%s m på hver side", format(wc$half_width_m[k], decimal.mark = ","))), size = 16, col = pal$ink, bg = TRUE)
  label(xc, 0.74, paste(tr(wc$kv_values[k], gsub(".", ",", gsub(", ", "; ", wc$kv_values[k]), fixed = TRUE)), "kV"),
        size = 11, col = pal$ink2, font = body)
}
label(W / 2, 0.2, tr("All panels are drawn to the same scale (trees about 20 m tall)",
                      "Alle panelene er tegnet i samme målestokk (trærne er om lag 20 m høye)"),
      size = 13, col = pal$ink2, font = body, face = 3)
done()

message("Illustrations written to ", dir_img)
