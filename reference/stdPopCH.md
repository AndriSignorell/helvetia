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
# \donttest{
ch <- stdPopCH(2024)
ch5 <- stdPopCH(2024, breaks = "esp-2013")   # classes of the ESP 2013

# Swiss population compared with the ESP 2013
cmp <- merge(ch5[, c("age_from_n", "prop_n")],
             stdPop()[, c("age_from_n", "prop_n")],
             by = "age_from_n", suffixes = c(".ch", ".esp"))
cmp
#>    age_from_n   prop_n.ch prop_n.esp
#> 1           0 0.008424015      0.010
#> 2           1 0.038161959      0.040
#> 3           5 0.050964923      0.055
#> 4          10 0.050849467      0.055
#> 5          15 0.050354275      0.055
#> 6          20 0.052218483      0.060
#> 7          25 0.062269053      0.060
#> 8          30 0.071097330      0.065
#> 9          35 0.073325806      0.070
#> 10         40 0.072005846      0.070
#> 11         45 0.067472218      0.070
#> 12         50 0.068404708      0.070
#> 13         55 0.072430770      0.065
#> 14         60 0.066545804      0.060
#> 15         65 0.053148543      0.055
#> 16         70 0.044532616      0.050
#> 17         75 0.039963301      0.040
#> 18         80 0.029819924      0.025
#> 19         85 0.017601535      0.015
#> 20         90 0.008140511      0.008
#> 21         95 0.002268913      0.002

stdPopCH(2024, sex = TRUE, breaks = c(0, seq(5, 90, 5)))
#>    standard_c jahr_n sex_c age_from_n age_to_n age_open_l   ch_n  weight_n
#> 1     ch-2024   2024     m          0        4      FALSE 216647 2393.6173
#> 2     ch-2024   2024     m          5        9      FALSE 236670 2614.8408
#> 3     ch-2024   2024     m         10       14      FALSE 236395 2611.8025
#> 4     ch-2024   2024     m         15       19      FALSE 237973 2629.2370
#> 5     ch-2024   2024     m         20       24      FALSE 245354 2710.7857
#> 6     ch-2024   2024     m         25       29      FALSE 289324 3196.5868
#> 7     ch-2024   2024     m         30       34      FALSE 327569 3619.1355
#> 8     ch-2024   2024     m         35       39      FALSE 335307 3704.6285
#> 9     ch-2024   2024     m         40       44      FALSE 328306 3627.2782
#> 10    ch-2024   2024     m         45       49      FALSE 306149 3382.4773
#> 11    ch-2024   2024     m         50       54      FALSE 310326 3428.6267
#> 12    ch-2024   2024     m         55       59      FALSE 329054 3635.5424
#> 13    ch-2024   2024     m         60       64      FALSE 299827 3312.6289
#> 14    ch-2024   2024     m         65       69      FALSE 234202 2587.5732
#> 15    ch-2024   2024     m         70       74      FALSE 190121 2100.5457
#> 16    ch-2024   2024     m         75       79      FALSE 166685 1841.6138
#> 17    ch-2024   2024     m         80       84      FALSE 118105 1304.8793
#> 18    ch-2024   2024     m         85       89      FALSE  62706  692.8052
#> 19    ch-2024   2024     m         90       NA       TRUE  29669  327.7970
#> 20    ch-2024   2024     w          0        4      FALSE 205004 2264.9800
#> 21    ch-2024   2024     w          5        9      FALSE 224615 2481.6515
#> 22    ch-2024   2024     w         10       14      FALSE 223845 2473.1442
#> 23    ch-2024   2024     w         15       19      FALSE 217785 2406.1905
#> 24    ch-2024   2024     w         20       24      FALSE 227277 2511.0626
#> 25    ch-2024   2024     w         25       29      FALSE 274275 3030.3184
#> 26    ch-2024   2024     w         30       34      FALSE 315935 3490.5976
#> 27    ch-2024   2024     w         35       39      FALSE 328367 3627.9521
#> 28    ch-2024   2024     w         40       44      FALSE 323421 3573.3064
#> 29    ch-2024   2024     w         45       49      FALSE 304544 3364.7445
#> 30    ch-2024   2024     w         50       54      FALSE 308807 3411.8441
#> 31    ch-2024   2024     w         55       59      FALSE 326519 3607.5346
#> 32    ch-2024   2024     w         60       64      FALSE 302481 3341.9515
#> 33    ch-2024   2024     w         65       69      FALSE 246847 2727.2811
#> 34    ch-2024   2024     w         70       74      FALSE 212945 2352.7159
#> 35    ch-2024   2024     w         75       79      FALSE 195024 2154.7163
#> 36    ch-2024   2024     w         80       84      FALSE 151796 1677.1132
#> 37    ch-2024   2024     w         85       89      FALSE  96606 1067.3483
#> 38    ch-2024   2024     w         90       NA       TRUE  64547  713.1454
#>         prop_n
#> 1  0.023936173
#> 2  0.026148408
#> 3  0.026118025
#> 4  0.026292370
#> 5  0.027107857
#> 6  0.031965868
#> 7  0.036191355
#> 8  0.037046285
#> 9  0.036272782
#> 10 0.033824773
#> 11 0.034286267
#> 12 0.036355424
#> 13 0.033126289
#> 14 0.025875732
#> 15 0.021005457
#> 16 0.018416138
#> 17 0.013048793
#> 18 0.006928052
#> 19 0.003277970
#> 20 0.022649800
#> 21 0.024816515
#> 22 0.024731442
#> 23 0.024061905
#> 24 0.025110626
#> 25 0.030303184
#> 26 0.034905976
#> 27 0.036279521
#> 28 0.035733064
#> 29 0.033647445
#> 30 0.034118441
#> 31 0.036075346
#> 32 0.033419515
#> 33 0.027272811
#> 34 0.023527159
#> 35 0.021547163
#> 36 0.016771132
#> 37 0.010673483
#> 38 0.007131454
# }
```
