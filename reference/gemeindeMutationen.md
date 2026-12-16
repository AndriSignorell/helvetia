# Get the Mutations of Municipalities

Returns the change history of the Swiss political municipalities between
two dates: mergers, splits, creations, abolitions, renamings,
renumberings and reassignments to another district. It is needed to
bring data of different municipality stands onto a common stand, and to
explain why a `gem_id` appears in one year and not in another.

## Usage

``` r
gemeindeMutationen(
  from = NULL,
  to = NULL,
  territoryExchange = FALSE,
  cache = TRUE,
  refresh = FALSE
)
```

## Arguments

- from, to:

  start and end of the period, each a `Date` or a string `"YYYY-MM-DD"`.
  The defaults are 1960-01-01, the start of the register, and today.

- territoryExchange:

  logical; if `TRUE`, mutations that consist only of territory exchanges
  between municipalities are included.

- cache:

  logical; if `TRUE`, results are read from and written to the local
  cache (see
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)).

- refresh:

  logical; if `TRUE`, the source is queried again even if a cached copy
  exists.

## Value

A data.frame with one row per predecessor-successor pair and the columns
`mutation_id`, `mutation_d`, `mutation_type_c`, `old_gem_id`,
`new_gem_id`, `old_gem_x`, `new_gem_x`, `old_hist_id`, `new_hist_id`,
`old_bezirk_x`, `new_bezirk_x`, `old_bezirk_hist_id`,
`new_bezirk_hist_id`, `old_step_c` and `new_step_c`. The last two are
the source fields `InitialStep` and `TerminalStep`, passed through
unchanged.

## Details

The history comes from the AGVCH mutation service and is kept separate
from the municipality stock returned by
[`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md).
Each row links one predecessor version (`old_*`) to one successor
version (`new_*`) of a mutation; a merger of three municipalities
therefore yields three rows sharing the same `mutation_id`. Several
predecessors or successors are never collapsed into one field.

The service delivers no type code, so `mutation_type_c` is derived from
the structure of each mutation:

- `"creation"`, `"abolition"`:

  no predecessor or no successor.

- `"merger"`:

  several predecessors, one successor.

- `"split"`:

  one predecessor, several successors.

- `"territory-exchange"`:

  several municipalities that all persist.

- `"reorganisation"`:

  any other many-to-many mutation.

- `"rename"`, `"renumber"`, `"reassign"`:

  one-to-one change of name, BFS number or district; combinations are
  joined with a hyphen in this order, e.g. `"rename-reassign"`.

- `"other"`:

  one-to-one without a detectable change, e.g. a pure territory change
  when `territoryExchange = TRUE`.

`"reassign"` refers to the district *version*: a district that is itself
renamed gives all its municipalities a new district version.

## See also

[`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md)
for the stock at one date.

Other swiss.register:
[`gemeinde()`](https://andrisignorell.github.io/helvetia/reference/gemeinde.md),
[`kanton()`](https://andrisignorell.github.io/helvetia/reference/kanton.md),
[`praemienregion()`](https://andrisignorell.github.io/helvetia/reference/praemienregion.md),
[`raumgliederung()`](https://andrisignorell.github.io/helvetia/reference/raumgliederung.md)

## Examples

``` r
# \donttest{
mut <- gemeindeMutationen(from = "2020-01-01", to = "2021-01-01")
subset(mut, mutation_type_c == "merger")
#>    mutation_id mutation_d mutation_type_c old_gem_id new_gem_id
#> 1         3920 2020-01-01          merger        873        889
#> 2         3920 2020-01-01          merger        874        889
#> 3         3920 2020-01-01          merger        876        889
#> 4         3921 2020-01-01          merger        937        939
#> 5         3921 2020-01-01          merger        939        939
#> 6         3922 2020-01-01          merger        981        981
#> 7         3922 2020-01-01          merger        996        981
#> 8         3923 2020-01-01          merger       1123       1123
#> 9         3923 2020-01-01          merger       1126       1123
#> 10        3924 2020-01-01          merger       2111       2117
#> 11        3924 2020-01-01          merger       2116       2117
#> 12        3925 2020-01-01          merger       2185       2237
#> 13        3925 2020-01-01          merger       2213       2237
#> 14        3925 2020-01-01          merger       2221       2237
#> 15        3926 2020-01-01          merger       3901       3901
#> 16        3926 2020-01-01          merger       3926       3901
#> 17        3927 2020-01-01          merger       4095       4095
#> 18        3927 2020-01-01          merger       4114       4095
#> 20        3931 2020-10-17          merger       5095       5399
#> 21        3931 2020-10-17          merger       5102       5399
#> 22        3931 2020-10-17          merger       5105       5399
#> 23        3931 2020-10-17          merger       5129       5399
#> 24        3931 2020-10-17          merger       5135       5399
#> 28        3933 2021-01-01          merger       1022       1030
#> 29        3933 2021-01-01          merger       1030       1030
#> 30        3934 2021-01-01          merger       1130       1151
#> 31        3934 2021-01-01          merger       1151       1151
#> 32        3935 2021-01-01          merger       1204       1214
#> 33        3935 2021-01-01          merger       1214       1214
#> 34        3936 2021-01-01          merger       2009       2044
#> 35        3936 2021-01-01          merger       2044       2044
#> 36        3937 2021-01-01          merger       2171       2238
#> 37        3937 2021-01-01          merger       2189       2238
#> 38        3937 2021-01-01          merger       2225       2238
#> 39        3938 2021-01-01          merger       2291       2306
#> 40        3938 2021-01-01          merger       2302       2306
#> 41        3938 2021-01-01          merger       2306       2306
#> 42        3939 2021-01-01          merger       2423       2430
#> 43        3939 2021-01-01          merger       2429       2430
#> 44        3940 2021-01-01          merger       2498       2499
#> 45        3940 2021-01-01          merger       2499       2499
#> 46        3941 2021-01-01          merger       3703       3715
#> 47        3941 2021-01-01          merger       3705       3715
#> 48        3941 2021-01-01          merger       3707       3715
#> 49        3941 2021-01-01          merger       3708       3715
#> 50        3942 2021-01-01          merger       3901       3901
#> 51        3942 2021-01-01          merger       3941       3901
#> 52        3943 2021-01-01          merger       5422       5422
#> 53        3943 2021-01-01          merger       5432       5422
#> 54        3944 2021-01-01          merger       6031       6037
#> 55        3944 2021-01-01          merger       6036       6037
#> 56        3945 2021-01-01          merger       6132       6136
#> 57        3945 2021-01-01          merger       6136       6136
#> 58        3946 2021-01-01          merger       6241       6254
#> 59        3946 2021-01-01          merger       6249       6254
#> 60        3946 2021-01-01          merger       6250       6254
#> 61        3947 2021-01-01          merger       6407       6458
#> 62        3947 2021-01-01          merger       6412       6458
#> 63        3947 2021-01-01          merger       6458       6458
#> 64        3947 2021-01-01          merger       6485       6458
#> 65        3948 2021-01-01          merger       6431       6436
#> 66        3948 2021-01-01          merger       6436       6436
#> 67        3949 2021-01-01          merger        329        329
#> 68        3949 2021-01-01          merger        334        329
#> 69        3950 2021-01-01          merger        409        409
#> 70        3950 2021-01-01          merger        416        409
#> 71        3951 2021-01-01          merger        879        879
#> 72        3951 2021-01-01          merger        881        879
#>                 old_gem_x                new_gem_x old_hist_id new_hist_id
#> 1          Kirchenthurnen                  Thurnen       15297       16128
#> 2               Lohnstorf                  Thurnen       15298       16128
#> 3            Mühlethurnen                  Thurnen       15300       16128
#> 4            Schwendibach              Steffisburg       15334       16129
#> 5             Steffisburg              Steffisburg       15336       16129
#> 6              Niederbipp               Niederbipp       15366       16130
#> 7              Wolfisberg               Niederbipp       15378       16130
#> 8              Altishofen               Altishofen       15541       16131
#> 9              Ebersecken               Altishofen       15553       16131
#> 10    Villaz-Saint-Pierre                   Villaz       13268       16132
#> 11             La Folliaz                   Villaz       14513       16132
#> 12               Corserey                     Prez       11633       16133
#> 13                 Noréaz                     Prez       12550       16133
#> 14       Prez-vers-Noréaz                     Prez       13103       16133
#> 15                   Chur                     Chur       16027       16134
#> 16               Maladers                     Chur       16028       16134
#> 17                  Brugg                    Brugg       15387       16135
#> 18         Schinznach-Bad                    Brugg       14376       16135
#> 20      Brione (Verzasca)                 Verzasca       11831       16072
#> 21                Corippo                 Verzasca       11622       16072
#> 22                 Frasco                 Verzasca       11968       16072
#> 23                Sonogno                 Verzasca       10409       16072
#> 24                Vogorno                 Verzasca       10404       16072
#> 28                 Altwis                Hitzkirch       15542       16590
#> 29              Hitzkirch                Hitzkirch       15598       16590
#> 30                Gettnau                 Willisau       15549       16591
#> 31               Willisau                 Willisau       15595       16591
#> 32                  Bauen             Seedorf (UR)       11697       16592
#> 33           Seedorf (UR)             Seedorf (UR)       12952       16592
#> 34                 Cheiry                Surpierre       14509       16593
#> 35              Surpierre                Surpierre       15691       16593
#> 36              Arconciel             Bois-d'Amont       11762       16594
#> 37           Ependes (FR)             Bois-d'Amont       13257       16594
#> 38                Senèdes             Bois-d'Amont       12997       16594
#> 39              Alterswil                   Tafers       11775       16595
#> 40             St. Antoni                   Tafers       10367       16595
#> 41                 Tafers                   Tafers       10549       16595
#> 42            Gänsbrunnen Welschenrohr-Gänsbrunnen       13713       16596
#> 43           Welschenrohr Welschenrohr-Gänsbrunnen       13719       16596
#> 44              Rohr (SO)              Stüsslingen       12935       16597
#> 45            Stüsslingen              Stüsslingen       10588       16597
#> 46      Casti-Wergenstein       Muntogna da Schons       15988       16598
#> 47                  Donat       Muntogna da Schons       16043       16598
#> 48              Lohn (GR)       Muntogna da Schons       15989       16598
#> 49                 Mathon       Muntogna da Schons       15990       16598
#> 50                   Chur                     Chur       16134       16599
#> 51            Haldenstein                     Chur       16029       16599
#> 52                Aubonne                  Aubonne       15486       16600
#> 53              Montherod                  Aubonne       14696       16600
#> 54                 Bagnes            Val de Bagnes       11705       16601
#> 55               Vollèges            Val de Bagnes       10369       16601
#> 56                Charrat                 Martigny       11448       16602
#> 57               Martigny                 Martigny       13200       16602
#> 58                  Miège            Noble-Contrée       12444       16603
#> 59               Venthône            Noble-Contrée       10912       16603
#> 60                 Veyras            Noble-Contrée       10926       16603
#> 61 Corcelles-Cormondrèche                Neuchâtel       16090       16604
#> 62                 Peseux                Neuchâtel       16092       16604
#> 63              Neuchâtel                Neuchâtel       16111       16604
#> 64               Valangin                Neuchâtel       16114       16604
#> 65            Les Brenets                 Le Locle       16098       16605
#> 66               Le Locle                 Le Locle       16103       16605
#> 67             Langenthal               Langenthal       14975       16606
#> 68          Obersteckholz               Langenthal       15018       16606
#> 69             Hindelbank               Hindelbank       15066       16607
#> 70              Mötschwil               Hindelbank       15073       16607
#> 71             Riggisberg               Riggisberg       15303       16608
#> 72               Rümligen               Riggisberg       15305       16608
#>                        old_bezirk_x                     new_bezirk_x
#> 1  Verwaltungskreis Bern-Mittelland Verwaltungskreis Bern-Mittelland
#> 2  Verwaltungskreis Bern-Mittelland Verwaltungskreis Bern-Mittelland
#> 3  Verwaltungskreis Bern-Mittelland Verwaltungskreis Bern-Mittelland
#> 4             Verwaltungskreis Thun            Verwaltungskreis Thun
#> 5             Verwaltungskreis Thun            Verwaltungskreis Thun
#> 6       Verwaltungskreis Oberaargau      Verwaltungskreis Oberaargau
#> 7       Verwaltungskreis Oberaargau      Verwaltungskreis Oberaargau
#> 8                Wahlkreis Willisau               Wahlkreis Willisau
#> 9                Wahlkreis Willisau               Wahlkreis Willisau
#> 10             District de la Glâne             District de la Glâne
#> 11             District de la Glâne             District de la Glâne
#> 12            District de la Sarine            District de la Sarine
#> 13            District de la Sarine            District de la Sarine
#> 14            District de la Sarine            District de la Sarine
#> 15                   Region Plessur                   Region Plessur
#> 16                   Region Plessur                   Region Plessur
#> 17                     Bezirk Brugg                     Bezirk Brugg
#> 18                     Bezirk Brugg                     Bezirk Brugg
#> 20             Distretto di Locarno             Distretto di Locarno
#> 21             Distretto di Locarno             Distretto di Locarno
#> 22             Distretto di Locarno             Distretto di Locarno
#> 23             Distretto di Locarno             Distretto di Locarno
#> 24             Distretto di Locarno             Distretto di Locarno
#> 28               Wahlkreis Hochdorf               Wahlkreis Hochdorf
#> 29               Wahlkreis Hochdorf               Wahlkreis Hochdorf
#> 30               Wahlkreis Willisau               Wahlkreis Willisau
#> 31               Wahlkreis Willisau               Wahlkreis Willisau
#> 32                       Kanton Uri                       Kanton Uri
#> 33                       Kanton Uri                       Kanton Uri
#> 34             District de la Broye             District de la Broye
#> 35             District de la Broye             District de la Broye
#> 36            District de la Sarine            District de la Sarine
#> 37            District de la Sarine            District de la Sarine
#> 38            District de la Sarine            District de la Sarine
#> 39                     Bezirk Sense                     Bezirk Sense
#> 40                     Bezirk Sense                     Bezirk Sense
#> 41                     Bezirk Sense                     Bezirk Sense
#> 42                      Bezirk Thal                      Bezirk Thal
#> 43                      Bezirk Thal                      Bezirk Thal
#> 44                    Bezirk Gösgen                    Bezirk Gösgen
#> 45                    Bezirk Gösgen                    Bezirk Gösgen
#> 46                   Region Viamala                   Region Viamala
#> 47                   Region Viamala                   Region Viamala
#> 48                   Region Viamala                   Region Viamala
#> 49                   Region Viamala                   Region Viamala
#> 50                   Region Plessur                   Region Plessur
#> 51                   Region Plessur                   Region Plessur
#> 52               District de Morges               District de Morges
#> 53               District de Morges               District de Morges
#> 54             District d'Entremont             District d'Entremont
#> 55             District d'Entremont             District d'Entremont
#> 56             District de Martigny             District de Martigny
#> 57             District de Martigny             District de Martigny
#> 58               District de Sierre               District de Sierre
#> 59               District de Sierre               District de Sierre
#> 60               District de Sierre               District de Sierre
#> 61              Canton de Neuchâtel              Canton de Neuchâtel
#> 62              Canton de Neuchâtel              Canton de Neuchâtel
#> 63              Canton de Neuchâtel              Canton de Neuchâtel
#> 64              Canton de Neuchâtel              Canton de Neuchâtel
#> 65              Canton de Neuchâtel              Canton de Neuchâtel
#> 66              Canton de Neuchâtel              Canton de Neuchâtel
#> 67      Verwaltungskreis Oberaargau      Verwaltungskreis Oberaargau
#> 68      Verwaltungskreis Oberaargau      Verwaltungskreis Oberaargau
#> 69        Verwaltungskreis Emmental        Verwaltungskreis Emmental
#> 70        Verwaltungskreis Emmental        Verwaltungskreis Emmental
#> 71 Verwaltungskreis Bern-Mittelland Verwaltungskreis Bern-Mittelland
#> 72 Verwaltungskreis Bern-Mittelland Verwaltungskreis Bern-Mittelland
#>    old_bezirk_hist_id new_bezirk_hist_id old_step_c new_step_c
#> 1               10288              10288         29         21
#> 2               10288              10288         29         21
#> 3               10288              10288         29         21
#> 4               10289              10289         29         26
#> 5               10289              10289         26         26
#> 6               10286              10286         26         26
#> 7               10286              10286         29         26
#> 8               10302              10302         26         26
#> 9               10302              10302         29         26
#> 10              10106              10106         29         21
#> 11              10106              10106         29         21
#> 12              10104              10104         29         21
#> 13              10104              10104         29         21
#> 14              10104              10104         29         21
#> 15              10314              10314         26         26
#> 16              10314              10314         29         26
#> 17              10023              10023         26         26
#> 18              10023              10023         29         26
#> 20              10004              10004         29         21
#> 21              10004              10004         29         21
#> 22              10004              10004         29         21
#> 23              10004              10004         29         21
#> 24              10004              10004         29         21
#> 28              10300              10300         29         26
#> 29              10300              10300         26         26
#> 30              10302              10302         29         26
#> 31              10302              10302         26         26
#> 32              10061              10061         29         26
#> 33              10061              10061         26         26
#> 34              10107              10107         29         26
#> 35              10107              10107         26         26
#> 36              10104              10104         29         21
#> 37              10104              10104         29         21
#> 38              10104              10104         29         21
#> 39              10102              10102         29         26
#> 40              10102              10102         29         26
#> 41              10102              10102         26         26
#> 42              10231              10231         29         21
#> 43              10231              10231         29         21
#> 44              10084              10084         29         26
#> 45              10084              10084         26         26
#> 46              10317              10317         29         21
#> 47              10317              10317         29         21
#> 48              10317              10317         29         21
#> 49              10317              10317         29         21
#> 50              10314              10314         26         26
#> 51              10314              10314         29         26
#> 52              10279              10279         26         26
#> 53              10279              10279         29         26
#> 54              10033              10033         29         21
#> 55              10033              10033         29         21
#> 56              10029              10029         29         26
#> 57              10029              10029         26         26
#> 58              10178              10178         29         21
#> 59              10178              10178         29         21
#> 60              10178              10178         29         21
#> 61              10320              10320         29         26
#> 62              10320              10320         29         26
#> 63              10320              10320         26         26
#> 64              10320              10320         29         26
#> 65              10320              10320         29         26
#> 66              10320              10320         26         26
#> 67              10286              10286         26         26
#> 68              10286              10286         29         26
#> 69              10287              10287         26         26
#> 70              10287              10287         29         26
#> 71              10288              10288         26         26
#> 72              10288              10288         29         26
# }
```
