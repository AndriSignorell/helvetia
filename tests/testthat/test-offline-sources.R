# Offline tests of the source wrappers and the HTTP layer: the network is
# replaced by mocks, so the paths from request to result run on CRAN.

agvchMock <- function(fixtureName = NULL, df = NULL, env = parent.frame()) {
  calls <- new.env()
  local_mocked_bindings(.agvchRequest = function(endpoint, ...) {
    calls$endpoint <- endpoint
    calls$query <- list(...)
    out <- if (is.null(df)) read_fixture_csv(fixtureName) else df
    attr(out, "url") <- paste0("https://agvch.test/", endpoint)
    out
  }, .env = env)
  calls
}

# Responses of curl_fetch_memory() in turn; records the number of calls.
curlSequence <- function(..., env = parent.frame()) {
  resp <- list(...)
  state <- new.env()
  state$n <- 0L
  local_mocked_bindings(curl_fetch_memory = function(url, handle) {
    state$n <- state$n + 1L
    r <- resp[[min(state$n, length(resp))]]
    if (inherits(r, "error")) stop(r)
    r
  }, .package = "curl", .env = env)
  local_mocked_bindings(.sleep = function(seconds) NULL, .env = env)
  state
}

httpResponse <- function(status, body = "") {
  list(status_code = status, content = charToRaw(body))
}


# AGVCH -----------------------------------------------------------------------

test_that("AGVCH requests are built and read as character columns", {
  seen <- NULL
  local_mocked_bindings(.httpText = function(url, ...) {
    seen <<- url
    "BfsCode,Name\n1,Aeugst am Albis\n"
  })
  df <- helvetia:::.agvchRequest("snapshot", date = "01-01-2021")
  expect_identical(seen,
    "https://www.agvchapp.bfs.admin.ch/api/communes/snapshot?date=01-01-2021")
  expect_identical(attr(df, "url"), seen)
  expect_identical(df$BfsCode, "1")
  expect_identical(helvetia:::.readCsvText("  \n"), data.frame())
})

test_that("gemeinde() fetches, parses and documents a snapshot", {
  calls <- agvchMock("agvch_snapshot.csv")
  g <- gemeinde("2021-01-01", cache = FALSE)
  expect_identical(calls$endpoint, "snapshot")
  expect_identical(calls$query$date, "01-01-2021")
  expect_identical(g$gem_id, c(1L, 2L, 2761L))
  expect_identical(sourceInfo(g)$version, "2021-01-01")
})

test_that("snapshot hierarchy problems are reported", {
  raw <- read_fixture_csv("agvch_snapshot.csv")
  odd <- raw[1L, ]
  odd$Parent <- "999999"
  expect_warning(helvetia:::.parseAgvchSnapshot(rbind(raw, odd), Sys.Date()),
                 "outside the")
  kt <- raw[raw$Parent == "", ]
  expect_error(helvetia:::.parseAgvchSnapshot(kt, Sys.Date()),
               "no municipalities")
})

test_that("gemeindeMutationen() passes the period and the territory flag", {
  calls <- agvchMock("agvch_mutations.csv")
  m <- gemeindeMutationen("2020-01-01", "2021-01-01", territoryExchange = TRUE,
                          cache = FALSE)
  expect_identical(calls$endpoint, "mutations")
  expect_identical(calls$query$startPeriod, "01-01-2020")
  expect_identical(calls$query$endPeriod, "01-01-2021")
  expect_identical(calls$query$includeTerritoryExchange, "true")
  expect_identical(nrow(m), 4L)
  expect_identical(sourceInfo(m)$version, "2020-01-01/2021-01-01")
  expect_error(gemeindeMutationen("2021-01-01", "2020-01-01"), "not be after")
})

test_that("every mutation type is classified", {
  mut <- function(oldH, newH, oldId = oldH, newId = newH, oldX = "A",
                  newX = "A", oldB = "1", newB = "1") {
    n <- max(length(oldH), length(newH))
    data.frame(old_hist_id = rep_len(oldH, n), new_hist_id = rep_len(newH, n),
               old_gem_id = rep_len(oldId, n), new_gem_id = rep_len(newId, n),
               old_gem_x = oldX, new_gem_x = newX,
               old_bezirk_hist_id = oldB, new_bezirk_hist_id = newB)
  }
  cl <- helvetia:::.classifyMutation
  expect_identical(cl(mut(NA, NA)), "other")
  expect_identical(cl(mut(NA, 5)), "creation")
  expect_identical(cl(mut(5, NA)), "abolition")
  expect_identical(cl(mut(c(1, 2), 3)), "merger")
  expect_identical(cl(mut(1, c(2, 3))), "split")
  expect_identical(cl(mut(c(1, 2), c(3, 4), oldId = c(10, 11),
                          newId = c(11, 10))), "territory-exchange")
  expect_identical(cl(mut(c(1, 2), c(3, 4), oldId = c(10, 11),
                          newId = c(12, 13))), "reorganisation")
  expect_identical(cl(mut(1, 2, oldId = 7, newId = 7)), "other")
  expect_identical(cl(mut(1, 2, oldId = 7, newId = 8, newX = "B")),
                   "rename-renumber")
})

test_that("raumgliederung() requests the levels in the chosen language", {
  raw <- data.frame(HistoricalCode = c("1", "2"), BfsCode = c("1", "2"),
                    Name = c("A", "B"), GDETYP2020_9 = c("11", "12"),
                    stringsAsFactors = FALSE)
  calls <- agvchMock(df = raw)
  r <- raumgliederung("2021-01-01", typology = "GDETYP", lang = "fr",
                      cache = FALSE)
  expect_identical(calls$endpoint, "levels")
  expect_identical(calls$query$labelLanguages, "fr")
  expect_identical(calls$query$date, "01-01-2021")
  expect_identical(r$value_x, c("11", "12"))
  expect_identical(r$stand_d, rep(as.Date("2021-01-01"), 2L))
  expect_s3_class(sourceInfo(r), "SourceInfo")
  expect_error(raumgliederung(lang = "rm"), "should be one of")
})


# HTTP layer --------------------------------------------------------------------

test_that("URLs are built with escaped query values", {
  b <- helvetia:::.buildUrl
  expect_identical(b("https://x.test/a"), "https://x.test/a")
  expect_identical(b("https://x.test/a", list(q = "Bern 3", n = 2)),
                   "https://x.test/a?q=Bern%203&n=2")
  expect_identical(b("https://x.test/a?x=1", list(q = "b")),
                   "https://x.test/a?x=1&q=b")
})

test_that("requests are retried on 5xx and connection errors only", {
  s <- curlSequence(httpResponse(503L), httpResponse(200L, "ok"))
  expect_identical(rawToChar(helvetia:::.http("https://x.test")$content), "ok")
  expect_identical(s$n, 2L)

  s <- curlSequence(simpleError("Connection reset"), httpResponse(200L, "ok"))
  expect_identical(helvetia:::.http("https://x.test")$status_code, 200L)
  expect_identical(s$n, 2L)

  s <- curlSequence(httpResponse(404L, "not here"))
  expect_error(helvetia:::.http("https://x.test"), "HTTP 404.*not here")
  expect_identical(s$n, 1L)

  s <- curlSequence(httpResponse(503L))
  expect_error(helvetia:::.http("https://x.test", tries = 3L), "HTTP 503")
  expect_identical(s$n, 3L)
})

test_that("text responses lose a BOM and are UTF-8; JSON is parsed", {
  bom <- rawToChar(as.raw(c(0xef, 0xbb, 0xbf)))
  curlSequence(httpResponse(200L, paste0(bom, "Zürich")))
  txt <- helvetia:::.httpText("https://x.test", query = list(a = 1))
  expect_identical(txt, "Zürich")
  expect_identical(Encoding(txt), "UTF-8")

  body <- NULL
  local_mocked_bindings(.httpText = function(url, query = NULL, headers = NULL,
                                             postJson = NULL) {
    body <<- postJson
    '{"a": [1, 2]}'
  })
  expect_identical(helvetia:::.httpJson("https://x.test", post = list(k = "v")),
                   list(a = list(1L, 2L)))
  expect_identical(as.character(body), '{"k":"v"}')
})

test_that("downloads are checked, retried and moved into place", {
  local_mocked_bindings(.sleep = function(seconds) NULL)
  dest <- file.path(withr::local_tempdir(), "sub", "f.zip")
  n <- 0L
  local_mocked_bindings(curl_download = function(url, destfile, ...) {
    n <<- n + 1L
    if (n == 1L) stop("HTTP error 503.")
    writeLines("payload", destfile)
    destfile
  }, .package = "curl")
  dl <- helvetia:::.downloadChecked("https://x.test/f.zip", dest)
  expect_identical(n, 2L)
  expect_identical(dl$path, dest)
  expect_identical(dl$md5, unname(tools::md5sum(dest)))
  expect_length(list.files(dirname(dest), pattern = "part$"), 0L)

  n <- 0L
  local_mocked_bindings(curl_download = function(url, destfile, ...) {
    n <<- n + 1L
    stop("HTTP error 404.")
  }, .package = "curl")
  expect_error(helvetia:::.downloadChecked("https://x.test/f.zip", dest), "404")
  expect_identical(n, 1L)

  local_mocked_bindings(curl_download = function(url, destfile, ...) {
    file.create(destfile)
    destfile
  }, .package = "curl")
  expect_error(helvetia:::.downloadChecked("https://x.test/f.zip", dest),
               "empty file")
})

test_that("the first downloadable URL wins, else all errors are listed", {
  local_mocked_bindings(.downloadChecked = function(url, dest, ...) {
    if (grepl("bad", url)) stop("gone")
    list(path = dest, url = url)
  })
  expect_identical(helvetia:::.downloadFirst(c("https://bad", "https://ok"),
                                             "d")$url, "https://ok")
  expect_error(helvetia:::.downloadFirst(c("https://bad1", "https://bad2"), "d"),
               "bad1: gone\nhttps://bad2: gone")
})


# swissBOUNDARIES3D -------------------------------------------------------------

stacPage <- function(id, date, nextUrl = NULL) {
  list(features = list(list(id = id,
         properties = list(datetime = paste0(date, "T00:00:00Z")),
         assets = list(g = list(href = sprintf("https://x.test/%s.gpkg.zip", id),
                                type = "application/x.geopackage+zip")))),
       links = if (!is.null(nextUrl)) list(list(rel = "next", href = nextUrl))
               else list())
}

writeBoundaries <- function(dir, layer = "tlm_hoheitsgebiet") {
  sq <- function(x) sf::st_polygon(list(cbind(c(x, x + 1e3, x + 1e3, x, x),
    c(1.2e6, 1.2e6, 1.2e6 + 1e3, 1.2e6 + 1e3, 1.2e6))))
  g <- sf::st_sf(bfs_nummer = c(1L, 2L, 9999L), name = c("A", "B", "See"),
                 objektart = c("Gemeindegebiet", "Gemeindegebiet",
                               "Kantonsgebiet"),
                 geom = sf::st_sfc(sq(2.6e6), sq(2.602e6), sq(2.604e6),
                                   crs = 2056))
  gpkg <- file.path(dir, "swissBOUNDARIES3D_1_5_LV95_LN02.gpkg")
  sf::st_write(g, gpkg, layer = layer, quiet = TRUE)
  gpkg
}

test_that("STAC releases are collected over all pages", {
  pages <- list("p1" = stacPage("r2021", "2021-01-01", "p2"),
                "p2" = stacPage("r2020", "2020-01-01"))
  first <- helvetia:::.stacUrl
  local_mocked_bindings(.httpJson = function(url, ...)
    pages[[if (identical(url, first)) "p1" else url]])
  it <- helvetia:::.stacBoundaries()
  expect_identical(it$id, c("r2020", "r2021"))            # sorted by date
})

test_that("the municipal layer is found in the GeoPackage", {
  d <- withr::local_tempdir()
  out <- helvetia:::.readBoundaries(writeBoundaries(d), as.Date("2021-01-01"))
  expect_identical(out$gem_id, 1:2)
  bad <- writeBoundaries(withr::local_tempdir(), layer = "tlm_kantonsgebiet")
  expect_error(helvetia:::.readBoundaries(bad, Sys.Date()), "not found")
})

test_that("geoGemeinde(source = 'swissboundaries3d') runs end to end", {
  withr::local_options(helvetia.cacheDir = withr::local_tempdir())
  src <- withr::local_tempdir()
  gpkg <- writeBoundaries(src)
  zipFile <- file.path(withr::local_tempdir(), "b.zip")
  withr::with_dir(src, utils::zip(zipFile, basename(gpkg), flags = "-q"))
  items <- data.frame(id = c("r2020", "r2021"),
                      date = as.Date(c("2020-01-01", "2021-01-01")),
                      href = c("https://x.test/r2020.gpkg.zip",
                               "https://x.test/r2021.gpkg.zip"))
  local_mocked_bindings(
    .stacBoundaries = function() items,
    .downloadChecked = function(url, dest, ...) {
      dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
      file.copy(zipFile, dest, overwrite = TRUE)
      list(path = dest, url = url, retrievedAt = Sys.time(), md5 = "x")
    })
  expect_message(
    g <- geoGemeinde("2021-06-01", source = "swissboundaries3d", crs = 4326),
    "release r2021")
  expect_s3_class(g, "sf")
  expect_identical(g$gem_id, 1:2)
  expect_identical(g$stand_d, rep(as.Date("2021-01-01"), 2L))
  expect_identical(sf::st_crs(g)$epsg, 4326L)
  expect_identical(sourceInfo(g)$version, "r2021")
  # second call: from the cache, without download
  local_mocked_bindings(.downloadChecked = function(...) stop("no download"))
  expect_no_error(suppressMessages(
    geoGemeinde("2021-06-01", source = "swissboundaries3d")))
})


# ThemaKart catalogue and districts -----------------------------------------

test_that("the ThemaKart catalogue is read over all pages", {
  item <- function(set, id) list(
    description = list(titles = list(
      main = sprintf("Kartengeometrien ThemaKart - Set %d", set))),
    ids = list(damId = id), bfs = list(embargo = sprintf("%d-03-01T08:30", set)),
    links = list(list(rel = "master", href = sprintf("https://x.test/%d", id))))
  skips <- integer()
  local_mocked_bindings(.httpJson = function(url, query = NULL, ...) {
    skips <<- c(skips, query$skip)
    if (query$skip == 0L) list(data = list(item(2024, 2), item(2023, 1)), total = 3L)
    else list(data = list(item(2025, 3)), total = 3L)
  })
  s <- themakartSets(cache = FALSE)
  expect_identical(skips, c(0L, 2L))
  expect_identical(s$set_n, 2023:2025)
  expect_identical(s$published_d, as.Date(sprintf("%d-03-01", 2023:2025)))
  expect_s3_class(sourceInfo(s), "SourceInfo")
})

test_that("geoBezirk() reads the district layer", {
  dir <- local_themakart()
  # the miniature set has no districts; add a layer
  sf::st_write(sf::st_sf(id = 101:103, name = c("X", "Y", "Z"),
                         geometry = square_sfc(2600000 + c(0, 1e4, 2e4),
                                               rep(1200000, 3))),
               file.path(dir, "01_INST", "gf", "K4bezk20230101gf_ch2007Poly.shp"),
               quiet = TRUE)
  bz <- geoBezirk(crs = 4326)
  expect_identical(bz$bezirk_id, 101:103)
  expect_identical(sf::st_crs(bz)$epsg, 4326L)
})


# geocode and NOAS ----------------------------------------------------------------

test_that("geocode() handles missing addresses, errors and sf output", {
  js <- list(results = list(list(attrs = list(
    label = "<b>Bundesplatz 3</b> 3011 Bern", detail = "bundesplatz 3 3011 bern",
    lat = 46.9466, lon = 7.4441, y = 2600421.6, x = 1199580.8))))
  local_mocked_bindings(.httpJson = function(url, query, ...) js)
  g <- geocode(c("Bundesplatz 3 Bern", NA), output = "sf")
  expect_s3_class(g, "sf")
  expect_identical(nrow(g), 1L)                      # the NA has no point
  expect_identical(sf::st_crs(g)$epsg, 2056L)
  expect_s3_class(sourceInfo(g), "SourceInfo")

  local_mocked_bindings(.httpJson = function(url, query, ...)
    stop("Connection to api3.geo.admin.ch failed"))
  expect_error(geocode(c("a", "b")), "address 1 of 2.*no connection")
})

test_that("noas() reads the SDMX codelist and falls back to the shipped copy", {
  xml <- paste(readLines(fixture("sdmx_codelist.xml"), encoding = "UTF-8"),
               collapse = "\n")
  local_mocked_bindings(.httpText = function(url, ...) xml)
  # the fixture holds only part of the codelist
  expect_warning(n <- noas(4, cache = FALSE), "classes per level")
  expect_true(nrow(n) > 0L)
  expect_true(all(n$level_n == 4L))
  expect_match(sourceInfo(n)$url, "codelist/all/CL_AREA_NOAS/latest")

  local_mocked_bindings(.httpText = function(url, ...) stop("offline"))
  expect_message(n <- noas(17, cache = FALSE), "shipped with helvetia")
  expect_identical(nrow(n), 17L)
})


# PXWeb ---------------------------------------------------------------------------

test_that("PXWeb metadata, values and totals are looked up", {
  local_mocked_bindings(.httpJson = function(url, ...)
    read_fixture_json("pxweb_meta.json"))
  meta <- helvetia:::.bfsMetadata("https://x.test/px")
  sex <- helvetia:::.bfsVariable(meta, "Geschlecht")
  expect_identical(helvetia:::.bfsValue(sex, "^Frau$"), "2")
  expect_error(helvetia:::.bfsValue(sex, "Divers"), "not found")
  expect_error(helvetia:::.bfsValue(sex, "a"), "ambiguous")
  expect_identical(helvetia:::.bfsTotal(sex), "-99999")
  typ <- helvetia:::.bfsVariable(meta, "Bev")
  typ$values[1] <- "x"                      # no code -99999: by value text
  typ$valueTexts[2] <- "Total"
  expect_identical(helvetia:::.bfsTotal(typ), "2")
})

test_that("the PXWeb cell limit is read once, with a fallback", {
  env <- helvetia:::.pxwebEnv
  withr::defer(rm(list = ls(env), envir = env))
  rm(list = ls(env), envir = env)
  local_mocked_bindings(.httpJson = function(url, query, ...)
    list(maxValues = 5000))
  expect_identical(helvetia:::.bfsMaxCells(), 5000)
  local_mocked_bindings(.httpJson = function(...) stop("must not be called"))
  expect_identical(helvetia:::.bfsMaxCells(), 5000)       # cached
  rm(list = ls(env), envir = env)
  local_mocked_bindings(.httpJson = function(...) stop("offline"))
  expect_identical(helvetia:::.bfsMaxCells(), 1e5)
})

test_that("PXWeb queries are split into chunks and bound together", {
  local_mocked_bindings(.sleep = function(seconds) NULL)
  bodies <- list()
  local_mocked_bindings(.httpJson = function(url, post, ...) {
    bodies[[length(bodies) + 1L]] <<- post
    ages <- unlist(post$query[[2L]]$selection$values)
    list(columns = list(list(code = "Jahr", type = "t"),
                        list(code = "Alter", type = "d"),
                        list(code = "N", type = "c")),
         data = lapply(ages, function(a)
           list(key = list("2021", a), values = list(if (a == "2") "..." else "1"))))
  })
  q <- list(Jahr = "2021", Alter = as.character(0:4))
  res <- helvetia:::.bfsQuery("https://x.test/px", q, maxCells = 2)
  expect_length(bodies, 3L)
  expect_identical(res$Alter, as.character(0:4))
  expect_identical(res$value, c(1, 1, NA, 1, 1))
  expect_identical(res$valueRaw[3], "...")
  expect_length(attr(res, "queries"), 3L)
  expect_match(attr(res, "queries")[1], '"filter":"item"')
  expect_error(helvetia:::.chunkQuery(list(a = 1:3, b = 1:3), 2),
               "too small")
})
