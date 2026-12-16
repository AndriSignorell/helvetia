# List and Clear the Local Cache

Downloads are kept in a local cache so that repeated calls are fast and
work offline. `cacheList()` shows what is stored, e.g. to see which
stands are available without network access; `cacheClear()` removes
entries, e.g. to free disk space or to force a complete new download.

## Usage

``` r
cacheList(source = NULL)

cacheClear(source = NULL)
```

## Arguments

- source:

  optional source name to restrict the operation to, one of `"agvch"`,
  `"pxweb"`, `"sdmx"`, `"area"`, `"geometry"`, `"themakart"`,
  `"priminfo"`; `NULL` for all sources.

## Value

`cacheList()` returns a data.frame with the columns `source`, `version`,
`file`, `sizeMb` and `modified`; it is an administrative table, not part
of the data model, and its columns follow the general naming rule.
`cacheClear()` returns the number of removed files invisibly.

## Details

The cache lives in
[`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html)`("helvetia", "cache")`;
set `options(helvetia.cacheDir = <path>)` to use another directory. A
single result is refreshed with the argument `refresh = TRUE` of the
respective data function.

Only files helvetia writes itself are listed and removed: the `.rds`
entries in the version directories that each source creates (e.g.
`pxweb/px-x-0102010000_101/`) and the ThemaKart archives (`set.zip`).
Other files and directories, also inside the cache directory or a source
directory, are left alone, and symbolic links are not followed.

## See also

Other swiss.source:
[`sourceInfo()`](https://andrisignorell.github.io/helvetia/reference/sourceInfo.md)

## Examples

``` r
cacheList()
#>      source      version                                          file sizeMb
#> 1      sdmx CL_AREA_NOAS                                    latest.rds   0.00
#> 2      sdmx DF_AREA_NOAS                                 structure.rds   0.00
#> 3      area      2013_18 level_17_CL_AREA_HIER_REGION_2026_DIFF_v2.rds   0.20
#> 4 themakart         2026                                       set.rds   0.00
#> 5 themakart         2026                                       set.zip  11.29
#> 6 themakart         sets                                     index.rds   0.00
#>              modified
#> 1 2026-12-16 07:50:44
#> 2 2026-12-16 07:50:43
#> 3 2026-12-16 07:50:46
#> 4 2026-12-16 07:50:29
#> 5 2026-12-16 07:50:29
#> 6 2026-12-16 07:50:42
```
