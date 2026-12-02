#' Get the Population by Canton, Sex and Age
#'
#' Returns the permanent (or non-permanent) resident population on 31
#' December by canton, sex and single year of age, from the BFS population
#' statistics STATPOP. It is the standard denominator for cantonal rates and
#' the basis for age-standardisation.
#'
#' The data come from the BFS PXWeb cube `px-x-0102010000_101`. All
#' selections are made through the cube metadata: variables are found by
#' name, cantons by their level marker in the value labels and their
#' two-letter abbreviations, the requested years are validated against the
#' available ones and sex is mapped explicitly (`1 = "m"`, `2 = "w"`). The
#' open top age class ("100 Jahre und mehr") is kept as `age_n = 100` and
#' flagged with `age_open_l = TRUE`; it must not be read as the exact age
#' 100.
#'
#' Large requests are split automatically to respect the cell limit of the
#' API. Each year is cached for the whole of Switzerland; `id` only filters
#' the result. Cells the source marks as unavailable are `NA`. Every year
#' block is checked for completeness (one row per canton, sex and age)
#' before it is cached and when it is read from the cache.
#' [sourceInfo()] keeps the POST selections and the time of the original
#' download of each year.
#'
#' @param year vector of statistical years (whole numbers). The default
#'   `NULL` uses the most recent year available.
#' @param id optional vector of two-letter canton abbreviations to keep,
#'   e.g. `c("ZH", "BE")`, matched case-insensitively; `NULL` returns all
#'   cantons.
#' @param population population type, `"permanent"` (ständige
#'   Wohnbevölkerung) or `"non-permanent"` (nichtständige
#'   Wohnbevölkerung).
#' @inheritParams gemeinde
#'
#' @return A data.frame with the columns `jahr_n`, `kanton_id` (official
#'   BFS number), `kanton_c` (abbreviation), `sex_c` (`"m"`, `"w"`), `age_n`,
#'   `age_open_l` and `ch_n` (number of persons), sorted by year, `kanton_id`,
#'   sex and age. The key is `jahr_n` + `kanton_id` + `sex_c` + `age_n`; the
#'   canton columns join directly with [kanton()].
#'
#' @family swiss.statistics
#' @concept population
#' @concept demographics
#' @concept canton
#' @seealso [kanton()], [popGemeinde()].
#' @examples
#' \dontrun{
#' pop <- popKanton(year = 2021)
#' # na.pass: a missing cell gives an unknown total, not a smaller one
#' popTotal <- aggregate(ch_n ~ kanton_c, data = pop, FUN = sum,
#'                       na.action = na.pass)
#' merge(popTotal, kanton())
#' zh <- popKanton(year = 2021, id = "ZH")
#' pop <- popKanton(year = 2021, id = c("ZH", "BE", "AG"))
#' }
#' @export
popKanton <- function(year = NULL, id = NULL,
                      population = c("permanent", "non-permanent"),
                      cache = TRUE, refresh = FALSE) {
  population <- match.arg(population)
  .checkWhole(year, "year")
  if (!is.null(id) && (!is.character(id) || !length(id) || anyNA(id)))
    stop(paste("Argument 'id' must be a character vector of canton",
               "abbreviations without NA."), call. = FALSE)

  px  <- "px-x-0102010000_101"
  url <- .bfsUrl(px)
  # metadata are shared with popGemeinde(); the municipality stand stored
  # with them does not affect cantonal data
  meta <- .popMeta(px, url, cache, refresh)
  sel  <- .popSelection(meta, year, population, level = "canton")

  # matching is case-insensitive; returned values keep the BFS coding
  if (!is.null(id)) {
    id <- toupper(as.character(id))
    miss <- setdiff(id, sel$region)
    if (length(miss))
      stop(sprintf("Argument 'id': canton code(s) %s not in the cube.",
                   paste(head(miss, 10), collapse = ", ")), call. = FALSE)
  }

  parts <- lapply(sel$years, function(y) {
    .cached("pxweb", px,
            c(.popBlockFormat[["canton"]], "canton", population, y),
            cache = cache, refresh = refresh,
            validate = .validPopBlock(sel, y),
            fetch = function() .popFetch(url, px, meta, sel, y))
  })
  out <- do.call(rbind, parts)
  if (!is.null(id)) out <- out[out$kanton_c %in% id, , drop = FALSE]

  .popAssemble(out, parts, url, sel, "popKanton()",
               note = "spatial level: canton")
}
