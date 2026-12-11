# helvetia 0.1.9

Compliance with the suite design rules 0.7.6. All changes are breaking.

* Flexible arguments (rules 6.3): `FALSE` and `NA` mean "nothing", `NULL`
  no longer does. `plotMap(vegetation = , stamp = )` reject `NULL`;
  `labels` and `main` also accept `NA`.
* `addGewaesser(lakes = TRUE, rivers = FALSE)`: `TRUE` draws the default
  selection (lakes: category 1; rivers: categories 1 and 2), `FALSE` or
  `NA` none, a vector exactly these categories. Before, the defaults were
  `lakes = 1, rivers = 1:5` and `NULL` meant none. Invalid categories are
  an error.
* Data columns carry a type suffix (rules 3.4): `x`, `y` are now `x_n`,
  `y_n` in `geocode()`, `locate()` and the return value of `plotMap()`;
  `themakartSets()` returns `url_x` instead of `url`; `arealGemeinde()`
  returns `area_ha_n` instead of `area_ha` (and `diff_ha_n` in the
  attribute `"sumCheck"`).
* `combineRegions()` returns the group in `region_id` instead of `groups`,
  like the regions of `geoThemakart()`.
* Codes the package defines are kebab-case (rules 3.4): the standards of
  `stdPop()` are `"esp-2013"`, `"esp-1976"`, `"who-2000"`, `"segi-1960"`
  (were `"ESP2013"`, ...); `stdPopCH()` gives `standard_c = "ch-2024"`
  (was `"CH2024"`). This applies to `standard` and `breaks` as well.
* `geoGemeinde()`, `geoBezirk()` and `geoKanton()` default to
  `crs = 2056`, like `geoThemakart()` and `geoGewaesser()`; the default is
  visible in the signature instead of behind `NULL`.
* Concepts from the suite vocabulary only: `standardization` (was
  `standardisation`); `mortality` dropped from `popBalance()`.
* The package overview lists `popKanton()`, `stdPop()` and `stdPopCH()`.

# helvetia 0.1.7

* New `stdPop()`: standard populations for direct age-standardisation,
  shipped with the package: European Standard Population 2013 (Eurostat,
  default) and 1976, WHO World Standard 2000--2025 and Segi 1960. Columns
  `age_from_n`, `age_to_n` (`NA` for the open top class), `weight_n` as
  published and `prop_n` (normalised; the WHO weights add up to 100 035).
* New `stdPopCH()`: the Swiss permanent resident population of a year
  (sum of `popKanton()` over the cantons) as standard population, by age
  or by sex and age, weights scaled to 100 000.
* Both take `breaks` to merge age classes (never split), given as lower
  bounds or as the name of a standard, e.g. `stdPopCH(2024, breaks =
  "ESP2013")` or `stdPop("ESP2013", breaks = "ESP1976")` for a top class 85+.

# helvetia 0.1.3

* New `popBalance()`: the demographic balance of Switzerland by year,
  nationality, sex and age from the BFS cube `px-x-0102020000_103`
  (1971 onwards). Default are the deaths; the other components (live
  births, migration, naturalisations, population on 1 January and
  31 December, ...) are selected with `component`. The age is read from the
  value labels (the codes of the cube are shifted), the open class
  "99 Jahre und mehr" is flagged in `age_open_l`, events without age are
  kept with `age_n = NA`.

# helvetia 0.1.1

## Source metadata (second review)

* `popGemeinde()`: an unreadable spatial reference gives `gem_stand_d = NA`
  with a warning, as documented (it used to fail in the key check). Such
  results and their metadata are not cached.
* `popGemeinde()` never labels new data with an older, unverified stand:
  metadata and spatial reference are cached as one unit, and if only a
  cached copy of the metadata is available, only year blocks cached with
  that stand are returned.
* Cached cube metadata carry a format version; entries of 0.1.0 (without
  spatial reference) are ignored instead of failing.
* Whole-number arguments reject `Inf` and values outside the integer range.

## Hardening after the first review

* `popGemeinde()` returns `gem_stand_d`, the municipality stand of the cube
  ("Raumbezug"), read from the BFS table page; the counts refer to
  31 December of `jahr_n`, the municipalities to `gem_stand_d`. Years and
  ids must be whole numbers.
* `sourceInfo()` keeps the original download time per cached block and the
  PXWeb POST selections (`query`).
* `combineRegions()` stops if a unit is assigned to different groups;
  identical duplicates are dropped.
* `cacheClear()`/`cacheList()` accept only the known source names.
* `arealGemeinde()`: duplicated raw observations are an error; incomplete
  class sums are reported as not checkable (`attr(, "sumCheck")`); the cache
  key includes the region codelist (municipality stand).
* ThemaKart: a refresh replaces the cached set only after a verified
  download; layers without id column or with conflicting duplicate ids are
  an error, multipart rows are unioned.
* `locate()` keeps points with missing coordinates, reports `n_treffer_n`
  and has `multiple = c("first", "na", "error")`.
* `addGewaesser()` follows the CRS of the last map drawn (or `crs`);
  `stampBfs()` defaults to `"bottomright"`.
* HTTP requests use explicit timeouts (options `helvetia.connectTimeout`,
  `helvetia.timeout`) and retry on connection errors.

# helvetia 0.1.0

First version.

* Registers: `gemeinde()`, `gemeindeMutationen()`, `raumgliederung()`
  (experimental), `praemienregion()`, `kanton()`.
* Statistics: `popGemeinde()`, `arealGemeinde()`, `noas()`.
* Geometries: `geoGemeinde()`, `geoBezirk()`, `geoKanton()`,
  `geoThemakart()`, `geoGewaesser()`, `themakartSets()`.
* Maps and spatial tools: `plotMap()`, `addGewaesser()`, `stampBfs()`,
  `combineRegions()`, `neighbours()`, `locate()`, `geocode()`.
* Sources: `sourceInfo()`, `cacheList()`, `cacheClear()`.

Names and signatures follow the suite's design rules (v0.7.1):
lowerCamelCase functions and arguments, kebab-case enum values, one
`@family` and two to four `@concept` tags per topic.

## Integration of bfsMaps

helvetia supersedes bfsMaps (1.99.4). The ThemaKart sets are found in the
BFS data catalogue and downloaded into the cache automatically;
`DownloadBfSMaps()`, `maps.csv` and the option `bfsMaps.base` are no longer
needed. An existing unpacked set can still be used with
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

Behavioural changes compared to bfsMaps:

* Premium regions are read from the BAG files on priminfo.admin.ch for any
  year from 2004, instead of a fixed snapshot of 2023.
* `stampBfs()` honours `cex` and `adj` and uses the `"bottomright"`
  position (both were ignored in `BfSStamp()`); the default year is the set
  of the last map read instead of the current year.
* The stand of a layer is chosen by `date` instead of a fixed file.
* `neighbours()` returns all neighbours except the unit itself;
  `Neighbours()` additionally dropped all members of `id`.
* No dependency on DescTools and httr any more.
