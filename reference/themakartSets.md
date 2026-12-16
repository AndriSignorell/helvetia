# List the Available ThemaKart Map Sets

Lists the yearly sets of generalised geometries for small-scale thematic
maps ("Kartengeometrien ThemaKart") published by the BFS. Use it to see
which map years can be requested with `setYear` in
[`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md).

## Usage

``` r
themakartSets(cache = TRUE, refresh = FALSE)
```

## Arguments

- cache:

  logical; if `TRUE`, results are read from and written to the local
  cache (see
  [`cacheList()`](https://andrisignorell.github.io/helvetia/reference/cacheList.md)).

- refresh:

  logical; if `TRUE`, the source is queried again even if a cached copy
  exists.

## Value

A data.frame with the columns `set_n` (year of the set), `dam_id`
(catalogue id), `published_d` and `url_x` (download link).

## Details

The sets are found through the search API of the BFS data catalogue.
Only the yearly sets from 2020 onwards are listed; the older BASIS/PRO
sets have a different structure and are not supported.

## See also

[`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md).

Other swiss.geometry:
[`geo-boundaries`](https://andrisignorell.github.io/helvetia/reference/geo-boundaries.md),
[`geoGewaesser()`](https://andrisignorell.github.io/helvetia/reference/geoGewaesser.md),
[`geoThemakart()`](https://andrisignorell.github.io/helvetia/reference/geoThemakart.md)

## Examples

``` r
# \donttest{
themakartSets()
#>   set_n   dam_id published_d
#> 1  2020 11927607  2020-02-14
#> 2  2021 15784603  2021-02-02
#> 3  2022 21245514  2022-01-31
#> 4  2023 24025646  2023-01-31
#> 5  2024 30566934  2024-02-01
#> 6  2025 33807959  2025-02-14
#> 7  2026 36390072  2026-02-02
#>                                                             url_x
#> 1 https://dam-api.bfs.admin.ch/hub/api/dam/assets/11927607/master
#> 2 https://dam-api.bfs.admin.ch/hub/api/dam/assets/15784603/master
#> 3 https://dam-api.bfs.admin.ch/hub/api/dam/assets/21245514/master
#> 4 https://dam-api.bfs.admin.ch/hub/api/dam/assets/24025646/master
#> 5 https://dam-api.bfs.admin.ch/hub/api/dam/assets/30566934/master
#> 6 https://dam-api.bfs.admin.ch/hub/api/dam/assets/33807959/master
#> 7 https://dam-api.bfs.admin.ch/hub/api/dam/assets/36390072/master
# }
```
