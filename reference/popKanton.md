# Get the Population by Canton, Sex and Age

Returns the permanent (or non-permanent) resident population on 31
December by canton, sex and single year of age, from the BFS population
statistics STATPOP. It is the standard denominator for cantonal rates
and the basis for age-standardisation.

## Usage

``` r
popKanton(
  year = NULL,
  id = NULL,
  population = c("permanent", "non-permanent"),
  cache = TRUE,
  refresh = FALSE
)
```

## Arguments

- year:

  vector of statistical years (whole numbers). The default `NULL` uses
  the most recent year available.

- id:

  optional vector of two-letter canton abbreviations to keep, e.g.
  `c("ZH", "BE")`, matched case-insensitively; `NULL` returns all
  cantons.

- population:

  population type, `"permanent"` (ständige Wohnbevölkerung) or
  `"non-permanent"` (nichtständige Wohnbevölkerung).

- cache:

  logical; if `TRUE`, results are read from and written to the local
  cache (see
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)).

- refresh:

  logical; if `TRUE`, the source is queried again even if a cached copy
  exists.

## Value

A data.frame with the columns `jahr_n`, `kanton_id` (official BFS
number), `kanton_c` (abbreviation), `sex_c` (`"m"`, `"w"`), `age_n`,
`age_open_l` and `ch_n` (number of persons), sorted by year,
`kanton_id`, sex and age. The key is `jahr_n` + `kanton_id` + `sex_c` +
`age_n`; the canton columns join directly with
[`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md).

## Details

The data come from the BFS PXWeb cube `px-x-0102010000_101`. All
selections are made through the cube metadata: variables are found by
name, cantons by their level marker in the value labels and their
two-letter abbreviations, the requested years are validated against the
available ones and sex is mapped explicitly (`1 = "m"`, `2 = "w"`). The
open top age class ("100 Jahre und mehr") is kept as `age_n = 100` and
flagged with `age_open_l = TRUE`; it must not be read as the exact age
100.

Large requests are split automatically to respect the cell limit of the
API. Each year is cached for the whole of Switzerland; `id` only filters
the result. Cells the source marks as unavailable are `NA`. Every year
block is checked for completeness (one row per canton, sex and age)
before it is cached and when it is read from the cache.
[`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md)
keeps the POST selections and the time of the original download of each
year.

## See also

[`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md).

Other swiss.statistics:
[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
[`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md),
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md),
[`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)

## Examples

``` r
if (FALSE) { # \dontrun{
pop <- popKanton(year = 2021)
# na.pass: a missing cell gives an unknown total, not a smaller one
popTotal <- aggregate(ch_n ~ kanton_c, data = pop, FUN = sum,
                      na.action = na.pass)
merge(popTotal, kanton())
zh <- popKanton(year = 2021, id = "ZH")
pop <- popKanton(year = 2021, id = c("ZH", "BE", "AG"))
} # }
```
