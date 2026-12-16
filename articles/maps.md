# Swiss maps with helvetia

The Swiss Federal Statistical Office (BFS) publishes generalised map
geometries for most official spatial divisions every year, the ThemaKart
sets. helvetia finds the sets in the BFS data catalogue, downloads them
into the local cache and draws them with
[`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md).
This vignette shows the typical maps; it replaces the companion of the
former package bfsMaps. The mapping of the old bfsMaps functions to
helvetia is listed in the NEWS of version 0.2.0.

## Sets and stands

``` r

library(helvetia)
themakartSets()[, c("set_n", "published_d")]
#>   set_n published_d
#> 1  2020  2020-02-14
#> 2  2021  2021-02-02
#> 3  2022  2022-01-31
#> 4  2023  2023-01-31
#> 5  2024  2024-02-01
#> 6  2025  2025-02-14
#> 7  2026  2026-02-02
```

[`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)
reads a spatial unit from the most recent set; `date` selects the stand
of the boundaries and `setYear` a particular set. A previously
downloaded, unpacked set can be used with
`options(helvetia.themakartDir = <path>, helvetia.themakartSet = <year>)`.
All downloads are cached (see
[`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)),
so repeated calls need no network.
[`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
accepts the name of a unit as well as an `sf` object, and adds the
mandatory BFS source note to ThemaKart maps.

## Switzerland

``` r

plotMap("schweiz", col = "firebrick", border = NA, main = "Switzerland")
sw <- 15000; xc <- 2671975; yc <- 1200600     # LV95 coordinates
rect(xc - sw, yc - 3 * sw, xc + sw, yc + 3 * sw, col = "white", border = NA)
rect(xc - 3 * sw, yc - sw, xc + 3 * sw, yc + sw, col = "white", border = NA)
```

![plot of chunk schweiz](maps-schweiz-1.png)

plot of chunk schweiz

## Layers: municipalities, districts, cantons

A map is built from the smallest units to the largest; waters come last.
With `add = TRUE` only the borders are drawn unless colours are given.

``` r

plotMap("gemeinde", border = "grey85")
plotMap("bezirk", add = TRUE, border = "grey55")
plotMap("kanton", add = TRUE, border = "black")
addGewaesser(rivers = TRUE)
```

![plot of chunk layers](maps-layers-1.png)

plot of chunk layers

## Cantons with labels

Labels are placed at the official label points of the set.
[`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
returns them invisibly, for use with
[`text()`](https://rdrr.io/r/graphics/text.html).

``` r

kt <- geoThemakart("kanton")
plotMap(kt, col = hcl.colors(nrow(kt), "Dynamic"), border = "grey40",
        labels = list(kt$kanton_c, cex = 0.7, font = 2))
```

![plot of chunk kanton](maps-kanton-1.png)

plot of chunk kanton

## Choropleth of cantonal data

The share of the population aged 65 and over, from STATPOP. The canton
abbreviations of
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md)
match the map directly.

``` r

pop <- popKanton()
old <- tapply(pop$ch_n * (pop$age_n >= 65), pop$kanton_c, sum) /
       tapply(pop$ch_n, pop$kanton_c, sum)
br  <- pretty(old, n = 5)
cl  <- cut(old, br, include.lowest = TRUE)
pal <- hcl.colors(nlevels(cl), "Purples 3", rev = TRUE)

plotMap("kanton", id = names(old), col = pal[cl], border = "grey40",
        labels = list(names(old), cex = 0.7),
        main = sprintf("Population aged 65 and over, %d", unique(pop$jahr_n)))
addGewaesser()
legend("topleft", fill = pal, bty = "n", cex = 0.8,
       legend = sprintf("%.0f-%.0f %%", 100 * head(br, -1), 100 * br[-1]))
```

![plot of chunk choropleth](maps-choropleth-1.png)

plot of chunk choropleth

## Map and dot chart

A map shows the pattern, a dot chart the values. The two are combined
with [`layout()`](https://rdrr.io/r/graphics/layout.html).
[`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
leaves its narrow margins set, so the dot chart sets its own.

``` r

layout(matrix(1:2, nrow = 1), widths = c(2, 1))
plotMap("kanton", id = names(old), col = pal[cl], border = "grey40")
par(mar = c(4, 3, 1, 1))
dotchart(sort(old), pch = 21, bg = "grey40", cex = 0.7,
         xlab = "share aged 65+")
#> Warning in dotchart(sort(old), pch = 21, bg = "grey40", cex = 0.7, xlab = "share aged 65+"): 'x' is neither a
#> vector nor a matrix: using as.numeric(x)
abline(v = sum(pop$ch_n * (pop$age_n >= 65)) / sum(pop$ch_n), col = "grey")
```

![plot of chunk mapdot](maps-mapdot-1.png)

plot of chunk mapdot

``` r

layout(1)
```

## Other spatial divisions

Besides municipalities, districts and cantons the sets hold the greater
regions, MS regions, language areas, agglomerations, metropolitan areas,
tourism and labour market regions (see
[`?geoThemakart`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)).

``` r

metr <- geoThemakart("metropolitanraum")
cols <- hcl.colors(nrow(metr), "Set 2")
plotMap("schweiz", col = "grey95", border = "grey60",
        main = "Metropolitan areas")
plotMap(metr, add = TRUE, col = cols, border = "grey40")
addGewaesser()
legend("topleft", fill = c("grey95", cols), bty = "n", cex = 0.8,
       legend = c("outside", metr$region_x))
```

![plot of chunk metropolitan](maps-metropolitan-1.png)

plot of chunk metropolitan

``` r

plotMap("ms-region", border = "grey60", labels = list(TRUE, cex = 0.5),
        main = "MS regions")
plotMap("kanton", add = TRUE, border = "grey20")
addGewaesser(rivers = TRUE)
```

![plot of chunk msregion](maps-msregion-1.png)

plot of chunk msregion

## Municipal classifications

The regional classifications of the BFS (municipality typology, language
area, agglomerations, …) come from
[`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md).
Register, classification and geometries are taken on one stand. The wide
right margin makes room for the legend.

``` r

geo   <- geoGemeinde()
stand <- unique(geo$stand_d)
rg    <- raumgliederung(stand, typology = "GDETYP")
rg    <- rg[grepl("_9$", rg$typ_c), ]              # typology with 9 types
typ   <- factor(rg$value_x)
pal   <- hcl.colors(nlevels(typ), "Set 3")

plotMap(geo, id = rg$gem_id, col = pal[typ], border = NA,
        mar = c(1, 1, 1, 13))
plotMap("kanton", add = TRUE, border = "grey30")
addGewaesser()
usr <- par("usr")
legend(usr[2], usr[4], legend = levels(typ), fill = pal, border = NA,
       bty = "n", cex = 0.65, xpd = NA)
```

![plot of chunk typology](maps-typology-1.png)

plot of chunk typology

## Combining units into regions

[`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md)
unions units by a grouping. Here the cantons are grouped by the language
area of the majority of their municipalities; the language areas
themselves are available directly as `geoThemakart("sprachgebiet")`. The
premium regions are shown in
[`vignette("getting-started")`](https://andrisignorell.github.io/helvetia/articles/getting-started.md).

``` r

sp <- raumgliederung(stand, typology = "SPRGEB")
sp <- sp[sp$typ_c == sp$typ_c[1], ]
reg <- gemeinde(stand)
sp$kanton_c <- reg$kanton_c[match(sp$gem_id, reg$gem_id)]
tab   <- table(sp$kanton_c, sp$value_x)
major <- colnames(tab)[apply(tab, 1, which.max)]

lang <- combineRegions(geoKanton(stand), major, id = rownames(tab))
cols <- hcl.colors(nrow(lang), "Pastel 1")
plotMap(lang, col = cols, border = "grey40",
        main = "Majority language of the municipalities, by canton")
plotMap("kanton", add = TRUE, border = "grey70")
addGewaesser(border = "grey50")
legend("topleft", fill = cols, legend = lang$region_id, bty = "n", cex = 0.8)
```

![plot of chunk combine](maps-combine-1.png)

plot of chunk combine

## Vegetation area

The vegetation area leaves out the uninhabitable parts (lakes, glaciers,
rock), which gives a more realistic picture for most statistics.

``` r

plotMap("kanton", col = "wheat3", border = NA,
        vegetation = list(col = "wheat", border = NA),
        main = "Vegetation area")
#> Warning: Argument 'vegetation': no vegetation area for this map.
plotMap("kanton", add = TRUE, border = "wheat4")
addGewaesser(rivers = TRUE)
```

![plot of chunk vegetation](maps-vegetation-1.png)

plot of chunk vegetation

## Working with the geometry

The maps are `sf` objects, so all functions of sf apply. Here the area
of the cantons:

``` r

kt  <- geoKanton()
km2 <- as.numeric(sf::st_area(kt)) / 1e6
xy  <- plotMap(kt, border = "grey40",
               col = hcl.colors(9, "Blues 3", rev = TRUE)[cut(log(km2), 9)],
               main = expression(paste("Area of the cantons in ", km^2)))
addGewaesser(col = "grey90", border = "grey60")
text(xy$x_n, xy$y_n, round(km2), cex = 0.6)
```

![plot of chunk area](maps-area-1.png)

plot of chunk area

## A single canton

A map of a subset of units zooms in on it; waters outside are clipped.

``` r

gem <- geoGemeinde()
zh  <- gemeinde(unique(gem$stand_d))
zh  <- zh$gem_id[zh$kanton_c == "ZH"]
hi  <- c("Winterthur", "Uster", "Wädenswil", "Bülach")

plotMap(gem[gem$gem_id %in% zh, ], border = "grey70", main = "Canton Zurich")
plotMap(gem, id = gem$gem_id[match(hi, gem$gem_x)], add = TRUE,
        col = "steelblue", border = "white", labels = list(hi, cex = 0.7, pos = 3))
plotMap(geoKanton(), id = "ZH", add = TRUE, border = "grey30", lwd = 2)
addGewaesser(lakes = 1:2, rivers = TRUE)
```

![plot of chunk zurich](maps-zurich-1.png)

plot of chunk zurich

## Neighbours

[`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md)
returns one row per pair of adjacent units.

``` r

par(mfrow = c(1, 2))
gl <- kt$kanton_id[kt$kanton_c == "GL"]
nb <- neighbours(kt, gl)
plotMap(kt, id = c(gl, nb$nb_kanton_id), stamp = FALSE,
        col = c("steelblue", rep("grey80", nrow(nb))), main = "Glarus")

# outer neighbours of a group of municipalities: Zurich and Schlieren
grp <- c(261, 247)
nb  <- setdiff(neighbours(gem, grp)$nb_gem_id, grp)
plotMap(gem[gem$gem_id %in% c(grp, nb), ], id = c(grp, nb),
        col = c(rep("steelblue", 2), rep("grey80", length(nb))),
        border = "grey40", labels = list(TRUE, cex = 0.5),
        main = "Zurich and Schlieren")
```

![plot of chunk neighbours](maps-neighbours-1.png)

plot of chunk neighbours

``` r

par(mfrow = c(1, 1))
```

## Locating points

[`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md)
assigns coordinates to the units containing them, e.g. geocoded
addresses (see
[`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md))
or points in data cleaning. Called without coordinates after a map is
drawn, it lets you click the points.

``` r

loc <- locate(x = c(2782783, 2761412, 2784192, 2714275),
              y = c(1185993, 1176112, 1152424, 1175027))
loc[, c("x_n", "y_n", "gem_id", "gem_x")]
#>       x_n     y_n gem_id       gem_x
#> 1 2782783 1185993   3851       Davos
#> 2 2761412 1176112   3506 Vaz/Obervaz
#> 3 2784192 1152424   3787  St. Moritz
#> 4 2714275 1175027   3985     Sumvitg
```

``` r

gr <- gemeinde(unique(gem$stand_d))
gr <- gr$gem_id[gr$kanton_c == "GR"]
plotMap(gem[gem$gem_id %in% gr, ], id = loc$gem_id, col = "steelblue",
        border = "grey80", main = "Grisons")
points(loc$x_n, loc$y_n, pch = 21, bg = "firebrick", col = "white")
text(loc$x_n, loc$y_n, loc$gem_x, pos = 4, cex = 0.7, font = 2)
```

![plot of chunk grisons](maps-grisons-1.png)

plot of chunk grisons
