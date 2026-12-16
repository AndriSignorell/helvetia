# 📦 helvetia

## 🧩 Overview

`helvetia` gives you Swiss municipal registers, population, land use,
premium regions and map geometries from official sources (BFS,
swisstopo, BAG/priminfo) through one consistent interface, together with
standard populations for age standardisation and tools for thematic
maps.

Every result has an explicit time reference, carries its source metadata
and is cached locally, so analyses stay reproducible and work offline.
helvetia supersedes `bfsMaps`; a translation table of the functions is
in [NEWS](https://andrisignorell.github.io/helvetia/NEWS.md).

📖 **Documentation:** <https://andrisignorell.github.io/helvetia/>

## ⚙️ Installation

``` r

install.packages("helvetia")
```

Or the development version from GitHub:

``` r

remotes::install_github("AndriSignorell/helvetia")
```

## 📚 Core Features

### 🔹 Registers

- [`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md):
  municipalities valid on a date (AGVCH)
- [`gemeindeMutationen()`](https://andrisignorell.github.io/helvetia/reference/gemeindeMutationen.md):
  mergers, splits, renames and renumberings between two dates
- [`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md):
  spatial classifications per municipality
- [`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md):
  cantons with numbers, abbreviations and names

### 🔹 Statistics

- [`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
  [`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md):
  STATPOP population by municipality or canton, sex and age
- [`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md):
  deaths, births and migration of Switzerland by sex and age
  (demographic balance)
- [`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
  [`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md):
  land use statistics (Arealstatistik) and the NOAS04 nomenclature
- [`praemienregion()`](https://andrisignorell.github.io/helvetia/reference/praemienregion.md):
  premium regions of the mandatory health insurance
- [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md),
  [`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md):
  standard populations (ESP 2013 and 1976, WHO 2000, Segi 1960, Swiss
  population of a year)

### 🔹 Geometries

- [`geoGemeinde()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoBezirk()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
  [`geoKanton()`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md):
  boundaries from ThemaKart or swissBOUNDARIES3D
- [`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md),
  [`themakartSets()`](https://andrisignorell.github.io/helvetia/reference/themakartSets.md):
  any ThemaKart layer, by stand
- [`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md):
  lakes and rivers

### 🔹 Maps and Spatial Tools

- [`plotMap()`](https://andrisignorell.github.io/helvetia/reference/plotMap.md),
  [`addGewaesser()`](https://andrisignorell.github.io/helvetia/reference/addGewaesser.md),
  [`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md):
  thematic maps
- [`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md),
  [`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md):
  merging and neighbouring units
- [`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md),
  [`geocode()`](https://andrisignorell.github.io/helvetia/reference/geocode.md):
  assigning points and addresses to units

### 🔹 Sources and Cache

- [`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md):
  URL, download time, version and query of a result
- [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md),
  [`cacheClear()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md):
  inspecting and clearing the local cache

## 🕰️ Time References

| Field         | Meaning                                         |
|---------------|-------------------------------------------------|
| `stand_d`     | exact date of a register or geometry stand      |
| `jahr_n`      | statistical year (reference date of the counts) |
| `period_x`    | multi-year survey period, e.g. `"2013/18"`      |
| `gem_stand_d` | municipality stand a result is reported on      |

The year of a statistic and the municipality stand it is reported on are
two different things. STATPOP counts for 2021, for instance, are
published on a later municipality stand (e.g. 6 April 2025). Always join
registers, statistics and geometries on the stand, never on the year
alone. An unchanged BFS number does not guarantee unchanged boundaries.

`geoGemeinde(date = stand)` returns the most recent geometry stand on or
before `stand` (ThemaKart stands are mostly 1 January), so it may be
earlier than the municipality stand of the statistic. Matching ids
([`setdiff()`](https://rdrr.io/r/base/sets.html)) do not prove spatial
compatibility: compare `unique(geo$stand_d)` with `stand` and check the
mutations in between with
`gemeindeMutationen(unique(geo$stand_d), stand)`.

## 🧪 Example

``` r

library(helvetia)

pop   <- popGemeinde(year = 2021)          # STATPOP, 31.12.2021
stand <- unique(pop$gem_stand_d)           # municipality stand of the cube
geo   <- geoGemeinde(date = stand)         # geometries of that stand

unique(geo$stand_d)                        # geometry stand actually used
setdiff(unique(pop$gem_id), geo$gem_id)    # ids only, not boundaries

# na.pass: a missing cell gives an unknown total, not a smaller one
popTotal <- aggregate(ch_n ~ gem_id, data = pop, FUN = sum,
                      na.action = na.pass)
plotMap(geo, id = popTotal$gem_id,
        col = hcl.colors(6, "Blues 3", rev = TRUE)[cut(log10(popTotal$ch_n), 6)],
        border = NA)
addGewaesser()

sourceInfo(pop)
```

Data are downloaded on first use and cached in
`tools::R_user_dir("helvetia", "cache")` (option `helvetia.cacheDir`).

## 🙏 Acknowledgements

The map union functions are based on code by Juerg Guggenbuehl from
`bfsMaps`. The data are provided by the Swiss Federal Statistical Office
(BFS), swisstopo and the Federal Office of Public Health (BAG); maps
based on ThemaKart must carry the source note added by
[`stampBfs()`](https://andrisignorell.github.io/helvetia/reference/stampBfs.md).

Parts of the code and documentation were reviewed with the help of large
language models (OpenAI Codex, Anthropic Claude). Every suggestion was
assessed, edited and verified by the maintainer, who remains solely
responsible for the content of this package.

## 📜 License

GPL (≥ 2)
