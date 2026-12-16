# Get a Standard Population for Age-Standardisation

Returns the age weights of the common external standard populations: the
European Standard Population 2013 and 1976, the WHO World Standard
2000–2025 and the Segi world standard 1960. Use them as weights for
direct age-standardisation of rates, e.g. of the deaths from
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md)
divided by the population from
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md).

## Usage

``` r
stdPop(standard = "esp-2013", breaks = NULL)
```

## Arguments

- standard:

  one or more standard populations, see Details; default `"esp-2013"`.
  The codes are kebab-case like all codes the package defines
  (`"esp-2013"`, `"esp-1976"`, `"who-2000"`, `"segi-1960"`).

- breaks:

  optional lower bounds of coarser age classes (whole numbers, starting
  at 0), or the name of a standard whose classes are to be used; `NULL`
  keeps the classes of the standard.

## Value

A data.frame with the columns `standard_c`, `age_from_n`, `age_to_n`
(upper bound, inclusive; `NA` for the open top class), `age_open_l`,
`weight_n` (persons of the standard population) and `prop_n` (share of
the class, summing to 1 per standard). The key is `standard_c` +
`age_from_n`.

## Details

The tables are shipped with the package. The standards are not
sex-specific: the same weights are used for men, women and both sexes
combined.

The standards (`standard`):

- `"esp-2013"`:

  Revised European Standard Population (Eurostat 2013), based on the
  projected populations 2011–2030 of the EU-27 and EFTA countries,
  Switzerland included. 21 classes `0`, `1-4`, `5-9`, ..., `90-94`,
  `95+`, total 100 000. The standard of Eurostat since 2013.

- `"esp-1976"`:

  The former European Standard Population (Waterhouse et al. 1976,
  derived from the Scandinavian population of 1960). 19 classes `0`,
  `1-4`, `5-9`, ..., `80-84`, `85+`, total 100 000. Only for comparisons
  with published rates that use it.

- `"who-2000"`:

  WHO World Standard Population 2000–2025 (Ahmad et al. 2001). 21
  classes `0-4`, ..., `95-99`, `100+`. The weights are the published
  percentages times 1000; they add up to 100 035, not 100 000, because
  of the rounding in the source. `prop_n` is normalised.

- `"segi-1960"`:

  World standard of Segi (1960) in the version of Doll et al. (1966). 18
  classes `0-4`, ..., `80-84`, `85+`, total 100 000. Still used in
  cancer registration.

**Age classes.** `breaks` collapses the classes of the standard to
coarser ones, e.g. to a lower top class that matches the own data. It
gives the lower bounds of the new classes, starting at 0; every bound
must be a lower bound of the standard, so classes are only merged, never
split. The last new class is open. A standard name as `breaks` uses the
classes of that standard, e.g. `breaks = "esp-1976"` turns the ESP 2013
into the classes `0`, `1-4`, ..., `85+`. To assign single ages of the
own data to the classes, use `findInterval(age, unique(x$age_from_n))`
or match on `age_from_n` after flooring.

## References

Eurostat (2013). *Revision of the European Standard Population. Report
of Eurostat's task force.* Methodologies and Working papers,
KS-RA-13-028. Luxembourg: Publications Office of the European Union.

Waterhouse, J., Muir, C., Correa, P., Powell, J. (eds.) (1976). *Cancer
Incidence in Five Continents*, Vol. III. IARC Scientific Publications
No. 15. Lyon: IARC.

Ahmad, O. B., Boschi-Pinto, C., Lopez, A. D., Murray, C. J. L., Lozano,
R., Inoue, M. (2001). *Age Standardization of Rates: A New WHO
Standard.* GPE Discussion Paper Series No. 31. Geneva: WHO.

Segi, M. (1960). *Cancer Mortality for Selected Sites in 24 Countries
(1950–57).* Sendai: Tohoku University School of Public Health.

Doll, R., Payne, P., Waterhouse, J. (eds.) (1966). *Cancer Incidence in
Five Continents*, Vol. I. Geneva: UICC.

## See also

[`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)
for the Swiss population of a year as standard,
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md).

Other swiss.statistics:
[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
[`noas()`](https://andrisignorell.github.io/helvetia/reference/noas.md),
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
[`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)

## Examples

``` r
esp <- stdPop()
esp
#>    standard_c age_from_n age_to_n age_open_l weight_n prop_n
#> 1    esp-2013          0        0      FALSE     1000  0.010
#> 2    esp-2013          1        4      FALSE     4000  0.040
#> 3    esp-2013          5        9      FALSE     5500  0.055
#> 4    esp-2013         10       14      FALSE     5500  0.055
#> 5    esp-2013         15       19      FALSE     5500  0.055
#> 6    esp-2013         20       24      FALSE     6000  0.060
#> 7    esp-2013         25       29      FALSE     6000  0.060
#> 8    esp-2013         30       34      FALSE     6500  0.065
#> 9    esp-2013         35       39      FALSE     7000  0.070
#> 10   esp-2013         40       44      FALSE     7000  0.070
#> 11   esp-2013         45       49      FALSE     7000  0.070
#> 12   esp-2013         50       54      FALSE     7000  0.070
#> 13   esp-2013         55       59      FALSE     6500  0.065
#> 14   esp-2013         60       64      FALSE     6000  0.060
#> 15   esp-2013         65       69      FALSE     5500  0.055
#> 16   esp-2013         70       74      FALSE     5000  0.050
#> 17   esp-2013         75       79      FALSE     4000  0.040
#> 18   esp-2013         80       84      FALSE     2500  0.025
#> 19   esp-2013         85       89      FALSE     1500  0.015
#> 20   esp-2013         90       94      FALSE      800  0.008
#> 21   esp-2013         95       NA       TRUE      200  0.002
sum(esp$weight_n)
#> [1] 1e+05

# top class 85+ as in many older tables
stdPop("esp-2013", breaks = "esp-1976")
#>    standard_c age_from_n age_to_n age_open_l weight_n prop_n
#> 1    esp-2013          0        0      FALSE     1000  0.010
#> 2    esp-2013          1        4      FALSE     4000  0.040
#> 3    esp-2013          5        9      FALSE     5500  0.055
#> 4    esp-2013         10       14      FALSE     5500  0.055
#> 5    esp-2013         15       19      FALSE     5500  0.055
#> 6    esp-2013         20       24      FALSE     6000  0.060
#> 7    esp-2013         25       29      FALSE     6000  0.060
#> 8    esp-2013         30       34      FALSE     6500  0.065
#> 9    esp-2013         35       39      FALSE     7000  0.070
#> 10   esp-2013         40       44      FALSE     7000  0.070
#> 11   esp-2013         45       49      FALSE     7000  0.070
#> 12   esp-2013         50       54      FALSE     7000  0.070
#> 13   esp-2013         55       59      FALSE     6500  0.065
#> 14   esp-2013         60       64      FALSE     6000  0.060
#> 15   esp-2013         65       69      FALSE     5500  0.055
#> 16   esp-2013         70       74      FALSE     5000  0.050
#> 17   esp-2013         75       79      FALSE     4000  0.040
#> 18   esp-2013         80       84      FALSE     2500  0.025
#> 19   esp-2013         85       NA       TRUE     2500  0.025

# all four standards, top class 85+
std <- stdPop(c("esp-2013", "esp-1976", "who-2000", "segi-1960"),
              breaks = c(0, seq(5, 85, 5)))
xtabs(prop_n ~ age_from_n + standard_c, std)
#>           standard_c
#> age_from_n    esp-1976    esp-2013   segi-1960    who-2000
#>         0  0.080000000 0.050000000 0.120000000 0.088569001
#>         5  0.070000000 0.055000000 0.100000000 0.086869596
#>         10 0.070000000 0.055000000 0.090000000 0.085969911
#>         15 0.070000000 0.055000000 0.090000000 0.084670365
#>         20 0.070000000 0.060000000 0.080000000 0.082171240
#>         25 0.070000000 0.060000000 0.080000000 0.079272255
#>         30 0.070000000 0.065000000 0.060000000 0.076073374
#>         35 0.070000000 0.070000000 0.060000000 0.071474984
#>         40 0.070000000 0.070000000 0.060000000 0.065876943
#>         45 0.070000000 0.070000000 0.060000000 0.060378867
#>         50 0.070000000 0.070000000 0.050000000 0.053681212
#>         55 0.060000000 0.065000000 0.040000000 0.045484081
#>         60 0.050000000 0.060000000 0.040000000 0.037186985
#>         65 0.040000000 0.055000000 0.030000000 0.029589644
#>         70 0.030000000 0.050000000 0.020000000 0.022092268
#>         75 0.020000000 0.040000000 0.010000000 0.015194682
#>         80 0.010000000 0.025000000 0.005000000 0.009096816
#>         85 0.010000000 0.025000000 0.005000000 0.006347778
# \donttest{
# direct standardisation of the death rates 2024 with the ESP 2013;
# its top class 95+ takes the open class 99+ of popBalance()
b <- popBalance(2024, component = c("deaths", "stock-start", "stock-end"))
sum(b$ch_n[is.na(b$age_n) & b$component_c == "deaths"])  # without age
#> [1] 0
b <- b[!is.na(b$age_n), ]
b$age_from_n <- esp$age_from_n[findInterval(b$age_n, esp$age_from_n)]
# sum numerators and denominators per class first, then divide
a <- aggregate(ch_n ~ component_c + age_from_n, data = b, FUN = sum,
               na.action = na.pass)
w <- reshape(a, idvar = "age_from_n", timevar = "component_c",
             direction = "wide")
w$rate <- w$ch_n.deaths / ((w$`ch_n.stock-start` + w$`ch_n.stock-end`) / 2)
# left join from the standard: no class and no weight may get lost
w <- merge(esp, w, by = "age_from_n", all.x = TRUE)
stopifnot(!anyNA(w$rate), all(is.finite(w$rate)))
1e5 * sum(w$rate * w$prop_n)      # deaths per 100 000, ESP 2013
#> [1] 714.9157
# }
```
