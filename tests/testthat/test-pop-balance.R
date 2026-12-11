balMeta <- function()
  helvetia:::.parseBfsMetadata(read_fixture_json("pxweb_balance_meta.json"))

test_that("balance selection is resolved through metadata and labels", {
  s <- helvetia:::.balanceSelection(balMeta(), NULL)
  expect_identical(s$years, "2025")
  expect_identical(s$component, as.character(0:13))
  expect_identical(unname(s$componentMap[c("0", "2", "7", "12", "13")]),
                   c("stock-start", "deaths", "type-change", "stock-end",
                     "change"))
  expect_identical(unname(s$natMap[c("0", "1", "2")]),
                   c("total", "swiss", "foreign"))
  expect_identical(unname(s$sexMap[c("1", "2")]), c("m", "w"))
  # ages from the labels, not the codes
  expect_identical(s$age, c("1", "2", "100", "101"))
  expect_identical(unname(s$ageMap), c(0L, 1L, 99L, NA))
  expect_identical(unname(s$ageOpen), c(FALSE, FALSE, TRUE, FALSE))

  expect_identical(helvetia:::.balanceSelection(balMeta(), 2024)$years, "2024")
  expect_error(helvetia:::.balanceSelection(balMeta(), 1960), "not available")
})

test_that("a new component in the cube is an error, not silently dropped", {
  m <- balMeta()
  i <- which(vapply(m$variables, `[[`, "", "code") ==
               "Demografische Komponente")
  m$variables[[i]]$values <- c(m$variables[[i]]$values, "14")
  m$variables[[i]]$valueTexts <- c(m$variables[[i]]$valueTexts, "Neu")
  expect_error(helvetia:::.balanceSelection(m, NULL), "Unknown component")
})

test_that("balance response is mapped to the data model", {
  s <- helvetia:::.balanceSelection(balMeta(), 2025)
  df <- helvetia:::.parseBfsData(read_fixture_json("pxweb_balance_data.json"))
  b <- helvetia:::.parseBalance(df, s)

  expect_named(b, c("jahr_n", "component_c", "nat_c", "sex_c", "age_n",
                    "age_open_l", "ch_n"))
  d <- b[b$component_c == "deaths" & b$nat_c == "total", ]
  expect_identical(d$sex_c, rep(c("m", "w"), each = 3))
  expect_identical(d$age_n, rep(c(0L, 99L, NA), 2))
  expect_identical(d$age_open_l, rep(c(FALSE, TRUE, FALSE), 2))
  expect_identical(d$ch_n, c(120L, 850L, 3L, 95L, 2100L, NA))   # "..." -> NA
  expect_identical(b$ch_n[b$component_c == "net-migration"], -12L)
  expect_identical(b$component_c[1], "stock-start")             # cube order
})

local_balance_mocks <- function(env = parent.frame()) {
  withr::local_options(helvetia.cacheDir = withr::local_tempdir(.local_envir = env),
                       .local_envir = env)
  calls <- new.env()
  calls$n <- 0L
  local_mocked_bindings(
    .bfsMetadata = function(url) balMeta(),
    # a complete grid of the requested cells; the parser itself is tested
    # with the (partial) response fixture above
    .bfsQuery = function(url, query) {
      calls$n <- calls$n + 1L
      calls$query <- query
      df <- expand.grid(query, stringsAsFactors = FALSE)
      df$value <- seq_len(nrow(df))
      attr(df, "queries") <- "{\"query\":[]}"
      df
    }, .env = env)
  calls
}

test_that("popBalance: deaths by default, filters on the cached year", {
  calls <- local_balance_mocks()
  d <- popBalance(2025)
  expect_identical(unique(d$component_c), "deaths")
  expect_identical(unique(d$nat_c), "total")
  expect_identical(nrow(d), 8L)                   # 2 sexes x 4 age codes
  expect_identical(unique(d$jahr_n), 2025L)
  expect_false(anyNA(d$ch_n))
  # the whole year is requested once, all components and nationalities
  expect_identical(lengths(unname(calls$query)), c(1L, 3L, 2L, 4L, 14L))

  b <- popBalance(2025, component = c("deaths", "stock-start"),
                  nationality = c("total", "swiss"))
  expect_identical(calls$n, 1L)                                 # cache hit
  expect_setequal(unique(b$component_c), c("deaths", "stock-start"))
  expect_setequal(unique(b$nat_c), c("total", "swiss"))
  expect_identical(sourceInfo(b)$query, "{\"query\":[]}")
  expect_identical(sourceInfo(b)$version, "2025")
})

test_that("popBalance: arguments are validated", {
  local_balance_mocks()
  expect_error(popBalance(2025.5), "'year'")
  expect_error(popBalance(2025, component = "death-rate"), "'component'")
  expect_error(popBalance(2025, nationality = "eu"), "'nationality'")
  expect_error(popBalance(1960), "not available")
})

test_that("live: popBalance()", {
  skip_if_not_live()
  withr::local_options(helvetia.cacheDir = withr::local_tempdir())
  d <- popBalance(2023)
  expect_identical(unique(d$component_c), "deaths")
  expect_true(any(d$age_open_l))
  expect_gt(sum(d$ch_n, na.rm = TRUE), 60000)                  # ~72'000 deaths
  b <- popBalance(2023, component = c("stock-start", "stock-end"))
  expect_gt(sum(b$ch_n[b$component_c == "stock-end"]), 8.5e6)
})
