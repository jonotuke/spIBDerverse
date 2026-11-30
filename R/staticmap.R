#' Expand a line by given amount
#'
#' @param x 2 vector with left and right point of a line
#' @param k amount to increase by
#'
#' @returns 2 vector of new left and right point
#'
expand_line <- function(x, k = 0.1) {
  L <- x[2] - x[1]
  x[1] <- x[1] - k * L
  x[2] <- x[2] + k * L
  return(x)
}
#' Given a bounding box, increase the lat and long by given amounts
#'
#' @param bb bounding box (left, bottom, right, top)
#' @param x_adj lon adjust
#' @param y_adj lat adjust
#'
#' @returns new bounding box
#'
convert_bb <- function(bb, x_adj = 0.1, y_adj = 0.1) {
  bb[c(1, 3)] <- expand_line(c(bb[1], bb[3]), x_adj)
  bb[c(2, 4)] <- expand_line(c(bb[2], bb[4]), y_adj)
  bb
}
#' convert bb to be square
#'
#' @param bb bounding box
#' @param asp aspect ratio, default 1
#'
#' @returns adjusted BB
convert_bb_asp <- function(bb, asp = 1) {
  w <- bb[3] - bb[1]
  h <- bb[4] - bb[2]
  if (w < h) {
    x_adj <- asp * h / w
    y_adj <- 0.1
  } else {
    y_adj <- h / (asp * w)
    x_adj <- 0.1
  }
  convert_bb(bb, x_adj, y_adj)
}
#' Adjust BB for network work sf object
#'
#' @param network_sf network sf objects
#' @param asp aspect ratio
#'
#' @returns same network sf with adjusted aspect ration
#'
#' @noRd
add_convert_bb_adj <- function(network_sf, asp = 1) {
  nodes_sf <- network_sf$nodes_sf
  bb <- sf::st_bbox(network_sf$nodes_sf)
  new_bb <- convert_bb_asp(bb, asp = asp)
  attr(sf::st_geometry(network_sf$nodes_sf), "bbox") <- new_bb
  attr(sf::st_geometry(network_sf$edges_sf), "bbox") <- new_bb
  network_sf
}
# HELPERS ----

# Numeric longitude/latitude of every node.
get_node_coords <- function(g, lat = "lat", long = "long") {
  check_columns(
    stats::setNames(nm = igraph::vertex_attr_names(g)),
    c(long, lat)
  )
  list(
    lon = as.numeric(igraph::vertex_attr(g, long)),
    lat = as.numeric(igraph::vertex_attr(g, lat))
  )
}

# Widen a range by `pad` (a fraction of its width), optionally round it
# outwards to `digits` decimals, and clamp it to `limits`.
pad_range <- function(r, pad = 0.05, digits = NULL, limits = c(-Inf, Inf)) {
  d <- diff(r)
  r <- if (d == 0) {
    r + c(-0.01, 0.01) # single point / all nodes in one spot
  } else {
    r + c(-1, 1) * d * pad
  }
  if (!is.null(digits)) {
    m <- 10^digits
    r <- c(floor(r[1] * m), ceiling(r[2] * m)) / m
  }
  c(max(r[1], limits[1]), min(r[2], limits[2]))
}

# Number of map tiles needed to cover bounding box `bb` at `zoom`, using
# the standard slippy-map tile scheme. Only used to tell the user how big
# the download is.
count_map_tiles <- function(bb, zoom) {
  n <- 2^zoom
  lon_to_x <- function(lon) floor((lon + 180) / 360 * n)
  lat_to_y <- function(lat) {
    lat <- pmin(pmax(lat, -85.0511), 85.0511) * pi / 180
    floor((1 - log(tan(lat) + 1 / cos(lat)) / pi) / 2 * n)
  }
  x <- pmin(pmax(lon_to_x(c(bb[["left"]], bb[["right"]])), 0), n - 1)
  y <- pmin(pmax(lat_to_y(c(bb[["bottom"]], bb[["top"]])), 0), n - 1)
  (abs(diff(x)) + 1) * (abs(diff(y)) + 1)
}

#' Longitude and latitude extent of a network
#'
#' The box plot_staticmap() draws when no ranges are supplied. Used by the
#' Shiny module to fill in the range inputs.
#'
#' @inheritParams plot_staticmap
#' @param digits If not `NULL`, round the range outwards to this many
#'   decimals, so no node falls outside it.
#' @return A list with length-2 numeric vectors `lon` and `lat`.
#' @noRd
node_coord_range <- function(
  g,
  lat = "lat",
  long = "long",
  pad = 0.05,
  digits = NULL
) {
  xy <- get_node_coords(g, lat, long)
  if (all(is.na(xy$lon)) || all(is.na(xy$lat))) {
    stop("`lat`/`long` contain no numeric values.", call. = FALSE)
  }
  list(
    lon = pad_range(range(xy$lon, na.rm = TRUE), pad, digits, c(-180, 180)),
    lat = pad_range(range(xy$lat, na.rm = TRUE), pad, digits, c(-90, 90))
  )
}

#' Plot a network on a static Stadia map
#'
#' Draws the network with [plot_network()] using a geographic layout, then
#' places a Stadia map tile underneath it. All styling (edges, nodes, labels,
#' palettes, ...) is handled by `plot_network()`, so any changes made there
#' carry through automatically.
#'
#' @param g An igraph network.
#' @param key Stadia API key. See <https://stadiamaps.com>.
#' @param lat,long Vertex attributes holding latitude and longitude.
#' @param zoom Stadia tile zoom.
#' @param maptype Stadia map tile type.
#' @param lon_range,lat_range Optional length-2 vectors. If both are supplied,
#'   the network is filtered to nodes inside this box and the map is cropped
#'   to it.
#' @param pad Fraction of the node extent added around the edges of the map
#'   when `lon_range`/`lat_range` are not supplied.
#' @param jitter Maximum random shift (in degrees) applied to each node's
#'   position, so nodes in the same place don't overlap. Passed to
#'   [plot_network()], so it is applied after filtering by
#'   `lon_range`/`lat_range`. When the ranges are not supplied, the map is
#'   widened by `jitter` on each side so no jittered node is cropped.
#' @param seed Random seed passed to [plot_network()] (used for the jitter).
#' @param country_lines Add country lines
#'   `FALSE` (default) adds none, `TRUE` adds the `"stamen_toner_lines"`
#'   layer, or give a lines layer by name: `"stamen_toner_lines"` or
#'   `"stamen_terrain_lines"`.
#' @param theme Plot theme: "minimal", "black white", "void", or "blank"
#'   (keeps the theme from `plot_network()`).
#' @param progress Optional function called as `progress(value, detail)` while
#'   the map is built, with `value` between 0 and 1 and `detail` a short
#'   description of the current step. Used by the Shiny module to drive a
#'   progress bar; `NULL` (default) reports nothing.
#' @param ... Further arguments passed to [plot_network()], e.g. `fill`,
#'   `shape`, `edge`, `label`, `node_size`, `pal`.
#'
#' @return A ggplot object, or `NULL` (invisibly) if no key is given.
#' @export
#'
#' @examples
#' \dontrun{
#' plot_staticmap(example_network, key = my_key, zoom = 11, fill = "site")
#'
#' # Continental scale, with country boundaries
#' plot_staticmap(
#'   europe_network,
#'   key = my_key,
#'   zoom = 4,
#'   country_lines = TRUE,
#'   fill = "region",
#'   label = "site"
#' )
#' }
plot_staticmap <- function(
  g,
  key = NULL,
  lat = "lat",
  long = "long",
  zoom = 5,
  maptype = "stamen_terrain",
  lon_range = NULL,
  lat_range = NULL,
  pad = 0.05,
  jitter = 0,
  seed = 2026,
  country_lines = FALSE,
  theme = "minimal",
  progress = NULL,
  ...
) {
  report <- function(value, detail) {
    if (is.function(progress)) progress(value, detail)
  }

  # KEY ----
  if (is_none(key)) {
    message("You need a stadia map key to use this. See https://stadiamaps.com")
    return(invisible(NULL))
  }

  # COUNTRY LINES ----
  lines_types <- c("stamen_toner_lines", "stamen_terrain_lines")
  if (isTRUE(country_lines)) {
    country_lines <- lines_types[1]
  } else if (isFALSE(country_lines) || is.null(country_lines)) {
    country_lines <- NULL
  } else {
    country_lines <- match.arg(country_lines, lines_types)
  }

  # FILTER ----
  use_ranges <- !is.null(lat_range) && !is.null(lon_range)
  if (use_ranges) {
    xy <- get_node_coords(g, lat, long)
    keep <- xy$lon >= min(lon_range) &
      xy$lon <= max(lon_range) &
      xy$lat >= min(lat_range) &
      xy$lat <= max(lat_range)
    g <- igraph::induced_subgraph(g, which(keep %in% TRUE))
    if (igraph::vcount(g) == 0) {
      stop("No nodes fall inside `lon_range` / `lat_range`.", call. = FALSE)
    }
  }

  # BOUNDING BOX ----
  # Jitter is applied inside plot_network(), so the auto box is computed on
  # the un-jittered positions and widened by `jitter` to keep every node in.
  if (!use_ranges) {
    rng <- node_coord_range(g, lat, long, pad = pad)
    lon_range <- pmin(pmax(rng$lon + c(-1, 1) * jitter, -180), 180)
    lat_range <- pmin(pmax(rng$lat + c(-1, 1) * jitter, -90), 90)
  }
  BB <- c(
    left = min(lon_range),
    bottom = min(lat_range),
    right = max(lon_range),
    top = max(lat_range)
  )

  # TILES ----
  # Downloading is the slow part, so it gets most of the progress bar:
  # 0.1 -> 0.8, split evenly between the background and any border lines.
  ggmap::register_stadiamaps(key = key, write = FALSE)
  n_tiles <- count_map_tiles(BB, zoom)
  n_layers <- if (is.null(country_lines)) 1 else 2
  step <- 0.7 / n_layers

  report(
    0.1,
    sprintf(
      "Downloading map background (%d tile%s at zoom %d)",
      n_tiles,
      if (n_tiles == 1) "" else "s",
      zoom
    )
  )
  tile <- ggmap::get_stadiamap(BB, zoom = zoom, maptype = maptype)
  map_layers <- list(ggmap::inset_ggmap(tile))

  if (!is.null(country_lines)) {
    report(
      0.1 + step,
      sprintf(
        "Downloading country borders (%d tile%s)",
        n_tiles,
        if (n_tiles == 1) "" else "s"
      )
    )
    lines_tile <- ggmap::get_stadiamap(BB, zoom = zoom, maptype = country_lines)
    map_layers <- c(map_layers, list(ggmap::inset_ggmap(lines_tile)))
  }

  # NETWORK ----
  report(0.8, "Drawing the network")
  p <- plot_network(
    g,
    seed = seed,
    lat = lat,
    long = long,
    jitter = jitter,
    ...
  )

  # Put the map (and any boundary lines) underneath every layer
  # plot_network() created
  p$layers <- c(map_layers, p$layers)

  # Crop to the bounding box (replaces plot_network's coord_quickmap)
  p <- suppressMessages(
    p +
      ggplot2::coord_quickmap(
        xlim = unname(BB[c("left", "right")]),
        ylim = unname(BB[c("bottom", "top")]),
        expand = FALSE
      )
  )

  # EXTRAS ----
  if (theme != "blank") {
    p <- p +
      switch(
        theme,
        "black white" = ggplot2::theme_bw(),
        "void" = ggplot2::theme_void(),
        ggplot2::theme_minimal()
      ) +
      ggplot2::labs(x = "Longitude", y = "Latitude")
  }

  report(1, "Done")
  p
}
