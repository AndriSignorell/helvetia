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
# \donttest{
pop <- popKanton(year = 2021)
# na.pass: a missing cell gives an unknown total, not a smaller one
popTotal <- aggregate(ch_n ~ kanton_c, data = pop, FUN = sum,
                      na.action = na.pass)
merge(popTotal, kanton())
#>    kanton_c    ch_n kanton_id            kanton_x_de
#> 1        AG  703086        19                 Aargau
#> 2        AI   16360        16  Appenzell Innerrhoden
#> 3        AR   55585        15 Appenzell Ausserrhoden
#> 4        BE 1047422         2                   Bern
#> 5        BL  292817        13       Basel-Landschaft
#> 6        BS  196036        12            Basel-Stadt
#> 7        FR  329860        10               Freiburg
#> 8        GE  509448        25                   Genf
#> 9        GL   41190         8                 Glarus
#> 10       GR  201376        18             Graubünden
#> 11       JU   73798        26                   Jura
#> 12       LU  420326         3                 Luzern
#> 13       NE  176166        24              Neuenburg
#> 14       NW   43894         7              Nidwalden
#> 15       OW   38435         6               Obwalden
#> 16       SG  519245        17             St. Gallen
#> 17       SH   83995        14           Schaffhausen
#> 18       SO  280245        11              Solothurn
#> 19       SZ  163689         5                 Schwyz
#> 20       TG  285964        20                Thurgau
#> 21       TI  352181        21                 Tessin
#> 22       UR   37047         4                    Uri
#> 23       VD  822968        22                  Waadt
#> 24       VS  353209        23                 Wallis
#> 25       ZG  129787         9                    Zug
#> 26       ZH 1564662         1                 Zürich
#>                     kanton_x_fr        kanton_x_it
#> 1                       Argovie            Argovia
#> 2  Appenzell Rhodes-Intérieures Appenzello Interno
#> 3  Appenzell Rhodes-Extérieures Appenzello Esterno
#> 4                         Berne              Berna
#> 5                 Bâle-Campagne   Basilea Campagna
#> 6                    Bâle-Ville      Basilea Città
#> 7                      Fribourg           Friburgo
#> 8                        Genève            Ginevra
#> 9                        Glaris            Glarona
#> 10                      Grisons           Grigioni
#> 11                         Jura              Giura
#> 12                      Lucerne            Lucerna
#> 13                    Neuchâtel          Neuchâtel
#> 14                      Nidwald           Nidvaldo
#> 15                       Obwald            Obvaldo
#> 16                   Saint-Gall          San Gallo
#> 17                  Schaffhouse          Sciaffusa
#> 18                      Soleure            Soletta
#> 19                      Schwytz             Svitto
#> 20                    Thurgovie           Turgovia
#> 21                       Tessin             Ticino
#> 22                          Uri                Uri
#> 23                         Vaud               Vaud
#> 24                       Valais            Vallese
#> 25                         Zoug               Zugo
#> 26                       Zurich             Zurigo
zh <- popKanton(year = 2021, id = "ZH")   # one canton only
# }
```
