#' Get a Standard Population for Age-Standardisation
#'
#' Returns the age weights of the common external standard populations:
#' the European Standard Population 2013 and 1976, the WHO World Standard
#' 2000--2025 and the Segi world standard 1960. Use them as weights for
#' direct age-standardisation of rates, e.g. of the deaths from
#' [popBalance()] divided by the population from [popKanton()].
#'
#' The tables are shipped with the package. The standards are not
#' sex-specific: the same weights are used for men, women and both sexes
#' combined.
#'
#' The standards (`standard`):
#' \describe{
#'   \item{`"esp-2013"`}{Revised European Standard Population (Eurostat 2013),
#'     based on the projected populations 2011--2030 of the EU-27 and EFTA
#'     countries, Switzerland included. 21 classes `0`, `1-4`, `5-9`, ...,
#'     `90-94`, `95+`, total 100 000. The standard of Eurostat since 2013.}
#'   \item{`"esp-1976"`}{The former European Standard Population
#'     (Waterhouse et al. 1976, derived from the Scandinavian population of
#'     1960). 19 classes `0`, `1-4`, `5-9`, ..., `80-84`, `85+`, total
#'     100 000. Only for comparisons with published rates that use it.}
#'   \item{`"who-2000"`}{WHO World Standard Population 2000--2025 (Ahmad et
#'     al. 2001). 21 classes `0-4`, ..., `95-99`, `100+`. The weights are
#'     the published percentages times 1000; they add up to 100 035, not
#'     100 000, because of the rounding in the source. `prop_n` is
#'     normalised.}
#'   \item{`"segi-1960"`}{World standard of Segi (1960) in the version of
#'     Doll et al. (1966). 18 classes `0-4`, ..., `80-84`, `85+`, total
#'     100 000. Still used in cancer registration.}
#' }
#'
#' **Age classes.** `breaks` collapses the classes of the standard to
#' coarser ones, e.g. to a lower top class that matches the own data. It
#' gives the lower bounds of the new classes, starting at 0; every bound
#' must be a lower bound of the standard, so classes are only merged, never
#' split. The last new class is open. A standard name as `breaks` uses the
#' classes of that standard, e.g. `breaks = "esp-1976"` turns the ESP 2013
#' into the classes `0`, `1-4`, ..., `85+`. To assign single ages of the
#' own data to the classes, use `findInterval(age, unique(x$age_from_n))`
#' or match on `age_from_n` after flooring.
#'
#' @param standard one or more standard populations, see Details; default
#'   `"esp-2013"`. The codes are kebab-case like all codes the package
#'   defines (`"esp-2013"`, `"esp-1976"`, `"who-2000"`, `"segi-1960"`).
#' @param breaks optional lower bounds of coarser age classes (whole
#'   numbers, starting at 0), or the name of a standard whose classes are to
#'   be used; `NULL` keeps the classes of the standard.
#'
#' @return A data.frame with the columns `standard_c`, `age_from_n`,
#'   `age_to_n` (upper bound, inclusive; `NA` for the open top class),
#'   `age_open_l`, `weight_n` (persons of the standard population) and
#'   `prop_n` (share of the class, summing to 1 per standard). The key is
#'   `standard_c` + `age_from_n`.
#'
#' @references
#' Eurostat (2013). *Revision of the European Standard Population. Report
#' of Eurostat's task force.* Methodologies and Working papers,
#' KS-RA-13-028. Luxembourg: Publications Office of the European Union.
#'
#' Waterhouse, J., Muir, C., Correa, P., Powell, J. (eds.) (1976). *Cancer
#' Incidence in Five Continents*, Vol. III. IARC Scientific Publications
#' No. 15. Lyon: IARC.
#'
#' Ahmad, O. B., Boschi-Pinto, C., Lopez, A. D., Murray, C. J. L., Lozano,
#' R., Inoue, M. (2001). *Age Standardization of Rates: A New WHO
#' Standard.* GPE Discussion Paper Series No. 31. Geneva: WHO.
#'
#' Segi, M. (1960). *Cancer Mortality for Selected Sites in 24 Countries
#' (1950--57).* Sendai: Tohoku University School of Public Health.
#'
#' Doll, R., Payne, P., Waterhouse, J. (eds.) (1966). *Cancer Incidence in
#' Five Continents*, Vol. I. Geneva: UICC.
#'
#' @family swiss.statistics
#' @concept population
#' @concept standardization
#' @seealso [stdPopCH()] for the Swiss population of a year as standard,
#'   [popKanton()], [popBalance()].
#' @examples
#' esp <- stdPop()
#' esp
#' sum(esp$weight_n)
#'
#' # top class 85+ as in many older tables
#' stdPop("esp-2013", breaks = "esp-1976")
#'
#' # all four standards, top class 85+
#' std <- stdPop(c("esp-2013", "esp-1976", "who-2000", "segi-1960"),
#'               breaks = c(0, seq(5, 85, 5)))
#' xtabs(prop_n ~ age_from_n + standard_c, std)
#' @examplesIf curl::has_internet()
#' \donttest{
#' # direct standardisation of the death rates 2024 with the ESP 2013;
#' # its top class 95+ takes the open class 99+ of popBalance()
#' b <- popBalance(2024, component = c("deaths", "stock-start", "stock-end"))
#' sum(b$ch_n[is.na(b$age_n) & b$component_c == "deaths"])  # without age
#' b <- b[!is.na(b$age_n), ]
#' b$age_from_n <- esp$age_from_n[findInterval(b$age_n, esp$age_from_n)]
#' # sum numerators and denominators per class first, then divide
#' a <- aggregate(ch_n ~ component_c + age_from_n, data = b, FUN = sum,
#'                na.action = na.pass)
#' w <- reshape(a, idvar = "age_from_n", timevar = "component_c",
#'              direction = "wide")
#' w$rate <- w$ch_n.deaths / ((w$`ch_n.stock-start` + w$`ch_n.stock-end`) / 2)
#' # left join from the standard: no class and no weight may get lost
#' w <- merge(esp, w, by = "age_from_n", all.x = TRUE)
#' stopifnot(!anyNA(w$rate), all(is.finite(w$rate)))
#' 1e5 * sum(w$rate * w$prop_n)      # deaths per 100 000, ESP 2013
#' }
#' @export
stdPop <- function(standard = "esp-2013", breaks = NULL) {
  standard <- .matchChoices(standard, names(.stdPopSources), "standard")
  tab <- .stdPopTable()

  out <- do.call(rbind, lapply(standard, function(s) {
    x <- tab[tab$standard_c == s, , drop = FALSE]
    if (!is.null(breaks))
      x <- .collapseAge(x, .resolveBreaks(breaks, tab), by = "standard_c",
                        what = sprintf("standard '%s'", s))
    x$prop_n <- x$weight_n / sum(x$weight_n)
    x
  }))
  .validateUniqueKey(out, c("standard_c", "age_from_n"), "stdPop()")

  f <- system.file("extdata", "stdpop.csv", package = "helvetia",
                   mustWork = TRUE)
  .attachSourceMetadata(.resetRownames(out), .sourceMeta(
    paste(vapply(.stdPopSources[standard], `[[`, "", "source"),
          collapse = "; "),
    c(f, unname(vapply(.stdPopSources[standard], `[[`, "", "url"))),
    retrievedAt = as.POSIXct("2026-12-09", tz = "UTC"),
    version = standard,
    notes = c("standard populations are not sex-specific",
              if ("who-2000" %in% standard)
                "who-2000: published weights add up to 100 035 (rounding)",
              if (!is.null(breaks))
                "age classes collapsed with 'breaks'")))
}


#' Get the Swiss Population of a Year as Standard Population
#'
#' Returns the permanent resident population of Switzerland on 31 December
#' of a year by age (and optionally sex) as a standard population. Use it to
#' standardise rates to the Swiss population, e.g. to project the rates of
#' a cohort or of an insured population to Switzerland, or to compare
#' cantons on a Swiss scale.
#'
#' The population is the sum over all cantons of [popKanton()]
#' (STATPOP); download and caching are those of [popKanton()]. The
#' single-year ages run up to the open class "100 years and older". The
#' weights are scaled to a total of 100 000 like those of [stdPop()]; with
#' `sex = TRUE` the scaling is over both sexes together, so that the weights
#' describe the joint distribution of sex and age.
#'
#' A missing cell in any canton makes the result unusable as a standard and
#' is an error.
#'
#' @param year a single statistical year (whole number). The default `NULL`
#'   uses the most recent year available.
#' @param sex logical; if `TRUE`, the population is returned by sex and
#'   age, otherwise by age only.
#' @param breaks optional lower bounds of age classes (whole numbers,
#'   starting at 0), or the name of a standard of [stdPop()] whose classes
#'   are to be used, e.g. `"esp-2013"`; `NULL` keeps the single years of
#'   age.
#' @inheritParams popKanton
#'
#' @return A data.frame with the columns `standard_c` (`"ch-"` followed by
#'   the year, e.g. `"ch-2024"`, and `"-non-permanent"` for the
#'   non-permanent population), `jahr_n`, `sex_c` (only with
#'   `sex = TRUE`), `age_from_n`,
#'   `age_to_n` (`NA` for the open top class), `age_open_l`, `ch_n`
#'   (persons), `weight_n` (scaled to 100 000) and `prop_n` (share, summing
#'   to 1). The key is `standard_c` + `sex_c` + `age_from_n`. The columns
#'   from `age_from_n` on match those of [stdPop()].
#'
#' @family swiss.statistics
#' @concept population
#' @concept standardization
#' @seealso [stdPop()] for the European and world standards,
#'   [popKanton()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' ch <- stdPopCH(2024)
#' ch5 <- stdPopCH(2024, breaks = "esp-2013")   # classes of the ESP 2013
#'
#' # Swiss population compared with the ESP 2013
#' cmp <- merge(ch5[, c("age_from_n", "prop_n")],
#'              stdPop()[, c("age_from_n", "prop_n")],
#'              by = "age_from_n", suffixes = c(".ch", ".esp"))
#' cmp
#'
#' stdPopCH(2024, sex = TRUE, breaks = c(0, seq(5, 90, 5)))
#' }
#' @export
stdPopCH <- function(year = NULL, sex = FALSE, breaks = NULL,
                     population = c("permanent", "non-permanent"),
                     cache = TRUE, refresh = FALSE) {
  year <- .asYear(year)
  .checkFlag(sex)
  population <- match.arg(population)

  pop <- popKanton(year = year, population = population, cache = cache,
                   refresh = refresh)
  if (anyNA(pop$ch_n))
    stop(sprintf(paste("The population of %s contains %d missing cell(s);",
                       "it cannot be used as standard."),
                 pop$jahr_n[1L], sum(is.na(pop$ch_n))), call. = FALSE)

  by <- c("jahr_n", if (sex) "sex_c", "age_n", "age_open_l")
  ch <- aggregate(pop["ch_n"], by = pop[by], FUN = sum)
  names(ch)[names(ch) == "age_n"] <- "age_from_n"
  ch$age_to_n <- ifelse(ch$age_open_l, NA_integer_, ch$age_from_n)
  ch$age_open_l <- NULL
  # the population type is part of the code: both types of a year must stay
  # distinguishable after a merge
  ch$standard_c <- paste0("ch-", ch$jahr_n,
                          if (population == "non-permanent") "-non-permanent")

  grp <- c("standard_c", if (sex) "sex_c")
  if (!is.null(breaks)) {
    ch <- .collapseAge(ch, .resolveBreaks(breaks, .stdPopTable()), by = grp,
                       what = sprintf("the population of %s", ch$jahr_n[1L]),
                       sum = "ch_n")
  } else {
    ch$age_open_l <- is.na(ch$age_to_n)
  }
  ch$weight_n <- 1e5 * ch$ch_n / sum(ch$ch_n)
  ch$prop_n <- ch$ch_n / sum(ch$ch_n)

  ch <- ch[do.call(order, unname(as.list(ch[c(grp, "age_from_n")]))),
           c("standard_c", "jahr_n", if (sex) "sex_c", "age_from_n",
             "age_to_n", "age_open_l", "ch_n", "weight_n", "prop_n")]
  .validateUniqueKey(ch, c(grp, "age_from_n"), "stdPopCH()")

  src <- sourceInfo(pop)
  .attachSourceMetadata(.resetRownames(ch), .sourceMeta(
    src$source, src$url, retrievedAt = src$retrievedAt,
    version = src$version, query = src$query,
    notes = c(src$notes,
              "sum over all cantons; weights scaled to 100 000",
              if (sex) "weights describe the joint distribution of sex and age",
              if (!is.null(breaks)) "age classes collapsed with 'breaks'")))
}


# Internal helpers ------------------------------------------------------------

# Sources of the shipped standard populations.
.stdPopSources <- list(
  "esp-2013" = list(
    source = "European Standard Population 2013 (Eurostat, KS-RA-13-028)",
    url = "https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/KS-RA-13-028"),
  "esp-1976" = list(
    source = "European Standard Population 1976 (Waterhouse et al. 1976)",
    url = "https://seer.cancer.gov/stdpopulations/stdpop.19ages.html"),
  "who-2000" = list(
    source = "WHO World Standard Population 2000-2025 (Ahmad et al. 2001)",
    url = "https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/gpe_discussion_paper_series_paper31_2001_age_standardization_rates.pdf"),
  "segi-1960" = list(
    source = "World Standard Population (Segi 1960, Doll et al. 1966)",
    url = "https://seer.cancer.gov/stdpopulations/stdpop.19ages.html")
)


# The shipped table, with the open top class flagged.
.stdPopTable <- function() {
  f <- system.file("extdata", "stdpop.csv", package = "helvetia",
                   mustWork = TRUE)
  x <- read.csv2(f, colClasses = c("character", "integer", "integer",
                                   "numeric"),
                 encoding = "UTF-8")
  x$age_open_l <- is.na(x$age_to_n)
  x[, c("standard_c", "age_from_n", "age_to_n", "age_open_l", "weight_n")]
}


# 'breaks' as numeric lower bounds; a standard name gives its classes.
.resolveBreaks <- function(breaks, tab) {
  if (is.character(breaks)) {
    if (length(breaks) != 1L || !breaks %in% names(.stdPopSources))
      stop(sprintf("Argument 'breaks' must be numeric or one of %s.",
                   paste(dQuote(names(.stdPopSources), FALSE),
                         collapse = ", ")), call. = FALSE)
    return(tab$age_from_n[tab$standard_c == breaks])
  }
  if (!length(breaks) || !.isWhole(breaks))
    stop("Argument 'breaks' must be a vector of whole numbers without NA.",
         call. = FALSE)
  breaks <- as.integer(breaks)
  if (breaks[1L] != 0L || is.unsorted(breaks, strictly = TRUE))
    stop("Argument 'breaks' must start at 0 and increase strictly.",
         call. = FALSE)
  breaks
}


# Merge consecutive age classes of x (age_from_n, age_to_n) into the classes
# starting at 'breaks', within the groups 'by'; the last new class is open.
# Only merging is allowed: every break must be a lower bound of x.
.collapseAge <- function(x, breaks, by, what, sum = "weight_n") {
  grp <- interaction(x[by], drop = TRUE, lex.order = TRUE)
  out <- lapply(split(x, grp), function(g) {
    g <- g[order(g$age_from_n), , drop = FALSE]
    bad <- setdiff(breaks, g$age_from_n)
    if (length(bad))
      stop(sprintf(paste("Argument 'breaks': %s %s of %s; classes can be",
                         "merged but not split."),
                   paste(bad, collapse = ", "),
                   if (length(bad) == 1L) "is not a lower class bound"
                   else "are not lower class bounds", what),
           call. = FALSE)
    cls <- findInterval(g$age_from_n, breaks)
    first <- !duplicated(cls)
    last  <- !duplicated(cls, fromLast = TRUE)
    r <- g[first, , drop = FALSE]
    r$age_to_n <- g$age_to_n[last]
    r$age_to_n[nrow(r)] <- NA_integer_
    for (s in sum) r[[s]] <- as.vector(tapply(g[[s]], cls, base::sum))
    r$age_open_l <- is.na(r$age_to_n)
    r
  })
  do.call(rbind, out)
}
