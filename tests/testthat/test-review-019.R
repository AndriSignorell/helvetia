# helvetia 0.1.9 | Zusätzliche Regressionstests
# Unter tests/testthat/ ablegen. Die Tests verwenden die vorhandenen
# Hilfsfunktionen und Fixtures. Sie beschreiben das gewünschte Verhalten.
# Alle Dateizugriffe zum Schreiben und Löschen bleiben in temporären Ordnern.
# Aus dem Paketverzeichnis mit installiertem helvetia
# library(helvetia)
# testthat::test_dir("tests/testthat", package = "helvetia", filter = "review-019")

test_that("cacheClear preserves unrelated files even inside a custom root", {
  root <- withr::local_tempdir()
  withr::local_options(helvetia.cacheDir = root)
  keep <- file.path(root, "analysis.R")
  writeLines("1 + 1", keep)
  helvetia:::.cached("agvch", "snapshot", "2024-01-01", function() 1L)
  suppressMessages(cacheClear())
  expect_true(file.exists(keep))
  expect_equal(nrow(cacheList()), 0L)
})

test_that("an empty mutation period has the usual typed columns", {
  raw <- read_fixture_csv("agvch_mutations.csv")
  parse <- helvetia:::.parseAgvchMutations
  expect_identical(parse(raw[0, ]), parse(raw)[0, ])
})

test_that("all standards in a multiple selection must be valid", {
  expect_error(stdPop(c("esp-2013", "esp-2103")), "standard")
})

test_that("noas does not catch argument errors as connection failures", {
  expect_error(suppressMessages(noas(cache = NA)), "cache")
  expect_error(suppressMessages(noas(refresh = 1)), "refresh")
})

test_that("dates are checked before any query", {
  expect_error(helvetia:::.asDate("01-02-2024"), "date")
  expect_error(helvetia:::.asDate("2024-02-01junk"), "date")
})

review_balance <- function(incomplete = FALSE, env = parent.frame()) {
  withr::local_options(helvetia.cacheDir = withr::local_tempdir(.local_envir = env),
                       .local_envir = env)
  local_mocked_bindings(
    .bfsMetadata = function(url)
      helvetia:::.parseBfsMetadata(read_fixture_json("pxweb_balance_meta.json")),
    .bfsQuery = function(url, query) {
      if (incomplete)
        return(helvetia:::.parseBfsData(read_fixture_json("pxweb_balance_data.json")))
      d <- expand.grid(query, stringsAsFactors = FALSE)
      d$Jahr <- "2025"
      d$value <- 1
      d
    },
    .env = env)
}

test_that("component and nationality typos are rejected before querying", {
  review_balance()
  expect_error(popBalance(2025, c("deaths", "birhts")), "component")
  expect_error(popBalance(2025, nationality = c("total", "swiiss")), "nationality")
})

test_that("an incomplete annual balance block is not stored", {
  review_balance(incomplete = TRUE)
  # The fixture represents only nine cells of a 1 x 3 x 2 x 4 x 14 request.
  expect_error(popBalance(2025))
  expect_false(file.exists(helvetia:::.cachePath("pxweb", "px-x-0102020000_103", "2025")))
})

test_that("an answer from a different year is rejected", {
  review_balance()
  expect_error(popBalance(2024))
})

test_that("a local map can be plotted without the optional set year", {
  local_themakart()
  withr::local_options(helvetia.themakartSet = NULL)
  withr::local_pdf(NULL)
  expect_no_error(plotMap(geoKanton()))
})

test_that("an empty set of regions returns an empty sf with its CRS", {
  local_themakart()
  g <- geoKanton()
  x <- combineRegions(g, rep(NA_character_, nrow(g)))
  expect_s3_class(x, "sf")
  expect_equal(nrow(x), 0L)
  expect_equal(sf::st_crs(x), sf::st_crs(g))
})

test_that("mixed known and unknown map ids are reported", {
  local_themakart()
  expect_warning(combineRegions(geoKanton(), c("a", "b"), id = c(1, 999)), "999")
})

test_that("an old area cache cannot leak the old column name", {
  withr::local_options(helvetia.cacheDir = withr::local_tempdir())
  nom <- helvetia:::.parseNoas(helvetia:::.noasInternal())
  nom <- nom[nom$level_n == 4, ]
  raw <- read_fixture_csv("sdmx_area.csv")
  st <- list(periods = data.frame(code = "A4", name_de = "2013-2018"),
             regionCodelist = "CL_AREA_HIER_REGION_2026_DIFF",
             gemStand = as.Date("2026-01-01"), dims = list(id = c("NOAS","PERIOD","REGION")))
  old <- helvetia:::.parseArea(raw, nom, "2013/18", st$gemStand)
  names(old)[names(old) == "area_ha_n"] <- "area_ha"
  attr(old, "source") <- helvetia:::.sourceMeta("old", "example")
  helvetia:::.cached("area", "2013/18", c("level", 4, st$regionCodelist), function() old)
  local_mocked_bindings(.areaStructure = function() st, noas = function(...) nom,
                        .sdmxData = function(...) raw)
  x <- arealGemeinde("2013/18", 4)
  expect_true("area_ha_n" %in% names(x))
})

test_that("geocoding errors do not include the address", {
  local_mocked_bindings(curl_fetch_memory = function(url, handle)
    list(status_code = 400L, content = charToRaw("bad request")), .package = "curl")
  err <- tryCatch(geocode("Testweg 123"), error = identity)
  expect_s3_class(err, "error")
  expect_false(grepl("Testweg", conditionMessage(err), fixed = TRUE))
})

test_that("duplicate years behave as in popGemeinde", {
  review_balance()
  expect_equal(nrow(popBalance(c(2025, 2025))), 8L)
})

test_that("the visible source survives a union of ThemaKart polygons", {
  local_themakart()
  g <- geoKanton()
  reg <- combineRegions(g, c("A", "A", "B"))
  withr::local_pdf(NULL)
  called <- FALSE
  local_mocked_bindings(stampBfs = function(...) { called <<- TRUE })
  plotMap(reg)
  expect_true(called)
})

test_that("multiple sets are searched for the closest preceding date", {
  local_no_themakart_dir()
  root <- withr::local_tempdir()
  write_layer <- function(year, day) {
    d <- file.path(root, year)
    dir.create(d)
    g <- sf::st_sf(id = 1L, geometry = square_sfc(2600000, 1200000))
    sf::st_write(g, file.path(d, paste0("K4polg", day, "gf_ch2007Poly.shp")),
                 quiet = TRUE)
  }
  write_layer(2022, "20220101")
  write_layer(2023, "20220501")
  local_mocked_bindings(
    themakartSets = function(...) data.frame(set_n = c(2022L, 2023L)),
    .themakartDir = function(setYear, cache, refresh)
      list(dir = file.path(root, setYear), set = list(set_n = setYear, url_x = "x")))
  g <- suppressMessages(geoGemeinde("2022-06-01"))
  expect_equal(g$stand_d, as.Date("2022-05-01"))
})
