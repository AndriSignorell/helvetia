fixture <- function(name) test_path("fixtures", name)

read_fixture_csv <- function(name) {
  helvetia:::.readCsvText(paste(readLines(fixture(name), encoding = "UTF-8"),
                                  collapse = "\n"))
}

read_fixture_json <- function(name) {
  jsonlite::fromJSON(fixture(name), simplifyVector = FALSE)
}

skip_if_not_live <- function() {
  skip_if_not(identical(Sys.getenv("HELVETIA_LIVE"), "true"),
              "live tests disabled (set HELVETIA_LIVE=true)")
  skip_if_offline()
}

# design rules 3.3 (I): surface partial argument matches in the tests
# partial matching of arguments, attributes and list elements must not
# go unnoticed (design rules 3.3 I): attr(x, "themakart") once returned
# the attribute "themakartBase"
options(warnPartialMatchArgs = TRUE, warnPartialMatchAttr = TRUE,
        warnPartialMatchDollar = TRUE)
