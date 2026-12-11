# Get the Swiss Population of a Year as Standard Population

Returns the permanent resident population of Switzerland on 31 December
of a year by age (and optionally sex) as a standard population. Use it
to standardise rates to the Swiss population, e.g. to project the rates
of a cohort or of an insured population to Switzerland, or to compare
cantons on a Swiss scale.

## Usage

``` r
stdPopCH(
  year = NULL,
  sex = FALSE,
  breaks = NULL,
  population = c("permanent", "non-permanent"),
  cache = TRUE,
  refresh = FALSE
)
```

## Arguments

- year:

  a single statistical year (whole number). The default `NULL` uses the
  most recent year available.

- sex:

  logical; if `TRUE`, the population is returned by sex and age,
  otherwise by age only.

- breaks:

  optional lower bounds of age classes (whole numbers, starting at 0),
  or the name of a standard of
  [`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)
  whose classes are to be used, e.g. `"esp-2013"`; `NULL` keeps the
  single years of age.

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

A data.frame with the columns `standard_c` (`"ch-"` followed by the
year, e.g. `"ch-2024"`, and `"-non-permanent"` for the non-permanent
population), `jahr_n`, `sex_c` (only with `sex = TRUE`), `age_from_n`,
`age_to_n` (`NA` for the open top class), `age_open_l`, `ch_n`
(persons), `weight_n` (scaled to 100 000) and `prop_n` (share, summing
to 1). The key is `standard_c` + `sex_c` + `age_from_n`. The columns
from `age_from_n` on match those of
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md).

## Details

The population is the sum over all cantons of
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md)
(STATPOP); download and caching are those of
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md).
The single-year ages run up to the open class "100 years and older". The
weights are scaled to a total of 100 000 like those of
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md);
with `sex = TRUE` the scaling is over both sexes together, so that the
weights describe the joint distribution of sex and age.

A missing cell in any canton makes the result unusable as a standard and
is an error.

## See also

[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)
for the European and world standards,
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md).

Other swiss.statistics:
[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
[`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md),
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ch <- stdPopCH(2024)
ch5 <- stdPopCH(2024, breaks = "esp-2013")   # classes of the ESP 2013

# Swiss population compared with the ESP 2013
cmp <- merge(ch5[, c("age_from_n", "prop_n")],
             stdPop()[, c("age_from_n", "prop_n")],
             by = "age_from_n", suffixes = c(".ch", ".esp"))
cmp

stdPopCH(2024, sex = TRUE, breaks = c(0, seq(5, 90, 5)))
} # }
```
