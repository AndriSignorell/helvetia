# Changelog

## helvetia 0.1.11

Fixes from the second review.

- Attributes the package sets are read with `exact = TRUE`. With partial
  matching, `attr(map, "themakart")` returned the attribute
  `themakartBase` of a map derived with
  [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md),
  so that
  [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
  looked for label points and the vegetation area of the base map. The
  tests now run with `warnPartialMatchAttr`, `warnPartialMatchDollar`
  and `warnPartialMatchArgs`.
- [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  and
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  accept only the version directories each source writes
  (e.g. `pxweb/px-x-*`, `area/2013_18`, `themakart/2023`) and, for
  ThemaKart, only `set.zip`, `set.rds` and `index.rds`. A file such as
  `area/analysis/my-model.rds` is no longer taken for a cache entry.
- ThemaKart stand search: older sets are searched as long as they can
  hold a later stand than the one found (a set holds no stand after the
  end of its year). A set that cannot be read, e.g. offline and not
  cached, is skipped with a warning naming it instead of ending the
  search.
- The ThemaKart archive is downloaded to a unique temporary file and its
  metadata written atomically, as the other cache entries.

## helvetia 0.1.10

Fixes from the code review of 0.1.9.

### Data safety

- [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  and
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  touch only files helvetia writes itself: `<source>/<version>/*.rds`
  for the known sources and the ThemaKart archives
  `themakart/<set>/set.zip` (now also listed). Other files in the cache
  directory or its source folders are left alone; symbolic links are not
  followed. Before,
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  removed every file below the cache directory, which with
  `options(helvetia.cacheDir = ".")` could hit unrelated work.
- Cache entries are written to a temporary file and moved into place;
  downloads use a unique partial file. Concurrent sessions no longer
  read half-written entries or collide on `.part` files.
- [`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md)
  no longer reports the address in error messages (it was part of the
  request URL and could be echoed in the response): only host, HTTP
  status and position in `x`. The help states that every address is sent
  to api3.geo.admin.ch; the example of patients is removed.

### Validation

- [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md)
  checks every year block for completeness and consistency before
  caching and when reading it, as
  [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md)
  does: requested year, columns, known codes, open age class, unique key
  and one row per component, nationality, sex and age. An incomplete
  block or one of another year is an error and is not cached; a failed
  refresh keeps a valid cached block.
- Multiple selections are matched element by element:
  `stdPop(c("esp-2013", "esp-2103"))` and
  `popBalance(component = c("deaths", "birhts"))` (also `nationality`)
  are errors naming the argument and the unknown values. Before,
  `match.arg(several.ok = TRUE)` silently dropped them. Unambiguous
  abbreviations still work; duplicates are dropped. Duplicate years in
  [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md)
  are dropped as in
  [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md).
- Date arguments must be exactly `"YYYY-MM-DD"` and a valid calendar
  date. `"01-02-2024"` was read as the year 1, trailing text was
  ignored.
- `noas(cache = NA)` and `noas(refresh = 1)` are argument errors instead
  of falling back to the shipped copy with a message about an
  unreachable source.
- PXWeb metadata whose codes and labels differ in length are an error
  naming the variable.

### Cache formats

- [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md)
  results are cached under a format version and checked for the current
  columns; entries written before the renaming to `area_ha_n` are not
  read.
- The cached ThemaKart index is checked for `url_x` and source metadata;
  an index of an older version is not used as offline fallback.

### Maps

- [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)
  (and thus
  [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md)
  etc.) searches the set of the year of `date` and all newer sets for
  the most recent stand on or before `date`, stopping at an exact match;
  the older sets only if none holds such a stand. Before, it took the
  first set with any matching stand. The set catalogue is read once per
  search.
- [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md)
  returns an empty `sf` in the CRS of the map when all groups are `NA`,
  warns about ids not in the map, and keeps the source metadata.
  [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
  adds the ThemaKart source note to maps derived this way.
- A locally unpacked set without known year:
  [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md)
  no longer fails on the source note, which is then written without a
  year;
  [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)
  never invents the current year.
- [`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md)
  reports the time and checksum of the original download.
- [`themakartSets()`](https://andrisignorell.github.io/helvetia/reference/themakartSets.md)
  carries source metadata.

### Other

- `stdPopCH(population = "non-permanent")` has the code
  `"ch-YYYY-non-permanent"`, so it cannot be confused with the permanent
  population after a merge.
- Examples (help, README, vignette) aggregate with
  `na.action = na.pass`, report events without age apart, and join the
  standard population from the standard side.

## helvetia 0.1.9

Compliance with the suite design rules 0.7.6. All changes are breaking.

- Flexible arguments (rules 6.3): `FALSE` and `NA` mean “nothing”,
  `NULL` no longer does. `plotMap(vegetation = , stamp = )` reject
  `NULL`; `labels` and `main` also accept `NA`.
- `addGewaesser(lakes = TRUE, rivers = FALSE)`: `TRUE` draws the default
  selection (lakes: category 1; rivers: categories 1 and 2), `FALSE` or
  `NA` none, a vector exactly these categories. Before, the defaults
  were `lakes = 1, rivers = 1:5` and `NULL` meant none. Invalid
  categories are an error.
- Data columns carry a type suffix (rules 3.4): `x`, `y` are now `x_n`,
  `y_n` in
  [`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md),
  [`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md)
  and the return value of
  [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md);
  [`themakartSets()`](https://andrisignorell.github.io/helvetia/reference/themakartSets.md)
  returns `url_x` instead of `url`;
  [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md)
  returns `area_ha_n` instead of `area_ha` (and `diff_ha_n` in the
  attribute `"sumCheck"`).
- [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md)
  returns the group in `region_id` instead of `groups`, like the regions
  of
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md).
- Codes the package defines are kebab-case (rules 3.4): the standards of
  [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)
  are `"esp-2013"`, `"esp-1976"`, `"who-2000"`, `"segi-1960"` (were
  `"ESP2013"`, …);
  [`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)
  gives `standard_c = "ch-2024"` (was `"CH2024"`). This applies to
  `standard` and `breaks` as well.
- [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoBezirk()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md)
  and
  [`geoKanton()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md)
  default to `crs = 2056`, like
  [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)
  and
  [`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md);
  the default is visible in the signature instead of behind `NULL`.
- Concepts from the suite vocabulary only: `standardization` (was
  `standardisation`); `mortality` dropped from
  [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md).
- The package overview lists
  [`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
  [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)
  and
  [`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md).

## helvetia 0.1.7

- New
  [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md):
  standard populations for direct age-standardisation, shipped with the
  package: European Standard Population 2013 (Eurostat, default) and
  1976, WHO World Standard 2000–2025 and Segi 1960. Columns
  `age_from_n`, `age_to_n` (`NA` for the open top class), `weight_n` as
  published and `prop_n` (normalised; the WHO weights add up to 100
  035).
- New
  [`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md):
  the Swiss permanent resident population of a year (sum of
  [`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md)
  over the cantons) as standard population, by age or by sex and age,
  weights scaled to 100 000.
- Both take `breaks` to merge age classes (never split), given as lower
  bounds or as the name of a standard,
  e.g. `stdPopCH(2024, breaks = "ESP2013")` or
  `stdPop("ESP2013", breaks = "ESP1976")` for a top class 85+.

## helvetia 0.1.3

- New
  [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md):
  the demographic balance of Switzerland by year, nationality, sex and
  age from the BFS cube `px-x-0102020000_103` (1971 onwards). Default
  are the deaths; the other components (live births, migration,
  naturalisations, population on 1 January and 31 December, …) are
  selected with `component`. The age is read from the value labels (the
  codes of the cube are shifted), the open class “99 Jahre und mehr” is
  flagged in `age_open_l`, events without age are kept with
  `age_n = NA`.

## helvetia 0.1.1

### Source metadata (second review)

- [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md):
  an unreadable spatial reference gives `gem_stand_d = NA` with a
  warning, as documented (it used to fail in the key check). Such
  results and their metadata are not cached.
- [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md)
  never labels new data with an older, unverified stand: metadata and
  spatial reference are cached as one unit, and if only a cached copy of
  the metadata is available, only year blocks cached with that stand are
  returned.
- Cached cube metadata carry a format version; entries of 0.1.0 (without
  spatial reference) are ignored instead of failing.
- Whole-number arguments reject `Inf` and values outside the integer
  range.

### Hardening after the first review

- [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md)
  returns `gem_stand_d`, the municipality stand of the cube
  (“Raumbezug”), read from the BFS table page; the counts refer to 31
  December of `jahr_n`, the municipalities to `gem_stand_d`. Years and
  ids must be whole numbers.
- [`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md)
  keeps the original download time per cached block and the PXWeb POST
  selections (`query`).
- [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md)
  stops if a unit is assigned to different groups; identical duplicates
  are dropped.
- [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)/[`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)
  accept only the known source names.
- [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md):
  duplicated raw observations are an error; incomplete class sums are
  reported as not checkable (`attr(, "sumCheck")`); the cache key
  includes the region codelist (municipality stand).
- ThemaKart: a refresh replaces the cached set only after a verified
  download; layers without id column or with conflicting duplicate ids
  are an error, multipart rows are unioned.
- [`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md)
  keeps points with missing coordinates, reports `n_treffer_n` and has
  `multiple = c("first", "na", "error")`.
- [`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md)
  follows the CRS of the last map drawn (or `crs`);
  [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)
  defaults to `"bottomright"`.
- HTTP requests use explicit timeouts (options
  `helvetia.connectTimeout`, `helvetia.timeout`) and retry on connection
  errors.

## helvetia 0.1.0

First version.

- Registers:
  [`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md),
  [`gemeindeMutationen()`](https://andrisignorell.github.io/helvetia/reference/gemeindeMutationen.md),
  [`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md)
  (experimental),
  [`praemienregion()`](https://andrisignorell.github.io/helvetia/reference/praemienregion.md),
  [`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md).
- Statistics:
  [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
  [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
  [`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md).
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
- Sources:
  [`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md),
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md),
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md).

Names and signatures follow the suite’s design rules (v0.7.1):
lowerCamelCase functions and arguments, kebab-case enum values, one
`@family` and two to four `@concept` tags per topic.

### Integration of bfsMaps

helvetia supersedes bfsMaps (1.99.4). The ThemaKart sets are found in
the BFS data catalogue and downloaded into the cache automatically;
`DownloadBfSMaps()`, `maps.csv` and the option `bfsMaps.base` are no
longer needed. An existing unpacked set can still be used with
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

Behavioural changes compared to bfsMaps:

- Premium regions are read from the BAG files on priminfo.admin.ch for
  any year from 2004, instead of a fixed snapshot of 2023.
- [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md)
  honours `cex` and `adj` and uses the `"bottomright"` position (both
  were ignored in `BfSStamp()`); the default year is the set of the last
  map read instead of the current year.
- The stand of a layer is chosen by `date` instead of a fixed file.
- [`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md)
  returns all neighbours except the unit itself; `Neighbours()`
  additionally dropped all members of `id`.
- No dependency on DescTools and httr any more.
