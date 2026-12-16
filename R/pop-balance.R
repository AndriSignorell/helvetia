#' Get the Demographic Balance of Switzerland by Age (Deaths, Births, Migration)
#'
#' Returns the components of the demographic balance of the permanent
#' resident population of Switzerland by year, nationality, sex and single
#' year of age: deaths, live births, migration, naturalisations, and the
#' population on 1 January and 31 December. The default returns the deaths.
#'
#' The data come from the BFS PXWeb cube `px-x-0102020000_103`
#' ("Demografische Bilanz nach Alter"), 1971 to the most recent year. All
#' selections are made through the cube metadata: variables are found by
#' name, the components by their value labels (not by position or code),
#' and sex is mapped explicitly (`"Mann" = "m"`, `"Frau" = "w"`). The age is
#' read from the value labels, as the codes of this cube are not the ages
#' (code `"1"` is "0 Jahre"). The open top age class ("99 Jahre und mehr")
#' is kept as `age_n = 99` and flagged with `age_open_l = TRUE`; it must not
#' be read as the exact age 99. Events without age ("Ohne Angabe") are kept
#' with `age_n = NA`, so that the sum over all ages equals the total.
#'
#' **Spatial reference.** The cube covers Switzerland as a whole only; there
#' is no breakdown by canton or municipality. For age-specific mortality
#' rates, divide the deaths by the population of the same cube
#' (`"stock-start"` or the mean of `"stock-start"` and `"stock-end"`), so
#' that numerator and denominator follow the same age definition.
#'
#' **Sources and breaks.** 1971--2010 come from ESPOP, from 2011 from
#' STATPOP. Owing to this change the deaths of 2010 do not match the
#' official number of the vital statistics (BEVNAT).
#'
#' Each year is downloaded once with all components, nationalities, sexes
#' and ages and cached; `component` and `nationality` only filter the
#' result. Components that are balances (`"natural-increase"`,
#' `"net-migration"`, `"adjustment"`, `"change"`) can be negative. Cells the
#' source marks as unavailable are `NA`. [sourceInfo()] keeps the POST
#' selections and the time of the original download of each year.
#'
#' The components (`component`), with the BFS label:
#' \describe{
#'   \item{`"stock-start"`}{Bestand am 1. Januar}
#'   \item{`"births"`}{Lebendgeburt}
#'   \item{`"deaths"`}{Todesfall}
#'   \item{`"natural-increase"`}{Geburtenüberschuss}
#'   \item{`"immigration"`}{Einwanderung inkl. Änderung des
#'     Bevölkerungstyps}
#'   \item{`"emigration"`}{Auswanderung}
#'   \item{`"net-migration"`}{Wanderungssaldo inkl. Änderung des
#'     Bevölkerungstyps}
#'   \item{`"type-change"`}{Änderung des Bevölkerungstyps (foreign nationals
#'     moving from the non-permanent to the permanent resident population)}
#'   \item{`"naturalisation"`}{Erwerb des Schweizer Bürgerrechts}
#'   \item{`"sex-change-in"`, `"sex-change-out"`}{Geschlechtsänderung beim
#'     Zivilstandsamt (Zugang, Abgang)}
#'   \item{`"adjustment"`}{Bestandesbereinigung}
#'   \item{`"stock-end"`}{Bestand am 31. Dezember}
#'   \item{`"change"`}{Veränderung}
#' }
#'
#' @param year vector of statistical years (whole numbers). The default
#'   `NULL` uses the most recent year available.
#' @param component one or more components of the balance, see Details;
#'   default `"deaths"`.
#' @param nationality one or more of `"total"`, `"swiss"` and `"foreign"`.
#' @inheritParams gemeinde
#'
#' @return A data.frame with the columns `jahr_n`, `component_c`, `nat_c`
#'   (`"total"`, `"swiss"`, `"foreign"`), `sex_c` (`"m"`, `"w"`), `age_n`,
#'   `age_open_l` and `ch_n` (number of persons or events). The key is
#'   `jahr_n` + `component_c` + `nat_c` + `sex_c` + `age_n`, where `age_n`
#'   is `NA` for events without age.
#'
#' @family swiss.statistics
#' @concept population
#' @concept demographics
#' @seealso [popGemeinde()] for the population by municipality.
#' @examplesIf curl::has_internet()
#' \donttest{
#' d <- popBalance(2024)                              # deaths
#' # na.pass: a missing cell gives an unknown total, not a smaller one
#' aggregate(ch_n ~ sex_c, data = d, FUN = sum, na.action = na.pass)
#'
#' # age-specific death rates per 1000; events without age reported apart
#' b <- popBalance(2024, component = c("deaths", "stock-start", "stock-end"))
#' sum(b$ch_n[is.na(b$age_n) & b$component_c == "deaths"])
#' b <- b[!is.na(b$age_n), ]
#' w <- reshape(b[, c("sex_c", "age_n", "component_c", "ch_n")],
#'              idvar = c("sex_c", "age_n"), timevar = "component_c",
#'              direction = "wide")
#' w$rate <- 1000 * w$ch_n.deaths /
#'   ((w$`ch_n.stock-start` + w$`ch_n.stock-end`) / 2)
#' }
#' @export
popBalance <- function(year = NULL,
                       component = "deaths",
                       nationality = "total",
                       cache = TRUE, refresh = FALSE) {
  component <- .matchChoices(component, names(.balanceComponents),
                             "component")
  nationality <- .matchChoices(nationality, names(.balanceNationality),
                               "nationality")
  .checkWhole(year, "year")

  px  <- "px-x-0102020000_103"
  url <- .bfsUrl(px)
  meta <- .cached("pxweb", px, c("metadata", .balanceMetaFormat),
                  cache = cache, refresh = refresh, mode = "remote-first",
                  fetch = function() .bfsMetadata(url))
  sel <- .balanceSelection(meta, year)

  parts <- lapply(sel$years, function(y) {
    .cached("pxweb", px, y, cache = cache, refresh = refresh,
            validate = .validBalanceBlock(sel, y), fetch = function() {
      query <- setNames(
        list(y, sel$nat, sel$sex, sel$age, sel$component),
        c(sel$var$year, sel$var$nat, sel$var$sex, sel$var$age,
          sel$var$component))
      raw <- .bfsQuery(url, query)
      out <- .parseBalance(raw, sel)
      # checked inside fetch(): an incomplete block is neither cached nor
      # does it replace a valid cached block on a failed refresh
      prob <- .balanceBlockProblem(out, sel, y)
      if (!is.null(prob))
        stop(sprintf("Incomplete PXWeb response for %s (%s); it is not cached.",
                     y, prob), call. = FALSE)
      .attachSourceMetadata(out, .sourceMeta(
        sprintf("BFS PXWeb %s: %s", px, meta$title), url, version = y,
        query = attr(raw, "queries", exact = TRUE)))
    })
  })
  metas <- lapply(parts, sourceInfo)
  out <- do.call(rbind, parts)
  out <- out[out$component_c %in% component & out$nat_c %in% nationality, ,
             drop = FALSE]
  .validateUniqueKey(out, c("jahr_n", "component_c", "nat_c", "sex_c",
                            "age_n"), "popBalance()", allowNA = "age_n")

  .attachSourceMetadata(.resetRownames(out), .sourceMeta(
    metas[[1L]]$source, url,
    retrievedAt = do.call(c, lapply(metas, `[[`, "retrievedAt")),
    version = vapply(metas, `[[`, "", "version"),
    query = unlist(lapply(metas, `[[`, "query")),
    notes = c("population: permanent resident population, Switzerland",
              "1971-2010 ESPOP, from 2011 STATPOP",
              if (any(sel$years == "2010") && "deaths" %in% component)
                "deaths 2010 differ from the official BEVNAT number")))
}


# Format version of the cached cube metadata and of the year blocks.
.balanceMetaFormat <- "v1"

# Reason why a year block is incomplete or inconsistent, NULL if it is
# complete: exactly one row per component, nationality, sex and age of the
# selection (age_n = NA is the own key "Ohne Angabe"), all of the requested
# year. A present cell with ch_n = NA is valid.
.balanceBlockProblem <- function(x, sel, y) {
  key  <- c("jahr_n", "component_c", "nat_c", "sex_c", "age_n")
  cols <- c(key, "age_open_l", "ch_n")
  if (!is.data.frame(x) || !all(cols %in% names(x)))
    return("columns missing")
  n <- length(sel$component) * length(sel$nat) * length(sel$sex) *
    length(sel$age)
  if (!all(x$jahr_n %in% .asInt(y))) return("rows of other years")
  if (!all(x$component_c %in% sel$componentMap)) return("unknown components")
  if (!all(x$nat_c %in% sel$natMap)) return("unknown nationalities")
  if (!all(x$sex_c %in% sel$sexMap)) return("unknown sex codes")
  ageKnown <- x$age_n %in% sel$ageMap
  if (!all(ageKnown)) return("unknown age codes")
  open <- unname(sel$ageOpen[match(x$age_n, sel$ageMap)])
  if (!identical(as.logical(x$age_open_l), open))
    return("open age class inconsistent")
  if (anyDuplicated(x[key])) return("duplicated keys")
  if (nrow(x) != n) return(sprintf("%d of %d cells", nrow(x), n))
  NULL
}

# Cache validator: only complete blocks with source metadata are read.
.validBalanceBlock <- function(sel, y) function(x)
  is.null(.balanceBlockProblem(x, sel, y)) &&
    inherits(sourceInfo(x), "SourceInfo")


# Component code -> pattern on the BFS value text. ASCII-only patterns; an
# umlaut is matched by [^ ]{1,2} (one character or two bytes).
.balanceComponents <- c(
  "stock-start"      = "^Bestand am 1\\. Jan",
  "births"           = "^Lebendgeburt",
  "deaths"           = "^Todesf",
  "natural-increase" = "^Geburten",
  "immigration"      = "^Einwanderung",
  "emigration"       = "^Auswanderung",
  "net-migration"    = "^Wanderungssaldo",
  "type-change"      = "^[^ ]{1,2}nderung des Bev",
  "naturalisation"   = "^Erwerb",
  "sex-change-in"    = "^Geschlechts.*Zugang",
  "sex-change-out"   = "^Geschlechts.*Abgang",
  "adjustment"       = "^Bestandesbereinigung",
  "stock-end"        = "^Bestand am 31",
  "change"           = "^Ver[^ ]{1,2}nderung$")

.balanceNationality <- c(total = "Total", swiss = "^Schweiz$",
                         foreign = "^Ausland$")


# Resolve all selections against the cube metadata.
.balanceSelection <- function(meta, year) {
  vYear <- .bfsVariable(meta, "^Jahr$")
  vNat  <- .bfsVariable(meta, "Staatsangeh")
  vSex  <- .bfsVariable(meta, "^Geschlecht$")
  vAge  <- .bfsVariable(meta, "^Alter$")
  vComp <- .bfsVariable(meta, "Komponente")

  avail <- as.integer(vYear$values)
  years <- if (is.null(year)) max(avail) else sort(unique(as.integer(year)))
  bad <- setdiff(years, avail)
  if (length(bad))
    stop(sprintf("Argument 'year': %s not available; available are %s.",
                 paste(bad, collapse = ", "),
                 paste(range(avail), collapse = "-")), call. = FALSE)

  comp <- vapply(.balanceComponents, function(p) .bfsValue(vComp, p), "")
  extra <- setdiff(vComp$values, comp)
  if (length(extra))
    stop(sprintf("Unknown component(s) in the PXWeb metadata: %s.",
                 paste(vComp$valueTexts[vComp$values %in% extra],
                       collapse = ", ")), call. = FALSE)
  nat <- vapply(.balanceNationality, function(p) .bfsValue(vNat, p), "")
  sex <- c(.bfsValue(vSex, "^Mann$"), .bfsValue(vSex, "^Frau$"))

  # the age is read from the labels ("0 Jahre", "1 Jahr", "99 Jahre und
  # mehr", "Ohne Angabe"); the codes are not the ages
  ageTot <- vAge$values == .bfsTotal(vAge)
  age <- vAge$values[!ageTot]
  ageText <- vAge$valueTexts[!ageTot]
  ageNum <- .asInt(sub("^([0-9]+) Jahr.*$", "\\1", ageText))
  unknown <- grepl("Ohne Angabe", ageText, ignore.case = TRUE)
  if (anyNA(ageNum[!unknown]) || any(!is.na(ageNum[unknown])))
    stop("Unexpected age labels in the PXWeb metadata.", call. = FALSE)
  open <- grepl("und mehr|oder mehr|\\+|plus", ageText, ignore.case = TRUE)
  if (!open[which.max(ageNum)])
    warning("The top age class is not labelled as open-ended; check the cube.",
            call. = FALSE)

  list(var = list(year = vYear$code, nat = vNat$code, sex = vSex$code,
                  age = vAge$code, component = vComp$code),
       years = as.character(years),
       component = unname(comp), componentMap = setNames(names(comp), comp),
       nat = unname(nat), natMap = setNames(names(nat), nat),
       sex = sex, sexMap = setNames(c("m", "w"), sex),
       age = age, ageMap = setNames(ageNum, age),
       ageOpen = setNames(open, age))
}


.parseBalance <- function(df, sel) {
  v <- sel$var
  .requireCols(df, c(v$year, v$component, v$nat, v$sex, v$age, "value"),
               "PXWeb demographic balance response")
  out <- data.frame(
    jahr_n      = .asInt(df[[v$year]]),
    component_c = unname(sel$componentMap[df[[v$component]]]),
    nat_c       = unname(sel$natMap[df[[v$nat]]]),
    sex_c       = unname(sel$sexMap[df[[v$sex]]]),
    age_n       = unname(sel$ageMap[df[[v$age]]]),
    age_open_l  = unname(sel$ageOpen[df[[v$age]]]),
    ch_n        = as.integer(round(df$value)),
    stringsAsFactors = FALSE)
  if (anyNA(out$component_c) || anyNA(out$nat_c) || anyNA(out$sex_c) ||
      anyNA(out$age_open_l))
    stop("Unmapped code in the PXWeb demographic balance response.",
         call. = FALSE)
  ord <- order(out$jahr_n, match(out$component_c, names(.balanceComponents)),
               match(out$nat_c, names(.balanceNationality)), out$sex_c,
               out$age_n, na.last = TRUE)
  out[ord, , drop = FALSE]
}
