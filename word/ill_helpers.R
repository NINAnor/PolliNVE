# Palette and drawing helpers for the hand-drawn style of the Word report
# (used by word/illustrations.R and word/PolliNVE_report.qmd)

suppressPackageStartupMessages({ library(grid); library(ragg) })
set.seed(42)
dir_img <- here::here("word", "img")
dir.create(dir_img, showWarnings = FALSE, recursive = TRUE)
# language of the labels: REPORT_LANG=nb draws Norwegian labels and writes ill_*_nb.png
lang <- Sys.getenv("REPORT_LANG", "en")
tr <- function(en, nb) if (lang == "nb") nb else en

# ---- palette -------------------------------------------------------------------
pal <- list(
  paper = "#fbf7ee", ink = "#3d3a35", ink2 = "#6b665c",
  sky_top = "#bcdbe6", sky_low = "#f6ecd2",
  mount1 = "#b9cfcc", mount2 = "#9dbcac",
  hill1 = "#8fb58a", hill2 = "#6f9c70", hill3 = "#58855c",
  spruce = c("#2f5b45", "#3a6a4f", "#46785a", "#2b5240"),
  leaf = c("#6f9f5d", "#86b06a", "#5d8c52", "#9cbf74"),
  trunk = "#7a5c45",
  meadow = "#dfe3a4", meadow2 = "#cfd98f",
  flower = c("#e8a0b4", "#f3d36b", "#ffffff", "#b9a3e3", "#f2a65a"),
  debris = c("#8a6a4e", "#a5835f", "#6e5440"),
  pylon = "#6d6a75", wire = "#5a5763",
  bee_y = "#f2c14e", bee_d = "#3d3a35",
  # priority (warm ordinal: pale gold -> amber -> rust), shared with the figures and the web map
  low = "#e9cf7d", med = "#e0953a", high = "#b4462b", none = "#b9b5ab",
  water = "#a9cfe0"
)
hand <- "Chilanka"   # hand-lettered labels
body <- "Lato"

# ---- helpers -------------------------------------------------------------------
canvas <- function(file, w = 16, h = 9, res = 150, bg = pal$paper) {
  if (lang != "en") file <- sub("\\.png$", paste0("_", lang, ".png"), file)
  agg_png(file.path(dir_img, file), width = w, height = h, units = "in", res = res, background = bg)
  pushViewport(viewport(xscale = c(0, w), yscale = c(0, h)))
}
done <- function() { popViewport(); invisible(dev.off()) }
# a watercolour wash: the shape drawn several times with jittered edges and low alpha
wash <- function(x, y, col, n = 5, jit = 0.03, alpha = 0.22, base = 0.55) {
  grid.polygon(x, y, default.units = "native", gp = gpar(fill = adjustcolor(col, base), col = NA))
  for (i in seq_len(n)) {
    grid.polygon(x + rnorm(length(x), 0, jit), y + rnorm(length(y), 0, jit), default.units = "native",
                 gp = gpar(fill = adjustcolor(col, alpha), col = NA))
  }
}
ridge <- function(x, base, amp, freq, phase) {
  base + amp * (0.6 * sin(freq * x + phase) + 0.3 * sin(2.3 * freq * x + 1.7 * phase) + 0.1 * sin(5.1 * freq * x))
}
sky <- function(w, h, y0 = 0) {
  grid.rect(x = w / 2, y = (h + y0) / 2, width = w, height = h - y0, default.units = "native",
            gp = gpar(col = NA, fill = linearGradient(c(pal$sky_low, pal$sky_top), x1 = 0.5, y1 = 0, x2 = 0.5, y2 = 1)))
}
cloud <- function(x, y, s) {
  dx <- c(-1, -0.4, 0.3, 0.9, 0.1, -0.6) * s; dy <- c(0, 0.25, 0.3, 0.05, -0.05, -0.05) * s
  r <- c(0.45, 0.6, 0.55, 0.42, 0.5, 0.45) * s
  grid.circle(x + dx, y + dy, r, default.units = "native", gp = gpar(fill = adjustcolor("white", 0.75), col = NA))
}
spruce <- function(x, y, h, col = sample(pal$spruce, 1)) {
  w <- h * 0.42
  grid.rect(x, y + h * 0.04, width = w * 0.12, height = h * 0.12, default.units = "native", gp = gpar(fill = pal$trunk, col = NA))
  for (k in 0:2) {
    yb <- y + h * (0.08 + 0.27 * k); ww <- w * (1 - 0.25 * k)
    grid.polygon(c(x - ww / 2, x + ww / 2, x), c(yb, yb, yb + h * 0.5), default.units = "native",
                 gp = gpar(fill = col, col = adjustcolor(col, 0.6), lwd = 0.6))
  }
}
leafy <- function(x, y, h, col = sample(pal$leaf, 1)) {
  grid.rect(x, y + h * 0.18, width = h * 0.07, height = h * 0.36, default.units = "native", gp = gpar(fill = pal$trunk, col = NA))
  r <- h * 0.22
  cx <- x + c(0, -0.55, 0.55, -0.25, 0.3) * r; cy <- y + h * 0.55 + c(0.25, 0, 0, 0.55, 0.5) * r
  grid.circle(cx, cy, r * c(1, 0.85, 0.85, 0.8, 0.75), default.units = "native", gp = gpar(fill = col, col = NA))
  grid.circle(cx[1] - r * 0.3, cy[1] + r * 0.3, r * 0.35, default.units = "native",
              gp = gpar(fill = adjustcolor("white", 0.18), col = NA))
}
tree <- function(x, y, h) if (runif(1) < 0.68) spruce(x, y, h) else leafy(x, y, h)
pylon <- function(x, y, h, col = pal$pylon, lwd = 1.6) {
  w <- h * 0.32
  gp <- gpar(col = col, lwd = lwd, lineend = "round")
  grid.lines(c(x - w / 2, x - w * 0.08), c(y, y + h), default.units = "native", gp = gp)
  grid.lines(c(x + w / 2, x + w * 0.08), c(y, y + h), default.units = "native", gp = gp)
  for (f in c(0.25, 0.5, 0.72)) {   # lattice
    a <- w / 2 - (w / 2 - w * 0.08) * f; a2 <- w / 2 - (w / 2 - w * 0.08) * (f + 0.22)
    grid.lines(c(x - a, x + a2), c(y + h * f, y + h * (f + 0.22)), default.units = "native", gp = gpar(col = col, lwd = lwd * 0.5))
    grid.lines(c(x + a, x - a2), c(y + h * f, y + h * (f + 0.22)), default.units = "native", gp = gpar(col = col, lwd = lwd * 0.5))
  }
  grid.lines(c(x - w * 0.9, x + w * 0.9), c(y + h * 0.84, y + h * 0.84), default.units = "native", gp = gp)
  grid.lines(c(x - w * 0.55, x + w * 0.55), c(y + h * 0.97, y + h * 0.97), default.units = "native", gp = gp)
  c(x - w * 0.9, x + w * 0.9, x, y + h * 0.84, y + h * 0.97)   # arm ends and heights
}
wire <- function(x0, y0, x1, y1, sag = 0.08, col = pal$wire) {
  t <- seq(0, 1, length.out = 40)
  grid.lines(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - sag * 4 * t * (1 - t), default.units = "native",
             gp = gpar(col = adjustcolor(col, 0.8), lwd = 0.7))
}
bee <- function(x, y, s, ang = 0) {
  pushViewport(viewport(x = unit(x, "native"), y = unit(y, "native"), width = unit(s * 2, "native"),
                        height = unit(s * 2, "native"), angle = ang, xscale = c(-1, 1), yscale = c(-1, 1)))
  grid.circle(c(-0.12, 0.18), c(0.45, 0.4), c(0.32, 0.28), default.units = "native",
              gp = gpar(fill = adjustcolor("white", 0.7), col = adjustcolor(pal$ink2, 0.5), lwd = 0.5))
  grid.polygon(0.55 * cos(seq(0, 2 * pi, length.out = 40)), 0.33 * sin(seq(0, 2 * pi, length.out = 40)),
               default.units = "native", gp = gpar(fill = pal$bee_y, col = pal$bee_d, lwd = 0.7))
  for (sx in c(-0.12, 0.12)) grid.lines(c(sx, sx), c(-0.31, 0.31), default.units = "native", gp = gpar(col = pal$bee_d, lwd = 2.2))
  grid.circle(0.62, 0, 0.13, default.units = "native", gp = gpar(fill = pal$bee_d, col = NA))
  popViewport()
}
flowers <- function(n, xr, yr, s = 0.05, inside = NULL) {
  x <- runif(n, xr[1], xr[2]); y <- runif(n, yr[1], yr[2])
  if (!is.null(inside)) { k <- inside(x, y); x <- x[k]; y <- y[k] }
  grid.points(x, y, pch = 16, size = unit(s * 40, "pt"), default.units = "native",
              gp = gpar(col = sample(pal$flower, length(x), TRUE)))
}
label <- function(x, y, txt, size = 20, col = pal$ink, hjust = 0.5, font = hand, face = 1, bg = FALSE) {
  g <- textGrob(txt, x, y, default.units = "native", hjust = hjust,
                gp = gpar(fontfamily = font, fontsize = size, col = col, fontface = face))
  if (bg) {
    w <- convertWidth(grobWidth(g), "native", TRUE) + 0.35; h <- convertHeight(grobHeight(g), "native", TRUE) + 0.25
    grid.roundrect(x + (0.5 - hjust) * (w - 0.35), y, width = w, height = h, r = unit(0.08, "in"), default.units = "native",
                   gp = gpar(fill = adjustcolor(pal$paper, 0.88), col = NA))
  }
  grid.draw(g)
}
paper_grain <- function(w, h, n = 2500) {
  grid.points(runif(n, 0, w), runif(n, 0, h), pch = 16, size = unit(runif(n, 0.4, 1.6), "pt"),
              default.units = "native", gp = gpar(col = adjustcolor(pal$ink2, 0.05)))
}
arrow_hand <- function(x0, y0, x1, y1, col = pal$ink2, lwd = 2.2) {
  t <- seq(0, 1, length.out = 30)
  grid.lines(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 0.15 * sin(pi * t), default.units = "native",
             arrow = arrow(length = unit(0.18, "in"), type = "open"), gp = gpar(col = col, lwd = lwd, lineend = "round"))
}

