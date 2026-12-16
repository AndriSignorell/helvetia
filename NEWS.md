# helvetia 0.2.1

* `themakartSets()` (and thus `geoThemakart()`) reuses a cached catalogue
  of up to 7 days instead of querying the BFS data catalogue on every
  call; `refresh = TRUE` updates it at once, and an unreachable server
  falls back to the cached copy as before.
* Internal: the cache takes a maximum age (`maxAge`, days) instead of the
  modes "cache-first" / "remote-first".
* `plotMap()` gets the argument `mar`, by default narrow margins
  `c(1, 1, 1, 1)` (top at least 2.5 lines with a title); `NULL` keeps
  the current margins.


# helvetia 0.2.0

First release on CRAN. helvetia supersedes bfsMaps, which will be
archived.

## Functions

* Registers: `gemeinde()`, `gemeindeMutationen()`, `raumgliederung()`
  (experimental), `kanton()`, `praemienregion()`.
* Statistics: `popGemeinde()`, `popKanton()`, `popBalance()`,
  `arealGemeinde()`, `noas()`.
* Standard populations: `stdPop()` (ESP 2013 and 1976, WHO 2000,
  Segi 1960), `stdPopCH()` (Swiss population of a year).
* Geometries: `geoGemeinde()`, `geoBezirk()`, `geoKanton()`,
  `geoThemakart()`, `geoGewaesser()`, `themakartSets()`.
* Maps and spatial tools: `plotMap()`, `addGewaesser()`, `stampBfs()`,
  `combineRegions()`, `neighbours()`, `locate()`, `geocode()`.
* Sources and cache: `sourceInfo()`, `cacheList()`, `cacheClear()`.

## Migrating from bfsMaps

The ThemaKart sets are found in the BFS data catalogue and downloaded into
the cache automatically; `DownloadBfSMaps()`, `maps.csv` and the option
`bfsMaps.base` are no longer needed. An existing unpacked set can still be
used with
`options(helvetia.themakartDir = <path>, helvetia.themakartSet = <year>)`.

| bfsMaps | helvetia |
|---|---|
| `GetMap("polg.map")`, `GetMap("kant.map")`, ... | `geoThemakart("gemeinde")`, `geoGemeinde()`, `geoKanton()`, `geoBezirk()` |
| `GetMap("kantvf.map")`, `GetMap("kant.pnt")` | `geoThemakart("kanton", area = "vegetation")`, `geoThemakart("kanton", output = "point")` |
| `PlotKant()`, `PlotBezk()`, `PlotPolg()`, `PlotGreg()`, `PlotMSRe()`, `PlotCH()` | `plotMap("kanton", ...)`, `plotMap("grossregion", ...)`, `plotMap("schweiz")` |
| `col.vf`, `border.vf` | `plotMap(vegetation = list(col = , border = ))` |
| `tmtxt` | `plotMap(stamp = )` |
| `AddLakes()`, `AddRivers()`, `AddWaters()` | `addGewaesser(lakes = , rivers = )`; data via `geoGewaesser()` |
| `BfSStamp()` | `stampBfs()` |
| `CombinePolygons()`, `CombineKant()`, `CombinePolg()` | `combineRegions(map, groups, id)` |
| `PlotPremReg()` | `plotMap(combineRegions(geoGemeinde(date), preg$preg_x, preg$gem_id))` with `preg <- praemienregion(year)` |
| `Neighbours()` | `neighbours()` (data.frame of pairs) |
| `SwissLocator()` | `locate()` (also for given coordinates) |
| `GeoCode()` | `geocode()` |
| `d.bfsrg` | `gemeinde()` + `raumgliederung()` for any stand; premium regions via `praemienregion()` |
| `kt` | `kanton()` |
| `tkart` (session cache) | local cache, see `cacheList()` |
| `PlotMapDot()` | dropped: a plain `layout()` call |
| `DownloadBfSMaps()` | dropped: automatic download |

Differences in behaviour:

* Premium regions are read from the BAG files on priminfo.admin.ch for any
  year from 2004, instead of a fixed snapshot of 2023.
* The stand of a layer is chosen by `date` instead of a fixed file.
* `stampBfs()` honours `cex` and `adj` and uses the `"bottomright"`
  position; the default year is the set of the last map read instead of
  the current year.
* `neighbours()` returns all neighbours except the unit itself;
  `Neighbours()` additionally dropped all members of `id`.
* No dependency on DescTools and httr.
