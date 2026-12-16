# Changelog

## helvetia 0.2.1

- [`themakartSets()`](https://andrisignorell.github.io/helvetia/reference/themakartSets.md)
  (and thus
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md))
  reuses a cached catalogue of up to 7 days instead of querying the BFS
  data catalogue on every call; `refresh = TRUE` updates it at once, and
  an unreachable server falls back to the cached copy as before.
- Internal: the cache takes a maximum age (`maxAge`, days) instead of
  the modes “cache-first” / “remote-first”.
- [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
  gets the argument `mar`, by default narrow margins `c(1, 1, 1, 1)`
  (top at least 2.5 lines with a title); `NULL` keeps the current
  margins.

## helvetia 0.2.0

First release on CRAN. helvetia supersedes bfsMaps, which will be
archived.

### Functions

- Registers:
  [`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md),
  [`gemeindeMutationen()`](https://andrisignorell.github.io/helvetia/reference/gemeindeMutationen.md),
  [`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md)
  (experimental),
  [`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md),
  [`praemienregion()`](https://andrisignorell.github.io/helvetia/reference/praemienregion.md).
- Statistics:
  [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
  [`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
  [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md),
  [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
  [`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md).
- Standard populations:
  [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)
  (ESP 2013 and 1976, WHO 2000, Segi 1960),
  [`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)
  (Swiss population of a year).
- Geometries:
  [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoBezirk()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoKanton()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md),
  [`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md),
  [`themakartSets()`](https://andrisignorell.github.io/helvetia/reference/themakartSets.md).
- Maps and spatial tools:
  [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md),
  [`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md),
  [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md),
  [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md),
  [`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md),
  [`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md),
  [`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md).
- Sources and cache:
  [`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md),
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md),
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md).

### Migrating from bfsMaps

The ThemaKart sets are found in the BFS data catalogue and downloaded
into the cache automatically; `DownloadBfSMaps()`, `maps.csv` and the
option `bfsMaps.base` are no longer needed. An existing unpacked set can
still be used with
`options(helvetia.themakartDir = <path>, helvetia.themakartSet = <year>)`.

| bfsMaps | helvetia |
|----|----|
| `GetMap("polg.map")`, `GetMap("kant.map")`, … | `geoThemakart("gemeinde")`, [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md), [`geoKanton()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md), [`geoBezirk()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md) |
| `GetMap("kantvf.map")`, `GetMap("kant.pnt")` | `geoThemakart("kanton", area = "vegetation")`, `geoThemakart("kanton", output = "point")` |
| `PlotKant()`, `PlotBezk()`, `PlotPolg()`, `PlotGreg()`, `PlotMSRe()`, `PlotCH()` | `plotMap("kanton", ...)`, `plotMap("grossregion", ...)`, `plotMap("schweiz")` |
| `col.vf`, `border.vf` | `plotMap(vegetation = list(col = , border = ))` |
| `tmtxt` | `plotMap(stamp = )` |
| `AddLakes()`, `AddRivers()`, `AddWaters()` | `addGewaesser(lakes = , rivers = )`; data via [`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md) |
| `BfSStamp()` | [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md) |
| `CombinePolygons()`, `CombineKant()`, `CombinePolg()` | `combineRegions(map, groups, id)` |
| `PlotPremReg()` | `plotMap(combineRegions(geoGemeinde(date), preg$preg_x, preg$gem_id))` with `preg <- praemienregion(year)` |
| `Neighbours()` | [`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md) (data.frame of pairs) |
| `SwissLocator()` | [`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md) (also for given coordinates) |
| `GeoCode()` | [`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md) |
| `d.bfsrg` | [`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md) + [`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md) for any stand; premium regions via [`praemienregion()`](https://andrisignorell.github.io/helvetia/reference/praemienregion.md) |
| `kt` | [`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md) |
| `tkart` (session cache) | local cache, see [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md) |
| `PlotMapDot()` | dropped: a plain [`layout()`](https://rdrr.io/r/graphics/layout.html) call |
| `DownloadBfSMaps()` | dropped: automatic download |

Differences in behaviour:

- Premium regions are read from the BAG files on priminfo.admin.ch for
  any year from 2004, instead of a fixed snapshot of 2023.
- The stand of a layer is chosen by `date` instead of a fixed file.
- [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)
  honours `cex` and `adj` and uses the `"bottomright"` position; the
  default year is the set of the last map read instead of the current
  year.
- [`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md)
  returns all neighbours except the unit itself; `Neighbours()`
  additionally dropped all members of `id`.
- No dependency on DescTools and httr.
