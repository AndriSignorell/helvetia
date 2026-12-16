# Map tools (from bfsMaps): plotting, source note, waters, union,
# neighbours, point location.

# Name of the id column of a map returned by the geo*() functions.
.mapKey <- function(map) {
  pref <- c("gem_id", "bezirk_id", "kanton_id", "region_id")
  key <- intersect(pref, names(map))
  if (!length(key)) key <- grep("_id$", names(map), value = TRUE)
  if (!length(key))
    stop(paste("Argument 'map' has no id column (expected gem_id,",
               "bezirk_id, kanton_id, region_id, ...)."), call. = FALSE)
  key[1L]
}


.checkMap <- function(map) {
  if (!inherits(map, "sf"))
    stop("Argument 'map' must be an sf object or a unit name.", call. = FALSE)
  invisible(map)
}


# Translate ids given as canton abbreviations to the map's numeric ids.
.mapIds <- function(map, id, key) {
  if (is.character(id) && "kanton_c" %in% names(map))
    return(map[[key]][match(id, map$kanton_c)])
  id
}


# Companion layer (vegetation area or label points) of a ThemaKart map. A
# locally unpacked set may have no known year (NA): then the set is not
# named and the local set is used.
.mapCompanion <- function(map, area = "total", output = "polygon") {
  tk <- attr(map, "themakart", exact = TRUE)
  if (is.null(tk)) return(NULL)
  setYear <- if (length(tk$setYear) && !is.na(tk$setYear)) tk$setYear
  tryCatch(
    suppressMessages(geoThemakart(tk$code, date = tk$date, area = area,
                                  output = output, setYear = setYear,
                                  crs = sf::st_crs(map))),
    error = function(e) NULL)
}


# ThemaKart set year a map is based on: its own layer, or the base map of
# a map derived with combineRegions(); NULL if the map is not from
# ThemaKart, NA if the set year is unknown (local set without year).
.mapThemakartYear <- function(map) {
  tk <- attr(map, "themakart", exact = TRUE) %||%
    attr(map, "themakartBase", exact = TRUE)
  if (is.null(tk)) return(NULL)
  if (length(tk$setYear) && !is.na(tk$setYear)) tk$setYear else NA_integer_
}


# Resolve a "value or list" argument (design rules 3.3 I): the bare value,
# or a list with the value as the unnamed element or as `text`, plus
# further named elements, which must be in `allowed`.
.valueOrList <- function(x, arg, allowed) {
  if (!is.list(x)) return(list(value = x, args = list()))
  nm <- names(x) %||% rep("", length(x))
  value <- if ("text" %in% nm) x[["text"]]
           else if (any(nm == "")) x[[which(nm == "")[1L]]]
           else TRUE
  args <- x[nm != "" & nm != "text"]
  bad <- setdiff(names(args), allowed)
  if (length(bad))
    stop(sprintf("Argument '%s': unknown element(s) %s.", arg,
                 paste(sQuote(bad, FALSE), collapse = ", ")), call. = FALSE)
  list(value = value, args = args)
}


# Flexible element pattern (design rules 6.3): TRUE draws with defaults,
# FALSE/NA draws nothing, a list draws with its settings. NULL would mean
# "use the package option"; helvetia has none, so it is not accepted.
.elementSpec <- function(x, arg, defaults) {
  if (.isNone(x)) return(NULL)
  if (isTRUE(x)) return(defaults)
  if (!is.list(x))
    stop(sprintf("Argument '%s' must be TRUE, FALSE, NA or a list.", arg),
         call. = FALSE)
  bad <- setdiff(names(x), names(defaults))
  if (length(bad))
    stop(sprintf("Argument '%s': unknown element(s) %s.", arg,
                 paste(sQuote(bad, FALSE), collapse = ", ")), call. = FALSE)
  modifyList(defaults, x)
}


#' Map of Swiss Spatial Units
#'
#' Draws spatial units (municipalities, districts, cantons, regions) and
#' colours a selection of them. This is the quick way to a choropleth map
#' of municipal or cantonal statistics, and to highlight single units.
#'
#' Units not listed in `id` are drawn with the fill colour `bg` and a grey
#' border (unless `add = TRUE`). With a ThemaKart map the vegetation area
#' can be overlaid and labels are placed at the official label points;
#' otherwise at [sf::st_point_on_surface()]. ThemaKart maps get the
#' mandatory source note (see [stampBfs()]).
#'
#' The margins `mar` are set with [par()] and, unlike most graphical
#' parameters, deliberately not restored on exit: layers added afterwards
#' ([addGewaesser()], `plotMap(add = TRUE)`, [text()]) must use the same
#' plot region, which would shift if the margins changed back. Reset them
#' with `par(mar = c(5.1, 4.1, 4.1, 2.1))` before an ordinary plot.
#'
#' @param map an `sf` object from [geoGemeinde()], [geoKanton()],
#'   [geoThemakart()] etc., or a unit name passed to [geoThemakart()], e.g.
#'   `"kanton"`.
#' @param id ids of the units to colour, cantons also by abbreviation (e.g.
#'   `"ZH"`); `NULL` for all units.
#' @param main plot title; `NULL`, `""`, `NA` or `FALSE` draw none.
#' @param col fill colours, recycled along `id`.
#' @param border border colours, recycled along `id`.
#' @param lwd border line width.
#' @param bg fill colour of the units not in `id`.
#' @param labels `TRUE` to label the units in `id` with their ids, a
#'   character vector of labels along `id`, or a list holding such a value
#'   (unnamed or as `text`) and further arguments of [text()] (`cex`, `col`,
#'   `font`, `adj`, `pos`, `offset`); `FALSE` or `NA` draw none.
#' @param vegetation the vegetation area of ThemaKart maps: `TRUE` draws it
#'   with default colours, `FALSE` or `NA` draw none, a list
#'   `list(col = , border = , lwd = )` sets its style.
#' @param add logical; if `TRUE`, the map is added to the current plot.
#' @param stamp source note of ThemaKart maps, including maps derived from
#'   them with [combineRegions()]: `TRUE` draws it, `FALSE` or `NA`
#'   suppress it, a list passes arguments to [stampBfs()]. Ignored with
#'   `add = TRUE` and for maps of other sources.
#' @param mar figure margins in lines (bottom, left, top, right), see
#'   [par()]; with a title the top margin is at least 2.5 lines. `NULL`
#'   keeps the current margins. Ignored with `add = TRUE`.
#' @param ... further graphical parameters passed to [plot()] for the
#'   geometry.
#'
#' @return Invisibly, a data.frame with the id and the label coordinates
#'   `x_n`, `y_n` of the units in `id`, for use with [text()].
#'
#' @family swiss.map
#' @concept map
#' @concept choropleth
#' @seealso [addGewaesser()], [combineRegions()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' plotMap("kanton", id = c("ZH", "BE"), col = c("steelblue", "orange"),
#'         labels = TRUE)
#' addGewaesser()
#'
#' # choropleth: area of the cantons in km2
#' kt <- geoKanton()
#' km2 <- as.numeric(sf::st_area(kt)) / 1e6
#' plotMap(kt, id = kt$kanton_id,
#'         col = hcl.colors(5, "Blues 3", rev = TRUE)[cut(log10(km2), 5)])
#'
#' # a choropleth of municipal statistics (popGemeinde() and
#' # geoGemeinde() of the same stand) is shown in vignette("getting-started")
#' }
#' @export
plotMap <- function(map, id = NULL,
                    # Labels
                    main = NULL,
                    # Style
                    col = NA, border = "grey", lwd = 1, bg = "white",
                    # Features
                    labels = FALSE, vegetation = FALSE,
                    # Framework
                    add = FALSE, stamp = TRUE, mar = c(1, 1, 1, 1), ...) {
  if (is.character(map)) map <- geoThemakart(map)
  .checkMap(map)
  .checkFlag(add)
  lab <- .valueOrList(labels, "labels",
                      c("cex", "col", "font", "adj", "pos", "offset"))
  veg <- .elementSpec(vegetation, "vegetation",
                      list(col = "grey85", border = NA, lwd = lwd))
  stampSpec <- .elementSpec(stamp, "stamp",
                            list(x = NULL, y = NULL, year = NULL,
                                 text = NULL, cex = 0.6, adj = c(1, 0)))

  hasMain <- !(is.null(main) || .isNone(main) || identical(main, ""))
  if (!is.null(mar)) {
    if (!is.numeric(mar) || length(mar) != 4L || anyNA(mar) || any(mar < 0))
      stop("Argument 'mar' must be NULL or 4 non-negative numbers.",
           call. = FALSE)
    if (!add) {
      if (hasMain) mar[3L] <- max(mar[3L], 2.5)
      par(mar = mar)   # not restored, see Details
    }
  }

  key <- .mapKey(map)
  ids <- map[[key]]
  id <- .mapIds(map, id %||% ids, key)
  idx <- match(id, ids)
  if (anyNA(idx))
    warning(sprintf("Argument 'id': unit(s) %s not in the map.",
                    paste(head(id[is.na(idx)], 10), collapse = ", ")),
            call. = FALSE)
  ok <- !is.na(idx)

  fill <- rep(if (add) NA else bg, nrow(map))
  bord <- rep(if (add) NA else "grey", nrow(map))
  fill[idx[ok]] <- rep_len(col, length(id))[ok]
  bord[idx[ok]] <- rep_len(border, length(id))[ok]
  plot(sf::st_geometry(map), col = fill, border = bord, lwd = lwd,
       add = add, ...)
  if (!add) .helvetiaEnv$lastCrs <- sf::st_crs(map)   # for addGewaesser()

  if (!is.null(veg)) {
    vf <- .mapCompanion(map, area = "vegetation")
    if (is.null(vf)) {
      warning("Argument 'vegetation': no vegetation area for this map.",
              call. = FALSE)
    } else {
      j <- match(id[ok], vf[[key]])
      plot(sf::st_geometry(vf)[j[!is.na(j)]], col = veg$col,
           border = veg$border, lwd = veg$lwd, add = TRUE)
    }
  }

  xy <- .labelPoints(map, key, id[ok])
  if (!.isNone(lab$value) && !is.null(lab$value)) {
    txt <- if (isTRUE(lab$value)) id[ok] else rep_len(lab$value, length(id))[ok]
    do.call(text, c(list(x = xy$x_n, y = xy$y_n, labels = txt), lab$args))
  }

  if (!add) {
    tkYear <- .mapThemakartYear(map)
    if (!is.null(stampSpec) && !is.null(tkYear)) {
      stampSpec$year <- stampSpec$year %||% tkYear
      do.call(stampBfs, stampSpec)
    }
    if (hasMain) title(main = main)
  }
  invisible(xy)
}


.labelPoints <- function(map, key, id) {
  pts <- .mapCompanion(map, output = "point")
  if (is.null(pts)) pts <- suppressWarnings(sf::st_point_on_surface(map))
  j <- match(id, pts[[key]])
  co <- sf::st_coordinates(sf::st_geometry(pts))[j, 1:2, drop = FALSE]
  out <- data.frame(id = id, x_n = co[, 1L], y_n = co[, 2L])
  names(out)[1L] <- key
  .resetRownames(out)
}


#' Add Lakes and Rivers to a Map
#'
#' Overlays the water bodies of the ThemaKart set on the current plot. Lakes
#' and the larger rivers make a thematic map recognisable as Switzerland at
#' a glance.
#'
#' @param lakes lake size categories to draw, 1 (largest) or 2. `TRUE`
#'   (default) draws the largest lakes (category 1), `FALSE` or `NA` none.
#' @param rivers river size categories to draw, 1 (largest) to 5. `TRUE`
#'   draws the major rivers (categories 1 and 2), `FALSE` (default) or `NA`
#'   none.
#' @param col fill colour of the lakes. The default `NULL` uses a lighter,
#'   opaque variant of `border`.
#' @param border colour of the rivers and the lake shores.
#' @param lwd line width.
#' @param setYear ThemaKart set; by default the set of the last map read.
#' @param crs coordinate reference system of the current plot. The default
#'   `NULL` uses the CRS of the last map drawn with [plotMap()] (LV95 if
#'   there is none); give it explicitly when the map was drawn otherwise.
#' @param ... further graphical parameters passed to [plot()].
#'
#' @return `NULL`, invisibly.
#'
#' @family swiss.map
#' @concept map
#' @concept hydrography
#' @seealso [geoGewaesser()] for the geometries.
#' @examplesIf curl::has_internet()
#' \donttest{
#' plotMap("kanton")
#' addGewaesser()                          # largest lakes
#' addGewaesser(lakes = 1:2, rivers = TRUE) # all lakes, major rivers
#' }
#' @export
addGewaesser <- function(lakes = TRUE, rivers = FALSE, col = NULL,
                         border = "lightskyblue3", lwd = 1, setYear = NULL,
                         crs = NULL, ...) {
  lakes  <- .resolveSelection(lakes, "lakes", default = 1L, range = 1:2)
  rivers <- .resolveSelection(rivers, "rivers", default = 1:2, range = 1:5)
  if (is.null(col)) col <- .lighten(border, 0.4)
  crs <- crs %||% .helvetiaEnv$lastCrs %||% sf::st_crs(2056)
  if (length(rivers))
    plot(sf::st_geometry(geoGewaesser("fluss", rivers, setYear, crs = crs)),
         col = border, lwd = lwd, add = TRUE, ...)
  if (length(lakes))
    plot(sf::st_geometry(geoGewaesser("see", lakes, setYear, crs = crs)),
         col = col, border = border, lwd = lwd, add = TRUE, ...)
  invisible(NULL)
}


# Selection argument of the flexible pattern (design rules 6.3): TRUE gives
# the default selection, FALSE/NA none, a vector exactly these categories.
.resolveSelection <- function(x, arg, default, range) {
  if (.isNone(x)) return(integer(0))
  if (isTRUE(x)) return(default)
  if (!.isWhole(x) || !length(x) || !all(x %in% range))
    stop(sprintf(paste("Argument '%s' must be TRUE, FALSE, NA or categories",
                       "out of %s."), arg, paste(range, collapse = ", ")),
         call. = FALSE)
  as.integer(x)
}


# Source note of ThemaKart maps; without a known set year no year at all.
.bfsNote <- function(year) {
  if (is.na(year)) "Kartengrundlage:\n\u00a9 BFS, ThemaKart"
  else sprintf("Kartengrundlage:\n\u00a9 BFS, ThemaKart, %s", year)
}


# Opaque mix of a colour with white (amount = share of white).
.lighten <- function(col, amount) {
  m <- col2rgb(col) / 255
  m <- m * (1 - amount) + amount
  rgb(m[1, ], m[2, ], m[3, ])
}


#' Add the ThemaKart Source Note to a Map
#'
#' Writes the source note `"Kartengrundlage: (c) BFS, ThemaKart, <year>"`
#' into the current plot. The note is mandatory for published maps based on
#' the BFS ThemaKart geometries; [plotMap()] adds it by default.
#'
#' @param x position of the text: `"bottomright"` (default, also for
#'   `NULL`) for the lower right corner of the plot region, which works in
#'   any CRS, or an x coordinate in the CRS of the plot.
#' @param y y coordinate if `x` is numeric.
#' @param year year of the ThemaKart set. By default the set of the last
#'   map read; `NA`, or no map read, writes the note without a year rather
#'   than an invented one.
#' @param text text to use instead of the default note.
#' @param cex text size.
#' @param adj text adjustment, see [text()].
#' @param ... further arguments passed to [text()].
#'
#' @return `NULL`, invisibly.
#'
#' @family swiss.map
#' @concept map
#' @concept annotation
#' @seealso [plotMap()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' plot(sf::st_geometry(geoKanton()))
#' stampBfs()
#' }
#' @export
stampBfs <- function(x = "bottomright", y = NULL, year = NULL, text = NULL,
                     cex = 0.6, adj = c(1, 0), ...) {
  if (is.null(year)) {
    year <- .helvetiaEnv$lastSet
    if (!length(year)) year <- NA_integer_
  } else if (!(length(year) == 1L && is.na(year))) {
    year <- .asYear(year)
  }
  if (is.null(text)) text <- .bfsNote(year)
  if (is.null(x) || identical(x, "bottomright")) {
    usr <- par("usr")
    x <- usr[2L] - cex * strwidth("m")
    y <- usr[3L] + cex * strheight("m")
  } else if (!is.numeric(x) || !is.numeric(y)) {
    stop("Arguments 'x' and 'y' must be numeric coordinates.", call. = FALSE)
  }
  graphics::text(x, y, labels = text, cex = cex, adj = adj, ...)
  invisible(NULL)
}


#' Merge Spatial Units into Larger Regions
#'
#' Unions the geometries of a map by a grouping, e.g. municipalities to
#' premium regions or cantons to language areas. Use it to map any regional
#' division that is defined as a set of municipalities or cantons.
#'
#' @param map an `sf` object, e.g. from [geoGemeinde()] or [geoKanton()].
#' @param groups grouping, along the rows of `map` or, if `id` is given,
#'   along `id`; units with `NA` are left out.
#' @param id optional ids of the units `groups` refers to, cantons also by
#'   abbreviation. An id may occur repeatedly only with the same group
#'   (such duplicates are dropped); an id assigned to different groups is an
#'   error, as a unit cannot be part of two regions. Resolve such units
#'   explicitly before, e.g. the municipalities split over several premium
#'   regions (`split_l` in [praemienregion()]).
#'
#' @return An `sf` object with one row per group: the column `region_id`
#'   (the group, sorted) and the unioned geometry, in the CRS of `map`.
#'   Without any group (all `NA`) the result has no rows. Ids in `id` that
#'   are not in the map are reported by a warning and ignored. A map
#'   derived from ThemaKart geometries keeps their source metadata, and
#'   [plotMap()] adds the source note for it.
#'
#' @note Based on code by Juerg Guggenbuehl, adapted to conform to package
#'   standards.
#'
#' @family swiss.spatial
#' @concept spatial-data
#' @concept geometry
#' @seealso [praemienregion()], [raumgliederung()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' preg <- praemienregion(2023)
#' geo  <- geoGemeinde(as.Date("2023-01-01"))
#' # municipalities split over several regions: own group "mehrere"
#' preg$preg_x[preg$split_l] <- "mehrere"
#' reg  <- combineRegions(geo, preg$preg_x, id = preg$gem_id)
#' plotMap(reg)
#' }
#' @export
combineRegions <- function(map, groups, id = NULL) {
  .checkMap(map)
  key <- .mapKey(map)
  if (!is.null(id)) {
    if (length(id) != length(groups))
      stop("Arguments 'id' and 'groups' must have the same length.",
           call. = FALSE)
    idIn <- id
    id <- .mapIds(map, id, key)
    unknown <- is.na(match(id, map[[key]]))
    if (any(unknown))
      warning(sprintf("Argument 'id': unit(s) %s not in the map; ignored.",
                      paste(head(unique(idIn[unknown]), 10), collapse = ", ")),
              call. = FALSE)
    id <- id[!unknown]
    groups <- groups[!unknown]
    u <- !duplicated(data.frame(id = id, groups = groups))
    id <- id[u]
    groups <- groups[u]
    if (anyDuplicated(id)) {
      bad <- unique(id[duplicated(id)])
      stop(sprintf(paste("Argument 'groups': unit(s) %s assigned to more",
                         "than one group; resolve them explicitly."),
                   paste(head(bad, 10), collapse = ", ")), call. = FALSE)
    }
    groups <- groups[match(map[[key]], id)]
  }
  if (length(groups) != nrow(map))
    stop(paste("Argument 'groups' must have one element per row of 'map'",
               "(or use 'id')."), call. = FALSE)
  keep <- !is.na(groups)
  lev <- sort(unique(groups[keep]))
  geom <- sf::st_geometry(map)[keep]
  u <- if (length(lev)) {
    parts <- split(seq_along(geom), factor(groups[keep], levels = lev))
    sf::st_set_crs(do.call(c, lapply(parts, function(i) sf::st_union(geom[i]))),
                   sf::st_crs(map))
  } else {
    sf::st_sfc(crs = sf::st_crs(map))
  }
  out <- sf::st_sf(region_id = lev, geometry = u)
  # the provenance of the base map, not its layer: the regions have other
  # ids and label points, so attr "themakart" is not carried over
  tk <- attr(map, "themakart", exact = TRUE) %||%
    attr(map, "themakartBase", exact = TRUE)
  if (!is.null(tk)) attr(out, "themakartBase") <- list(setYear = tk$setYear)
  if (!is.null(sourceInfo(map)))
    out <- .attachSourceMetadata(out, sourceInfo(map))
  out
}


#' Find Neighbouring Spatial Units
#'
#' Finds the units sharing a boundary or a point with the given units, e.g.
#' to define comparison regions or to check spatial autocorrelation.
#'
#' @param map an `sf` object, e.g. from [geoGemeinde()].
#' @param id ids of the units whose neighbours are wanted, cantons also by
#'   abbreviation; `NULL` for all units.
#'
#' @return A data.frame with one row per pair: the id column of the map
#'   (e.g. `gem_id`) and the neighbour's id (e.g. `nb_gem_id`). A unit is
#'   not its own neighbour. For the outer neighbours of a group of units,
#'   drop the rows whose neighbour is in the group.
#'
#' @family swiss.spatial
#' @concept spatial-data
#' @concept geometry
#' @examplesIf curl::has_internet()
#' \donttest{
#' neighbours(geoKanton(), "ZH")
#' }
#' @export
neighbours <- function(map, id = NULL) {
  .checkMap(map)
  key <- .mapKey(map)
  ids <- map[[key]]
  sel <- if (is.null(id)) seq_along(ids) else match(.mapIds(map, id, key), ids)
  if (anyNA(sel))
    stop(sprintf("Argument 'id': unit(s) %s not in the map.",
                 paste(id[is.na(sel)], collapse = ", ")), call. = FALSE)
  hit <- sf::st_intersects(sf::st_geometry(map)[sel], sf::st_geometry(map))
  out <- data.frame(a = rep(ids[sel], lengths(hit)), b = ids[unlist(hit)])
  out <- out[out$a != out$b, , drop = FALSE]
  names(out) <- c(key, paste0("nb_", key))
  .resetRownames(out)
}


#' Find the Spatial Units Containing Points
#'
#' Determines the spatial unit (municipality, district, ...) containing
#' given points, or points clicked in the current map. Use it to assign
#' geocoded addresses to municipalities, or to identify a unit on a map.
#'
#' @param x,y coordinates in the CRS of `map`, in any form accepted by
#'   [xy.coords()]. With `x = NULL` the points are clicked in the current
#'   plot with [locator()]; finish with Esc or a right click.
#' @param map an `sf` object; `NULL` uses [geoGemeinde()].
#' @param nPoints maximum number of points to click.
#' @param multiple rule for points in more than one unit, i.e. on a common
#'   boundary or in overlapping units: `"first"` takes the first unit in
#'   the row order of `map`, `"na"` assigns none, `"error"` stops.
#'
#' @return A data.frame with one row per point, in input order: `x_n`,
#'   `y_n`, `n_treffer_n` (number of units containing the point) and the
#'   attributes of the assigned unit. Points outside all units and points
#'   with missing coordinates (e.g. failed [geocode()] matches) get `NA`
#'   attributes; the latter have `n_treffer_n = NA`.
#'
#' @family swiss.spatial
#' @concept spatial-data
#' @concept geocoding
#' @seealso [geocode()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' locate(2683000, 1248000)
#' if (interactive()) {   # click points, finish with Esc
#'   plotMap("kanton")
#'   locate()
#' }
#' }
#' @export
locate <- function(x = NULL, y = NULL, map = NULL, nPoints = 512,
                   multiple = c("first", "na", "error")) {
  multiple <- match.arg(multiple)
  if (is.null(map)) map <- geoGemeinde()
  .checkMap(map)
  if (is.null(x)) {
    if (!interactive())
      stop("Clicking points needs an interactive session; give 'x' and 'y'.",
           call. = FALSE)
    x <- locator(nPoints)
    if (is.null(x)) return(NULL)
  }
  xy <- xy.coords(x, y)
  pts <- data.frame(x = xy$x, y = xy$y)
  ok <- !is.na(pts$x) & !is.na(pts$y)
  n <- rep(NA_integer_, nrow(pts))
  i <- rep(NA_integer_, nrow(pts))
  if (any(ok)) {
    geom <- sf::st_as_sf(pts[ok, , drop = FALSE], coords = c("x", "y"),
                         crs = sf::st_crs(map))
    hit <- sf::st_intersects(geom, map)
    n[ok] <- lengths(hit)
    i[ok] <- vapply(hit, function(h) if (length(h)) h[1L] else NA_integer_,
                    0L)
  }
  amb <- which(n > 1L)
  if (length(amb)) {
    if (multiple == "error")
      stop(sprintf(paste("Argument 'multiple': point(s) %s lie in more than",
                         "one unit."), paste(head(amb, 10), collapse = ", ")),
           call. = FALSE)
    if (multiple == "na") i[amb] <- NA_integer_
  }
  names(pts) <- c("x_n", "y_n")
  .resetRownames(cbind(pts, n_treffer_n = n,
                       sf::st_drop_geometry(map)[i, , drop = FALSE]))
}
