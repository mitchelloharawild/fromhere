# Draws the fromhere hex sticker. Run from the package root.

out_file <- "hex/fromhere.svg"

# ---- Canvas and palette (Transit) --------------------------------------------

W <- 520; H <- 600
CX <- 260; CY <- 300; R <- 292

pal <- list(
  bg = "#f4ecd8", street = "#ebe0c5", ink = "#26323f", casing = "#ffffff",
  pin = "#d8402f", git = "#e07b1f", pkg = "#1f4e9c", test = "#1e8a46",
  doc = "#7d4aa8", pink = "#ef7aae", cyan = "#279fd5"
)

# ---- The project ---------------------------------------------------------------

# A repository holding a package and a Quarto site, one folder or file per row.
tree <- data.frame(
  name = c("repo/", "pkg/", "R/", "from.R", "tests/", "testthat/", "test-from.R", "docs/", "index.qmd"),
  depth = c(0, 1, 2, 3, 2, 3, 4, 1, 2),
  parent = c(NA, 1, 2, 3, 2, 5, 6, 1, 8)
)

# Each from_*() is a line that starts at its own root, by row of `tree`.
lines <- list(
  list(icon = "git",  col = pal$git,  branches = list(c(1, 8))),            # from_git()
  list(icon = "pkg",  col = pal$pkg,  branches = list(c(2, 3, 4), c(2, 5, 6))), # from_r_package()
  list(icon = "test", col = pal$test, branches = list(c(6, 7))),            # from_testthat()
  list(icon = "doc",  col = pal$doc,  branches = list(c(8, 9)))             # from_quarto()
)
here <- 4 # the file being edited: from.R

# ---- SVG helpers -------------------------------------------------------------

fmt <- function(v) {
  s <- sprintf("%.1f", v)
  sub("\\.0$", "", s)
}
pts <- function(x, y) paste0(fmt(x), ",", fmt(y), collapse = " ")
hexagon <- function(r = R) {
  a <- seq(0, 300, by = 60) * pi / 180
  list(x = CX + r * sin(a), y = CY - r * cos(a))
}
path <- function(x, y, col, width, extra = "") {
  sprintf('<path d="M%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"%s/>',
          paste0(fmt(x), ",", fmt(y), collapse = " L"), col, fmt(width), extra)
}
circle <- function(x, y, r, attrs) sprintf('<circle cx="%s" cy="%s" r="%s" %s/>', fmt(x), fmt(y), fmt(r), attrs)
group <- function(content, x, y, scale = 1) {
  sprintf('<g transform="translate(%s %s) scale(%s)">%s</g>', fmt(x), fmt(y), scale, paste(content, collapse = ""))
}

# ---- Layout: rows down, depth across, bends at 30 degrees like the hexagon ----

x0 <- 112; y0 <- 146; row <- 37; indent <- 62
kink <- indent * tan(pi / 6)
pos_x <- x0 + tree$depth * indent
pos_y <- y0 + (seq_len(nrow(tree)) - 1) * row

# Down the parent's spine, then a 30 degree step across to the child
edge <- function(p, c) list(x = c(pos_x[p], pos_x[p], pos_x[c]), y = c(pos_y[p], pos_y[c] - kink, pos_y[c]))
route <- function(rows) {
  x <- pos_x[rows[1]]; y <- pos_y[rows[1]]
  for (i in seq_along(rows)[-1]) {
    e <- edge(rows[i - 1], rows[i])
    x <- c(x, e$x[-1]); y <- c(y, e$y[-1])
  }
  list(x = x, y = y)
}

# ---- Stations ------------------------------------------------------------------

folder <- function(x, y) {
  group(sprintf('<path d="M-9,-6 H-3 L-1,-3.5 H9 V7 H-9 Z" fill="#fff" stroke="%s" stroke-width="2.6" stroke-linejoin="round"/>', pal$ink),
        x, y, 1.35)
}

# Symbols for each kind of root, drawn in a 20px box
icon <- function(kind, col = pal$ink) {
  switch(kind,
    git = c( # a branch: three commits, one forking off
      sprintf('<path d="M-4,7 V-7 M-4,3 C-4,-2 5,1 5,-4" fill="none" stroke="%s" stroke-width="2.8" stroke-linecap="round"/>', col),
      circle(c(-4, -4, 5), c(7, -7, -5), 2.8, sprintf('fill="%s"', col))
    ),
    pkg = { # a package: a little hex sticker
      h <- hexagon(8.5); h$x <- h$x - CX; h$y <- h$y - CY
      sprintf('<polygon points="%s" fill="%s"/>', pts(h$x, h$y), col)
    },
    test = sprintf('<path d="M-6.5,0.5 L-2,5 L6.5,-5" fill="none" stroke="%s" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>', col),
    doc = c( # a document
      sprintf('<path d="M-5.5,-8 H2 L6,-4 V8 H-5.5 Z" fill="none" stroke="%s" stroke-width="2.6" stroke-linejoin="round"/>', col),
      sprintf('<path d="M-2.5,0 H3 M-2.5,4 H3" stroke="%s" stroke-width="2" stroke-linecap="round"/>', col)
    )
  )
}

origin <- function(x, y, kind, col) {
  c(circle(x, y, 21, sprintf('fill="#fff" stroke="%s" stroke-width="7"', col)), group(icon(kind), x, y, 1.3))
}

pin <- function(x, y) {
  group(c(sprintf('<path d="M0,0 C-8,-17 -26,-30 -26,-50 A26,26 0 1 1 26,-50 C26,-30 8,-17 0,0 Z" fill="%s" stroke="#fff" stroke-width="4.5" stroke-linejoin="round"/>', pal$pin),
          circle(0, -50, 10, 'fill="#fff"')), x, y - 2, .9)
}

# ---- Map -----------------------------------------------------------------------

network <- function() {
  out <- character()
  # Streets on the sticker's own grid
  for (k in c(-3, -1, 1, 3)) {
    o <- CY + k * 62
    out <- c(out,
      path(c(-140, 660), c(o - 400 * .577, o + 400 * .577), pal$street, 10),
      path(c(-140, 660), c(o + 400 * .577, o - 400 * .577), pal$street, 10))
  }
  # The hierarchy itself, dotted under the lines
  for (i in which(!is.na(tree$parent))) {
    e <- edge(tree$parent[i], i)
    out <- c(out, path(e$x, e$y, pal$ink, 3, ' stroke-dasharray="1 7" opacity=".55"'))
  }
  routes <- unlist(lapply(lines, function(l) lapply(l$branches, function(b) c(route(b), col = l$col))), recursive = FALSE)
  out <- c(out,
    vapply(routes, function(r) path(r$x, r$y, pal$casing, 21), character(1)),
    vapply(routes, function(r) path(r$x, r$y, r$col, 12), character(1)))
  # Stations: roots get a roundel, files end the line, folders are folders
  roots <- vapply(lines, function(l) l$branches[[1]][1], numeric(1))
  for (i in seq_len(nrow(tree))) {
    out <- c(out, if (i %in% roots) {
      l <- lines[[match(i, roots)]]
      origin(pos_x[i], pos_y[i], l$icon, l$col)
    } else if (grepl(".", tree$name[i], fixed = TRUE)) {
      circle(pos_x[i], pos_y[i], 9, sprintf('fill="#fff" stroke="%s" stroke-width="4.5"', pal$ink))
    } else {
      folder(pos_x[i], pos_y[i])
    })
  }
  # More folders at the bends clear of a station, and halfway down the repo's spine
  for (l in lines) for (b in l$branches) for (j in seq_along(b)[-1]) {
    p <- b[j - 1]; bx <- pos_x[p]; by <- pos_y[b[j]] - kink
    if (by - pos_y[p] > 30) {
      out <- c(out, folder(bx, by))
      if (p == 1) out <- c(out, folder(bx, (pos_y[p] + 21 + by) / 2))
    }
  }
  c(out, pin(pos_x[here], pos_y[here]))
}

# ---- Wordmark along the lower-right edge ---------------------------------------

wordmark <- function(size = 62, inset = 78) {
  hx <- hexagon()
  mx <- (hx$x[3] + hx$x[4]) / 2; my <- (hx$y[3] + hx$y[4]) / 2
  nx <- CX - mx; ny <- CY - my; nl <- sqrt(nx^2 + ny^2)
  sprintf(paste0('<text transform="translate(%s %s) rotate(-30)" text-anchor="middle" ',
                 'font-family="Lexend, \'Helvetica Neue\', Arial, sans-serif" font-weight="600" font-size="%s" fill="%s">fromhere</text>'),
          fmt(mx + nx / nl * inset), fmt(my + ny / nl * inset), size, pal$ink)
}

# ---- Border: a line on each edge, interchanges at the corners --------------------

border <- function(pad_out = 8, width = 11, pad_in = 5) {
  k <- 2 / sqrt(3) # perpendicular to radial distance
  outer <- hexagon(); inner <- hexagon(R - (pad_out + width + pad_in) * k)
  mid <- hexagon(R - (pad_out + width / 2) * k)
  cols <- c(pal$git, pal$cyan, pal$pkg, pal$test, pal$pink, pal$doc)
  nxt <- c(2:6, 1)
  c(
    sprintf('<path d="M%s Z M%s Z" fill="%s" fill-rule="evenodd"/>', pts(outer$x, outer$y), pts(inner$x, inner$y), pal$casing),
    sprintf('<path d="M%s,%s L%s,%s" stroke="%s" stroke-width="%s"/>',
            fmt(mid$x), fmt(mid$y), fmt(mid$x[nxt]), fmt(mid$y[nxt]), cols, width),
    circle(mid$x, mid$y, 15.5, sprintf('fill="%s"', pal$casing)),
    circle(mid$x, mid$y, 9.5, sprintf('fill="#fff" stroke="%s" stroke-width="4.5"', pal$ink))
  )
}

# ---- Sticker -------------------------------------------------------------------

hx <- hexagon()
body <- c(network(), wordmark(), border())
svg <- paste0(
  sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %s %s" role="img" aria-label="fromhere hex sticker">', W, H),
  sprintf('<defs><clipPath id="hex"><polygon points="%s"/></clipPath></defs>', pts(hx$x, hx$y)),
  sprintf('<polygon points="%s" fill="%s"/>', pts(hx$x, hx$y), pal$bg),
  sprintf('<g clip-path="url(#hex)">%s</g></svg>', paste(body, collapse = ""))
)
writeLines(svg, out_file)
