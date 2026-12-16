# Get the Demographic Balance of Switzerland by Age (Deaths, Births, Migration)

Returns the components of the demographic balance of the permanent
resident population of Switzerland by year, nationality, sex and single
year of age: deaths, live births, migration, naturalisations, and the
population on 1 January and 31 December. The default returns the deaths.

## Usage

``` r
popBalance(
  year = NULL,
  component = "deaths",
  nationality = "total",
  cache = TRUE,
  refresh = FALSE
)
```

## Arguments

- year:

  vector of statistical years (whole numbers). The default `NULL` uses
  the most recent year available.

- component:

  one or more components of the balance, see Details; default
  `"deaths"`.

- nationality:

  one or more of `"total"`, `"swiss"` and `"foreign"`.

- cache:

  logical; if `TRUE`, results are read from and written to the local
  cache (see
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)).

- refresh:

  logical; if `TRUE`, the source is queried again even if a cached copy
  exists.

## Value

A data.frame with the columns `jahr_n`, `component_c`, `nat_c`
(`"total"`, `"swiss"`, `"foreign"`), `sex_c` (`"m"`, `"w"`), `age_n`,
`age_open_l` and `ch_n` (number of persons or events). The key is
`jahr_n` + `component_c` + `nat_c` + `sex_c` + `age_n`, where `age_n` is
`NA` for events without age.

## Details

The data come from the BFS PXWeb cube `px-x-0102020000_103`
("Demografische Bilanz nach Alter"), 1971 to the most recent year. All
selections are made through the cube metadata: variables are found by
name, the components by their value labels (not by position or code),
and sex is mapped explicitly (`"Mann" = "m"`, `"Frau" = "w"`). The age
is read from the value labels, as the codes of this cube are not the
ages (code `"1"` is "0 Jahre"). The open top age class ("99 Jahre und
mehr") is kept as `age_n = 99` and flagged with `age_open_l = TRUE`; it
must not be read as the exact age 99. Events without age ("Ohne Angabe")
are kept with `age_n = NA`, so that the sum over all ages equals the
total.

**Spatial reference.** The cube covers Switzerland as a whole only;
there is no breakdown by canton or municipality. For age-specific
mortality rates, divide the deaths by the population of the same cube
(`"stock-start"` or the mean of `"stock-start"` and `"stock-end"`), so
that numerator and denominator follow the same age definition.

**Sources and breaks.** 1971–2010 come from ESPOP, from 2011 from
STATPOP. Owing to this change the deaths of 2010 do not match the
official number of the vital statistics (BEVNAT).

Each year is downloaded once with all components, nationalities, sexes
and ages and cached; `component` and `nationality` only filter the
result. Components that are balances (`"natural-increase"`,
`"net-migration"`, `"adjustment"`, `"change"`) can be negative. Cells
the source marks as unavailable are `NA`.
[`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md)
keeps the POST selections and the time of the original download of each
year.

The components (`component`), with the BFS label:

- `"stock-start"`:

  Bestand am 1. Januar

- `"births"`:

  Lebendgeburt

- `"deaths"`:

  Todesfall

- `"natural-increase"`:

  Geburtenüberschuss

- `"immigration"`:

  Einwanderung inkl. Änderung des Bevölkerungstyps

- `"emigration"`:

  Auswanderung

- `"net-migration"`:

  Wanderungssaldo inkl. Änderung des Bevölkerungstyps

- `"type-change"`:

  Änderung des Bevölkerungstyps (foreign nationals moving from the
  non-permanent to the permanent resident population)

- `"naturalisation"`:

  Erwerb des Schweizer Bürgerrechts

- `"sex-change-in"`, `"sex-change-out"`:

  Geschlechtsänderung beim Zivilstandsamt (Zugang, Abgang)

- `"adjustment"`:

  Bestandesbereinigung

- `"stock-end"`:

  Bestand am 31. Dezember

- `"change"`:

  Veränderung

## See also

[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md)
for the population by municipality.

Other swiss.statistics:
[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
[`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md),
[`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)

## Examples

``` r
# \donttest{
d <- popBalance(2024)                              # deaths
# na.pass: a missing cell gives an unknown total, not a smaller one
aggregate(ch_n ~ sex_c, data = d, FUN = sum, na.action = na.pass)
#>   sex_c  ch_n
#> 1     m 35215
#> 2     w 36727

# age-specific death rates per 1000; events without age reported apart
b <- popBalance(2024, component = c("deaths", "stock-start", "stock-end"))
sum(b$ch_n[is.na(b$age_n) & b$component_c == "deaths"])
#> [1] 0
b <- b[!is.na(b$age_n), ]
w <- reshape(b[, c("sex_c", "age_n", "component_c", "ch_n")],
             idvar = c("sex_c", "age_n"), timevar = "component_c",
             direction = "wide")
w$rate <- 1000 * w$ch_n.deaths /
  ((w$`ch_n.stock-start` + w$`ch_n.stock-end`) / 2)
# }
```
