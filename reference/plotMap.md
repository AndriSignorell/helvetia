# Map of Swiss Spatial Units

Draws spatial units (municipalities, districts, cantons, regions) and
colours a selection of them. This is the quick way to a choropleth map
of municipal or cantonal statistics, and to highlight single units.

## Usage

``` r
plotMap(
  map,
  id = NULL,
  main = NULL,
  col = NA,
  border = "grey",
  lwd = 1,
  bg = "white",
  labels = FALSE,
  vegetation = FALSE,
  add = FALSE,
  stamp = TRUE,
  mar = c(1, 1, 1, 1),
  ...
)
```

## Arguments

- map:

  an `sf` object from
  [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoKanton()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)
  etc., or a unit name passed to
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md),
  e.g. `"kanton"`.

- id:

  ids of the units to colour, cantons also by abbreviation (e.g.
  `"ZH"`); `NULL` for all units.

- main:

  plot title; `NULL`, `""`, `NA` or `FALSE` draw none.

- col:

  fill colours, recycled along `id`.

- border:

  border colours, recycled along `id`.

- lwd:

  border line width.

- bg:

  fill colour of the units not in `id`.

- labels:

  `TRUE` to label the units in `id` with their ids, a character vector
  of labels along `id`, or a list holding such a value (unnamed or as
  `text`) and further arguments of
  [`text()`](https://rdrr.io/r/graphics/text.html) (`cex`, `col`,
  `font`, `adj`, `pos`, `offset`); `FALSE` or `NA` draw none.

- vegetation:

  the vegetation area of ThemaKart maps: `TRUE` draws it with default
  colours, `FALSE` or `NA` draw none, a list
  `list(col = , border = , lwd = )` sets its style.

- add:

  logical; if `TRUE`, the map is added to the current plot.

- stamp:

  source note of ThemaKart maps, including maps derived from them with
  [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md):
  `TRUE` draws it, `FALSE` or `NA` suppress it, a list passes arguments
  to
  [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md).
  Ignored with `add = TRUE` and for maps of other sources.

- mar:

  figure margins in lines (bottom, left, top, right), see
  [`par()`](https://rdrr.io/r/graphics/par.html); with a title the top
  margin is at least 2.5 lines. `NULL` keeps the current margins.
  Ignored with `add = TRUE`.

- ...:

  further graphical parameters passed to
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for the
  geometry.

## Value

Invisibly, a data.frame with the id and the label coordinates `x_n`,
`y_n` of the units in `id`, for use with
[`text()`](https://rdrr.io/r/graphics/text.html).

## Details

Units not listed in `id` are drawn with the fill colour `bg` and a grey
border (unless `add = TRUE`). With a ThemaKart map the vegetation area
can be overlaid and labels are placed at the official label points;
otherwise at
[`sf::st_point_on_surface()`](https://r-spatial.github.io/sf/reference/geos_unary.html).
ThemaKart maps get the mandatory source note (see
[`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)).

The margins `mar` are set with
[`par()`](https://rdrr.io/r/graphics/par.html) and, unlike most
graphical parameters, deliberately not restored on exit: layers added
afterwards
([`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md),
`plotMap(add = TRUE)`, [`text()`](https://rdrr.io/r/graphics/text.html))
must use the same plot region, which would shift if the margins changed
back. Reset them with `par(mar = c(5.1, 4.1, 4.1, 2.1))` before an
ordinary plot.

## See also

[`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md),
[`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md).

Other swiss.map:
[`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md),
[`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)

## Examples

``` r
# \donttest{
plotMap("kanton", id = c("ZH", "BE"), col = c("steelblue", "orange"),
        labels = TRUE)
addGewaesser()


# choropleth: area of the cantons in km2
kt <- geoKanton()
km2 <- as.numeric(sf::st_area(kt)) / 1e6
plotMap(kt, id = kt$kanton_id,
        col = hcl.colors(5, "Blues 3", rev = TRUE)[cut(log10(km2), 5)])


# a choropleth of municipal statistics (popGemeinde() and
# geoGemeinde() of the same stand) is shown in vignette("getting-started")
# }
```
