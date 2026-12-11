test_that("shipped standard populations have the published totals", {
  s <- stdPop(c("esp-2013", "esp-1976", "who-2000", "segi-1960"))
  expect_named(s, c("standard_c", "age_from_n", "age_to_n", "age_open_l",
                    "weight_n", "prop_n"))
  tot <- tapply(s$weight_n, s$standard_c, sum)
  expect_equal(as.vector(tot[c("esp-2013", "esp-1976", "segi-1960", "who-2000")]),
               c(1e5, 1e5, 1e5, 100035))
  expect_equal(as.vector(tapply(s$prop_n, s$standard_c, sum)), rep(1, 4))
  expect_identical(as.vector(table(s$standard_c)[c("esp-2013", "esp-1976",
                                                   "who-2000", "segi-1960")]),
                   c(21L, 19L, 21L, 18L))
  # one open class per standard, at the top
  expect_identical(sum(s$age_open_l), 4L)
  for (g in split(s, s$standard_c)) {
    expect_true(g$age_open_l[nrow(g)])
    expect_identical(g$age_from_n[-1], g$age_to_n[-nrow(g)] + 1L)  # no gaps
  }
  esp <- stdPop()
  expect_identical(esp$weight_n[esp$age_from_n %in% c(0, 1, 90, 95)],
                   c(1000, 4000, 800, 200))
  expect_s3_class(sourceInfo(esp), "SourceInfo")
  expect_identical(sourceInfo(esp)$version, "esp-2013")
})

test_that("breaks merge classes, never split them", {
  e <- stdPop("esp-2013", breaks = "esp-1976")
  expect_identical(e$age_from_n, c(0L, 1L, seq(5L, 85L, 5L)))
  expect_identical(e$weight_n[nrow(e)], 2500)
  expect_true(is.na(e$age_to_n[nrow(e)]) && e$age_open_l[nrow(e)])
  expect_identical(e$age_to_n[1:2], c(0L, 4L))
  expect_equal(sum(e$weight_n), 1e5)

  e <- stdPop("esp-2013", breaks = c(0, 15, 65))
  expect_identical(e$weight_n, c(16000, 64500, 19500))
  expect_identical(e$age_to_n, c(14L, 64L, NA))

  expect_error(stdPop("segi-1960", breaks = "esp-2013"),
               "1, 90, 95 are not lower class bounds")
  expect_error(stdPop("segi-1960", breaks = c(0, 3)), "3 is not a lower")
  expect_error(stdPop(breaks = c(5, 10)), "start at 0")
  expect_error(stdPop(breaks = c(0, 10, 10)), "increase strictly")
  expect_error(stdPop(breaks = "foo"), "one of")
  expect_error(stdPop("esp-2020"))
})

local_popkanton_mock <- function(pop, env = parent.frame()) {
  local_mocked_bindings(popKanton = function(...) pop, .env = env)
}

fakePopKanton <- function(na = FALSE) {
  d <- expand.grid(age_n = 0:100, sex_c = c("m", "w"),
                   kanton_c = c("ZH", "BE"), stringsAsFactors = FALSE)
  d$jahr_n <- 2024L
  d$age_n <- as.integer(d$age_n)
  d$age_open_l <- d$age_n == 100L
  d$ch_n <- as.integer(ifelse(d$sex_c == "m", 100L, 120L) +
                         (d$kanton_c == "ZH") * 50L)
  if (na) d$ch_n[3] <- NA_integer_
  helvetia:::.attachSourceMetadata(d, helvetia:::.sourceMeta(
    "BFS PXWeb px-x-0102010000_101", "https://example.org", version = "2024",
    notes = "population type: test"))
}

test_that("stdPopCH sums the cantons and scales to 100 000", {
  local_popkanton_mock(fakePopKanton())
  ch <- stdPopCH(2024)
  expect_named(ch, c("standard_c", "jahr_n", "age_from_n", "age_to_n",
                     "age_open_l", "ch_n", "weight_n", "prop_n"))
  expect_identical(nrow(ch), 101L)
  expect_identical(unique(ch$standard_c), "ch-2024")
  expect_identical(ch$ch_n[1], 100L + 120L + 150L + 170L)
  expect_equal(sum(ch$weight_n), 1e5)
  expect_equal(sum(ch$prop_n), 1)
  expect_true(ch$age_open_l[101] && is.na(ch$age_to_n[101]))
  expect_identical(ch$age_to_n[1:3], 0:2)
  expect_match(sourceInfo(ch)$notes, "sum over all cantons", all = FALSE)

  s <- stdPopCH(2024, sex = TRUE)
  expect_identical(nrow(s), 202L)
  expect_identical(s$sex_c, rep(c("m", "w"), each = 101))
  expect_equal(sum(s$prop_n), 1)                       # joint distribution
  expect_equal(sum(s$prop_n[s$sex_c == "m"]), 250 / 540)

  e <- stdPopCH(2024, breaks = "esp-2013")
  expect_identical(e$age_from_n, stdPop()$age_from_n)
  expect_identical(e$ch_n[e$age_from_n == 95], 6L * 540L)   # 95..100+
  expect_equal(sum(e$ch_n), sum(ch$ch_n))
  expect_true(e$age_open_l[nrow(e)])

  es <- stdPopCH(2024, sex = TRUE, breaks = c(0, 50))
  expect_identical(es$ch_n, c(50L * 250L, 51L * 250L, 50L * 290L, 51L * 290L))
})

test_that("stdPopCH rejects missing cells and bad arguments", {
  local_popkanton_mock(fakePopKanton(na = TRUE))
  expect_error(stdPopCH(2024), "missing cell")
  expect_error(stdPopCH(c(2023, 2024)), "single whole number")
  expect_error(stdPopCH(2024, sex = NA), "TRUE or FALSE")
})

test_that("stdPopCH works live", {
  skip_if_not_live()
  ch <- stdPopCH(2023, breaks = "esp-2013")
  expect_identical(ch$age_from_n, stdPop()$age_from_n)
  expect_gt(sum(ch$ch_n), 8e6)
})


test_that("the non-permanent population gets its own standard code", {
  local_popkanton_mock(fakePopKanton())
  expect_identical(unique(stdPopCH(2024, population = "non-permanent")$standard_c),
                   "ch-2024-non-permanent")
})

test_that("abbreviations are resolved, duplicates dropped", {
  expect_identical(unique(stdPop(c("who", "esp-2013", "who-2000"))$standard_c),
                   c("who-2000", "esp-2013"))
  expect_error(stdPop("esp"), "ambiguous")
})
