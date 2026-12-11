meta <- function() helvetia:::.parseBfsMetadata(read_fixture_json("pxweb_meta.json"))

# Region variable of the cube and a metadata variant with the 26 cantons.
regVar <- "Kanton (-) / Bezirk (>>) / Gemeinde (......)"
metaKanton <- function(ab = helvetia:::.kantonAbbrev) {
  m <- meta()
  i <- which(vapply(m$variables, `[[`, "", "code") == regVar)
  m$variables[[i]]$values <- c("8100", ab, "0001")
  m$variables[[i]]$valueTexts <- c("Schweiz", paste("-", ab, recycle0 = TRUE),
                                   "......0001 Aeugst am Albis")
  m
}


test_that("selection is resolved through metadata, not positions", {
  s <- helvetia:::.popSelection(meta(), NULL, "permanent")
  expect_identical(s$years, "2021")
  expect_identical(s$region, c("0001", "0002"))
  expect_identical(s$popType, "1")
  expect_identical(s$nat, "-99999")
  expect_identical(unname(s$sexMap[c("1", "2")]), c("m", "w"))
  expect_identical(s$age, c("0", "1", "100"))
  expect_identical(unname(s$ageOpen), c(FALSE, FALSE, TRUE))

  expect_identical(helvetia:::.popSelection(meta(), 2020, "non-permanent")$popType,
                   "2")
  expect_error(helvetia:::.popSelection(meta(), 1999, "permanent"),
               "not available")
  # duplicated years are dropped, the result is sorted
  expect_identical(
    helvetia:::.popSelection(meta(), c(2021, 2020, 2021), "permanent")$years,
    c("2020", "2021"))
})

test_that("cantons are resolved by label marker and checked against BFS", {
  s <- helvetia:::.popSelection(metaKanton(), 2021, "permanent",
                                level = "canton")
  expect_identical(s$region, helvetia:::.kantonAbbrev)
  # the municipality fixture holds a single canton, not all 26
  expect_error(helvetia:::.popSelection(meta(), 2021, "permanent",
                                        level = "canton"), "26 BFS cantons")
  expect_error(helvetia:::.popSelection(metaKanton(character(0)), 2021,
                                        "permanent", level = "canton"),
               "No canton level")
  expect_error(helvetia:::.popSelection(metaKanton(helvetia:::.kantonAbbrev[-26]),
                                        2021, "permanent", level = "canton"),
               "26 BFS cantons")
})

test_that("canton response is mapped to the data model in BFS order", {
  s <- helvetia:::.popSelection(metaKanton(), 2021, "permanent",
                                level = "canton")
  df <- helvetia:::.parseBfsData(read_fixture_json("pxweb_data.json"))
  df[[regVar]] <- c("BE", "BE", "ZH", "ZH")
  p <- helvetia:::.parsePop(df, s)

  expect_named(p, c("jahr_n", "kanton_id", "kanton_c", "sex_c", "age_n",
                    "age_open_l", "ch_n"))
  expect_identical(p$kanton_c, c("ZH", "ZH", "BE", "BE"))  # not alphabetic
  expect_identical(p$kanton_id, c(1L, 1L, 2L, 2L))
})

test_that("codes are matched as character, unknown codes are errors", {
  s <- helvetia:::.popSelection(meta(), 2021, "permanent")
  df <- helvetia:::.parseBfsData(read_fixture_json("pxweb_data.json"))
  ref <- helvetia:::.parsePop(df, s)
  for (f in list(as.integer, factor)) {          # age 0 must not vanish
    d <- df
    d[[s$var$sex]] <- f(d[[s$var$sex]])
    d[[s$var$age]] <- f(d[[s$var$age]])
    expect_identical(helvetia:::.parsePop(d, s), ref)
  }
  d <- df
  d[[s$var$age]][1] <- "999"
  expect_error(helvetia:::.parsePop(d, s), "Unmapped age code")
})

test_that("year blocks are checked for completeness", {
  s <- helvetia:::.popSelection(meta(), 2021, "permanent")
  q <- setNames(list("2021", s$region, s$popType, s$nat, s$sex, s$age),
                unlist(s$var[c("year", "region", "popType", "nat", "sex",
                               "age")]))
  df <- expand.grid(q, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  names(df) <- names(q)
  df$value <- NA_real_                           # unavailable cells are valid
  p <- helvetia:::.parsePop(df, s)
  expect_null(helvetia:::.popBlockProblem(p, s, "2021"))
  expect_match(helvetia:::.popBlockProblem(p[-1, ], s, "2021"), "11 of 12")
  expect_match(helvetia:::.popBlockProblem(p, s, "2020"), "other years")
  expect_match(helvetia:::.popBlockProblem(rbind(p[-1, ], p[2, ]), s, "2021"),
               "duplicated")
  # municipality stand of the block
  d <- as.Date("2025-04-06")
  ps <- helvetia:::.parsePop(df, s, d)
  expect_null(helvetia:::.popBlockProblem(ps, s, "2021", d))
  expect_match(helvetia:::.popBlockProblem(ps, s, "2021", d - 1),
               "other municipality stand")
  expect_match(helvetia:::.popBlockProblem(p, s, "2021", d),
               "other municipality stand")
})

test_that("canton blocks: number and abbreviation must agree", {
  s <- helvetia:::.popSelection(metaKanton(), 2021, "permanent",
                                level = "canton")
  q <- setNames(list("2021", s$region, s$popType, s$nat, s$sex, s$age),
                unlist(s$var[c("year", "region", "popType", "nat", "sex",
                               "age")]))
  df <- expand.grid(q, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  names(df) <- names(q)
  df$value <- 1
  p <- helvetia:::.parsePop(df, s)
  expect_null(helvetia:::.popBlockProblem(p, s, "2021"))
  p$kanton_c[p$kanton_c == "BE"] <- "ZH"         # Bern labelled as Zurich
  expect_match(helvetia:::.popBlockProblem(p, s, "2021"),
               "number and abbreviation")
})

test_that("response is mapped to the data model", {
  s <- helvetia:::.popSelection(meta(), 2021, "permanent")
  df <- helvetia:::.parseBfsData(read_fixture_json("pxweb_data.json"))
  p <- helvetia:::.parsePop(df, s, as.Date("2025-04-06"))

  expect_named(p, c("jahr_n", "gem_stand_d", "gem_id", "sex_c", "age_n",
                    "age_open_l", "ch_n"))
  expect_identical(unique(p$gem_stand_d), as.Date("2025-04-06"))
  expect_identical(p$sex_c, c("m", "m", "w", "w"))
  expect_identical(p$age_open_l, c(FALSE, TRUE, FALSE, TRUE))
  expect_identical(p$ch_n, c(7L, 1L, 9L, NA))     # "..." -> NA
})

test_that("variables are found by name and ambiguity is an error", {
  m <- meta()
  expect_identical(helvetia:::.bfsVariable(m, "Gemeinde")$code,
                   "Kanton (-) / Bezirk (>>) / Gemeinde (......)")
  expect_error(helvetia:::.bfsVariable(m, "Raumtyp"), "not found")
  expect_error(helvetia:::.bfsVariable(m, "e"), "ambiguous")
})

test_that("queries are chunked under the cell limit", {
  q <- list(a = 1:3, b = as.character(1:1000), c = 1:2)
  ch <- helvetia:::.chunkQuery(q, 1000)
  expect_true(all(vapply(ch, function(x) prod(lengths(x)), 0) <= 1000))
  expect_identical(unlist(lapply(ch, `[[`, "b"), use.names = FALSE), q$b)
  expect_length(helvetia:::.chunkQuery(q, 1e6), 1L)
})

test_that("the spatial reference is read from the table page", {
  html <- paste("<div><span>Stichtag: 31. Dezember</span>",
                "<span>Raumbezug:</span> <span>Gemeinden / 06.04.2025</span>",
                "</div>")
  r <- helvetia:::.parseSpatialRef(html)
  expect_identical(r$date, as.Date("2025-04-06"))
  expect_match(r$text, "Gemeinden / 06.04.2025")
  expect_true(is.na(helvetia:::.parseSpatialRef("<p>nothing</p>")$date))
})

# metaFun: metadata delivered by the API. The query mock answers with the
# complete cross product of the query (value = running number), minus the
# rows in calls$drop, and one JSON string per request (calls$chunks).
local_pop_mocks <- function(env = parent.frame(), metaFun = meta) {
  withr::local_options(helvetia.cacheDir = withr::local_tempdir(.local_envir = env),
                       .local_envir = env)
  calls <- new.env()
  calls$n <- 0L
  calls$online <- TRUE                  # API reachable
  calls$stand <- "2025-04-06"           # stand on the table page, NA: unreadable
  calls$drop <- integer(0)              # cells missing in the response
  calls$chunks <- 1L                    # POST requests per year
  local_mocked_bindings(
    .bfsMetadata = function(url) {
      if (!calls$online) stop("Connection to pxweb failed")
      metaFun()
    },
    .bfsSpatialRef = function(px) {
      d <- as.Date(calls$stand)
      list(date = d, text = if (!is.na(d))
        paste("Raumbezug: Gemeinden /", format(d, "%d.%m.%Y")) else NA)
    },
    .bfsQuery = function(url, query) {
      calls$n <- calls$n + 1L
      df <- expand.grid(query, KEEP.OUT.ATTRS = FALSE,
                        stringsAsFactors = FALSE)
      names(df) <- names(query)
      df$value <- as.numeric(seq_len(nrow(df)))
      if (length(calls$drop)) df <- df[-calls$drop, , drop = FALSE]
      attr(df, "queries") <- if (calls$chunks == 1L) "{\"query\":[]}" else
        sprintf("{\"year\":\"%s\",\"part\":%d}", query[[1L]],
                seq_len(calls$chunks))
      df
    }, .env = env)
  calls
}

test_that("popGemeinde: stand column, query and original retrievedAt kept", {
  calls <- local_pop_mocks()
  p1 <- popGemeinde(2021)
  expect_identical(unique(p1$gem_stand_d), as.Date("2025-04-06"))
  si1 <- sourceInfo(p1)
  expect_identical(si1$query, "{\"query\":[]}")
  expect_true(any(grepl("06.04.2025", si1$notes)))
  Sys.sleep(1.1)
  p2 <- popGemeinde(2021)                               # cache hit
  expect_identical(calls$n, 1L)
  expect_identical(sourceInfo(p2)$retrievedAt, si1$retrievedAt)
})

test_that("popGemeinde: years and ids must be whole numbers", {
  local_pop_mocks()
  expect_error(popGemeinde(year = 2021.9), "'year'")
  expect_error(popGemeinde(id = 1.5), "'id'")
  expect_error(popGemeinde(id = NA_real_), "'id'")
  expect_error(popGemeinde(year = integer(0)), "'year'")
  expect_error(popGemeinde(id = integer(0)), "'id'")
  expect_error(popGemeinde(2021, id = 9999), "'id'")
})

test_that("popGemeinde: duplicated years are fetched once", {
  calls <- local_pop_mocks()
  p <- popGemeinde(c(2021, 2021))
  expect_identical(calls$n, 1L)
  expect_identical(unique(p$jahr_n), 2021L)
})

test_that("popGemeinde: an incomplete response is an error, not cached", {
  calls <- local_pop_mocks()
  calls$drop <- 1L
  expect_error(popGemeinde(2021), "Incomplete PXWeb response")
  calls$drop <- integer(0)
  p <- popGemeinde(2021)                               # fetched again
  expect_identical(calls$n, 2L)
  expect_identical(nrow(p), 12L)
})

test_that("popGemeinde: POST selections of all years and requests kept", {
  calls <- local_pop_mocks()
  calls$chunks <- 2L
  si <- sourceInfo(popGemeinde(c(2021, 2020)))
  expect_identical(si$version, c("2020", "2021"))
  expect_identical(si$query,
                   sprintf("{\"year\":\"%s\",\"part\":%d}",
                           rep(c("2020", "2021"), each = 2), c(1L, 2L)))
})

test_that("popGemeinde: unknown stand gives NA with warning, not cached", {
  calls <- local_pop_mocks()
  calls$stand <- NA
  expect_warning(p <- popGemeinde(2021), "gem_stand_d is NA")
  expect_true(all(is.na(p$gem_stand_d)))
  expect_identical(nrow(cacheList("pxweb")), 0L)
})

test_that("popGemeinde: an older stand never labels new data", {
  calls <- local_pop_mocks()
  popGemeinde(2021)                                    # caches stand 06.04.2025
  # page unreadable, API fine: stand unknown, not the cached one
  calls$stand <- NA
  expect_warning(p <- popGemeinde(2021), "gem_stand_d is NA")
  expect_true(all(is.na(p$gem_stand_d)))
  # API offline: the cached metadata and the block cached with it fit together
  calls$stand <- "2025-04-06"
  calls$online <- FALSE
  expect_warning(p <- popGemeinde(2021), "cached copy")
  expect_identical(unique(p$gem_stand_d), as.Date("2025-04-06"))
  # ... but no new year is downloaded under the unverified stand
  expect_error(suppressWarnings(popGemeinde(2020)), "cannot be verified")
})

test_that("popGemeinde: metadata cached by 0.1.0 are not used", {
  calls <- local_pop_mocks()
  px <- "px-x-0102010000_101"
  old <- meta()                                        # no $spatial
  for (key in list("metadata", c("metadata", "v2"))) {
    path <- helvetia:::.cachePath("pxweb", px, key)
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    saveRDS(old, path)
  }
  calls$online <- FALSE
  expect_error(popGemeinde(2021), "Connection to pxweb failed")
  calls$online <- TRUE
  p <- popGemeinde(2021)
  expect_identical(unique(p$gem_stand_d), as.Date("2025-04-06"))
  m <- readRDS(helvetia:::.cachePath("pxweb", px, c("metadata", "v2")))
  expect_identical(m$spatial$date, as.Date("2025-04-06"))
})

test_that("popKanton: canton columns, notes and cache", {
  calls <- local_pop_mocks(metaFun = metaKanton)
  p1 <- popKanton(2021)
  expect_named(p1, c("jahr_n", "kanton_id", "kanton_c", "sex_c", "age_n",
                     "age_open_l", "ch_n"))
  expect_true(all(p1$kanton_c == kanton()$kanton_c[p1$kanton_id]))
  si1 <- sourceInfo(p1)
  expect_true("spatial level: canton" %in% si1$notes)
  p2 <- popKanton(c(2021, 2021))                       # cache hit, deduplicated
  expect_identical(calls$n, 1L)
  expect_identical(sourceInfo(p2)$retrievedAt, si1$retrievedAt)
})

test_that("popKanton: id is matched case-insensitively and validated", {
  local_pop_mocks(metaFun = metaKanton)
  expect_identical(unique(popKanton(2021, id = "zh")$kanton_c), "ZH")
  expect_error(popKanton(2021, id = "XX"), "not in the cube")
  expect_error(popKanton(2021, id = character(0)), "'id'")
  expect_error(popKanton(2021, id = NA_character_), "'id'")
  expect_error(popKanton(2021, id = 1), "'id'")
  expect_error(popKanton(year = 2021.5), "'year'")
  expect_error(popKanton(year = integer(0)), "'year'")
})

test_that("popKanton: an unreadable stand does not matter for cantons", {
  calls <- local_pop_mocks(metaFun = metaKanton)
  calls$stand <- NA
  expect_no_warning(popKanton(2021))
  expect_no_warning(popKanton(2021))                   # block is cached
  expect_identical(calls$n, 1L)
})

test_that("whole numbers: no Inf, no values beyond the integer range", {
  expect_error(helvetia:::.checkWhole(Inf, "year"), "'year'")
  expect_error(helvetia:::.checkWhole(3e9, "id"), "'id'")
  expect_error(helvetia:::.asYear(-Inf, "year"), "'year'")
  expect_error(helvetia:::.checkWhole("2021", "year"), "'year'")
  expect_silent(helvetia:::.checkWhole(c(1, 2147483647), "id"))
})

test_that("key validation rejects missing key values", {
  x <- data.frame(a = c(1, NA), b = 1:2)
  expect_error(helvetia:::.validateUniqueKey(x, c("a", "b")), "missing")
  expect_true(helvetia:::.validateUniqueKey(x, c("a", "b"), allowNA = "a"))
})

test_that("live: popGemeinde()", {
  skip_if_not_live()
  withr::local_options(helvetia.cacheDir = withr::local_tempdir())
  p <- popGemeinde(2021, id = 261)
  expect_identical(unique(p$gem_id), 261L)
  expect_true(any(p$age_open_l))
  expect_false(anyNA(p$gem_stand_d))
  expect_gt(unique(p$gem_stand_d), as.Date("2021-12-31"))
})

test_that("live: popKanton()", {
  skip_if_not_live()
  withr::local_options(helvetia.cacheDir = withr::local_tempdir())
  p <- popKanton(2021)
  expect_setequal(unique(p$kanton_c), kanton()$kanton_c)
  expect_identical(unique(p$kanton_c)[1:3], c("ZH", "BE", "LU"))
  expect_true(any(p$age_open_l))
  expect_false(anyNA(p$ch_n))
})
