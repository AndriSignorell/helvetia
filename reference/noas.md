# Get the NOAS04 Land Use Nomenclature

Returns the hierarchical standard nomenclature NOAS04 of the Swiss land
use statistics (Arealstatistik), separate from the measured values: 4
main domains, 17 base categories, 27 aggregated categories and 72 basic
categories. Use it to label land use classes in four languages and to
aggregate fine classes to coarser ones reproducibly.

## Usage

``` r
noas(nClasses = 17, cache = TRUE, refresh = FALSE)
```

## Arguments

- nClasses:

  level(s) of the nomenclature, given by their number of classes: any of
  `4`, `17`, `27`, `72`.

- cache:

  logical; if `TRUE`, results are read from and written to the local
  cache (see
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)).

- refresh:

  logical; if `TRUE`, the source is queried again even if a cached copy
  exists.

## Value

A data.frame with the columns `level_n` (number of classes of the
level), `noas_c` (hierarchical code), `noas_n` (class number within the
level, e.g. 1 to 17), `parent_c` (code of the parent class, `NA` for the
main domains), `noas_x_de`, `noas_x_fr`, `noas_x_it` and `noas_x_en`.

## Details

The nomenclature is read from the SDMX codelist `CL_AREA_NOAS` of the
BFS dissemination service. If the service is unreachable and no cached
copy exists, a German-only copy shipped with the package is used and a
message says so.

Codes are hierarchical: the main domain is one digit, each finer level
appends the two-digit class number of that level, e.g. `"1"` -\> `"102"`
(base category 2) -\> `"10202"` (aggregated category 2) -\> `"1020203"`
(basic category 3).

## See also

[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md)
for the measured areas.

Other swiss.statistics:
[`arealGemeinde()`](https://andrisignorell.github.io/helvetia/reference/arealGemeinde.md),
[`popBalance()`](https://andrisignorell.github.io/helvetia/reference/popBalance.md),
[`popGemeinde()`](https://andrisignorell.github.io/helvetia/reference/popGemeinde.md),
[`popKanton()`](https://andrisignorell.github.io/helvetia/reference/popKanton.md),
[`stdPop()`](https://andrisignorell.github.io/helvetia/reference/stdPop.md),
[`stdPopCH()`](https://andrisignorell.github.io/helvetia/reference/stdPopCH.md)

## Examples

``` r
# \donttest{
noas(17)
#>    level_n noas_c noas_n parent_c                        noas_x_de
#> 1       17    101      1        1      Industrie- und Gewerbeareal
#> 2       17    102      2        1                     Gebäudeareal
#> 3       17    103      3        1                  Verkehrsflächen
#> 4       17    104      4        1       Besondere Siedlungsflächen
#> 5       17    105      5        1       Erholungs- und Grünanlagen
#> 6       17    206      6        2 Obst-, Reb- und Gartenbauflächen
#> 7       17    207      7        2                        Ackerland
#> 8       17    208      8        2          Naturwiesen, Heimweiden
#> 9       17    209      9        2            Alpwirtschaftsflächen
#> 10      17    310     10        3          Wald (ohne Gebüschwald)
#> 11      17    311     11        3                      Gebüschwald
#> 12      17    312     12        3                          Gehölze
#> 13      17    413     13        4                Stehende Gewässer
#> 14      17    414     14        4                   Fliessgewässer
#> 15      17    415     15        4          Unproduktive Vegetation
#> 16      17    416     16        4          Vegetationslose Flächen
#> 17      17    417     17        4                  Gletscher, Firn
#>                                             noas_x_fr
#> 1                  Aires industrielles et artisanales
#> 2                                  Aires de bâtiments
#> 3                               Surfaces de transport
#> 4                  Surfaces d’infrastructure spéciale
#> 5                   Espaces verts et lieux de détente
#> 6  Arboriculture fruitière, viticulture, horticulture
#> 7                                      Terres arables
#> 8               Prairies naturelles, pâturages locaux
#> 9                                             Alpages
#> 10                    Forêt (sans forêt buissonnante)
#> 11                                 Forêt buissonnante
#> 12                            Autres surfaces boisées
#> 13                                               Lacs
#> 14                                        Cours d’eau
#> 15                            Végétation improductive
#> 16                           Surfaces sans végétation
#> 17                                    Glaciers, névés
#>                            noas_x_it                                noas_x_en
#> 1     Area industriale e artigianale          Industrial and commercial areas
#> 2                     Area edificata                           Building areas
#> 3             Superfici del traffico                     Transportation areas
#> 4  Superfici d'insediamento speciali                      Special urban areas
#> 5             Zone verdi e di riposo        Recreational areas and cemeteries
#> 6           Frutteti, vigneti e orti Orchard, vineyard and horticulture areas
#> 7                              Campi                              Arable land
#> 8    Prati naturali e pascoli locali                   Meadows, farm pastures
#> 9                            Alpeggi                 Alpine agriculural areas
#> 10     Bosco (senza Bosco arbustivo)            Forest (without Brush Forest)
#> 11                   Bosco arbustivo                             Brush forest
#> 12                         Boschetto                                    Woods
#> 13                             Laghi                                    Lakes
#> 14                     Corsi d'acqua                                   Rivers
#> 15          Vegetazione improduttiva                  Unproductive vegetation
#> 16         Terreni senza vegetazione                                Bare land
#> 17                  Ghiacciai, nevai                 Glaciers, perpetual snow

# base category (17 classes) of each of the 72 basic categories
n72 <- noas(72)
n27 <- noas(27)
n72$noas17_c <- n27$parent_c[match(n72$parent_c, n27$noas_c)]
# }
```
