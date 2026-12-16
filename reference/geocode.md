# Convert Swiss Addresses to Coordinates

Geocodes addresses with the search service of the Swiss federal
geoportal (api3.geo.admin.ch, origin `address`, based on the federal
building and dwelling register). Use it to place sites such as
practices, hospitals or schools on a map and, with
[`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md),
to assign them to municipalities.

## Usage

``` r
geocode(x, output = c("data.frame", "sf"))
```

## Arguments

- x:

  character vector of addresses, e.g. `"Waldwis 4 Madetswil"`.

- output:

  `"data.frame"`, or `"sf"` for an `sf` point object (rows without a
  match dropped).

## Value

One row per address with `adresse_x` (query), `treffer_x` (matched
address), `n_treffer_n` (number of hits), `x_n`, `y_n` (LV95), `lat_n`
and `lon_n`.

## Details

**Every address is sent to an external service.** Each element of `x` is
transmitted to api3.geo.admin.ch as a separate request. Do not geocode
addresses of persons (patients, insured persons, customers) this way
unless the legal basis and data protection rules of the data permit a
transfer to this service. Error messages name the host, the HTTP status
and the position of the address in `x`, never the address itself or the
response of the service, so that logs of automated runs do not contain
it.

Coordinates are returned in LV95 (EPSG:2056) with `x_n` as easting and
`y_n` as northing, matching the maps of this package, and as WGS84
latitude and longitude. Only the best match per address is kept;
`n_treffer_n` tells whether the address was ambiguous. Addresses without
a match give a row of `NA`.

## See also

[`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md).

Other swiss.spatial:
[`combineRegions()`](https://andrisignorell.github.io/helvetia/reference/combineRegions.md),
[`locate()`](https://andrisignorell.github.io/helvetia/reference/locate.md),
[`neighbours()`](https://andrisignorell.github.io/helvetia/reference/neighbours.md)

## Examples

``` r
# \donttest{
adr <- geocode(c("Bundesplatz 3 Bern", "Quaderaweg 3 Trimmis"))
locate(adr$x_n, adr$y_n)
#>       x_n     y_n n_treffer_n    stand_d gem_id   gem_x
#> 1 2600423 1199521           1 2026-01-01    351    Bern
#> 2 2761941 1196244           1 2026-01-01   3945 Trimmis
# }
```
