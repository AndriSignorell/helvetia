#' Get the Population by Municipality, Sex and Age
#'
#' Returns the permanent (or non-permanent) resident population on 31
#' December by municipality, sex and single year of age, from the BFS
#' population statistics STATPOP. It is the standard denominator for rates
#' per municipality and the basis for age-standardisation.
#'
#' The data come from the BFS PXWeb cube `px-x-0102010000_101`. All
#' selections are made through the cube metadata: variables are found by
#' name, municipalities by their level marker in the value labels (not by
#' position), the requested years are validated against the available ones
#' and sex is mapped explicitly (`1 = "m"`, `2 = "w"`). The open top age
#' class ("100 Jahre und mehr") is kept as `age_n = 100` and flagged with
#' `age_open_l = TRUE`; it must not be read as the exact age 100.
#'
#' **Spatial reference.** The reference date of the counts (31 December,
#' `jahr_n`) and the municipality stand of the cube are two different
#' things. The BFS publishes the whole time series on *one* municipality
#' stand (e.g. "Raumbezug: Gemeinden / 06.04.2025"), not on the stand of the
#' respective year. That stand is read from the table page and returned in
#' `gem_stand_d`; join geometries and registers of that stand, e.g.
#' `geoGemeinde(unique(pop$gem_stand_d))`. An unchanged BFS number does not
#' guarantee unchanged boundaries, so always join on the stand, not on the
#' year.
#'
#' The stand is never guessed. If the table page cannot be read, the data
#' are still returned, with `gem_stand_d = NA` and a warning; neither they
#' nor the metadata are cached, so a cached consistent stand is kept. If the
#' cube metadata cannot be refreshed and the cached copy is used instead,
#' only year blocks cached together with that stand are returned; new data
#' are not downloaded under an unverified stand.
#'
#' Large requests are split automatically to respect the cell limit of the
#' API. Each year is cached for the whole of Switzerland and per spatial
#' reference; `id` only filters the result. Cells the source marks as
#' unavailable are `NA`. Every year block is checked for completeness
#' (one row per municipality, sex and age) before it is cached and when it
#' is read from the cache. [sourceInfo()] keeps the POST selections and the
#' time of the original download of each year.
#'
#' @param year vector of statistical years (whole numbers). The default
#'   `NULL` uses the most recent year available.
#' @param id optional vector of BFS municipality numbers (whole numbers) to
#'   keep; `NULL` returns all municipalities.
#' @param population population type, `"permanent"` (ständige
#'   Wohnbevölkerung) or `"non-permanent"` (nichtständige
#'   Wohnbevölkerung).
#' @inheritParams gemeinde
#'
#' @return A data.frame with the columns `jahr_n`, `gem_stand_d`, `gem_id`,
#'   `sex_c` (`"m"`, `"w"`), `age_n`, `age_open_l` and `ch_n` (number of
#'   persons). The key is `jahr_n` + `gem_stand_d` + `gem_id` + `sex_c` +
#'   `age_n`.
#'
#' @family swiss.statistics
#' @concept population
#' @concept demographics
#' @concept municipality
#' @seealso [gemeinde()], [geoGemeinde()], [popKanton()].
#' @examplesIf curl::has_internet()
#' \donttest{
#' pop <- popGemeinde(year = 2021)
#' unique(pop$gem_stand_d)               # spatial reference of the cube
#' # na.pass: a missing cell gives an unknown total, not a smaller one
#' popTotal <- aggregate(ch_n ~ gem_id, data = pop, FUN = sum,
#'                       na.action = na.pass)
#' geo <- geoGemeinde(unique(pop$gem_stand_d))
#' }
#' @export
popGemeinde <- function(year = NULL, id = NULL,
                        population = c("permanent", "non-permanent"),
                        cache = TRUE, refresh = FALSE) {
  population <- match.arg(population)
  .checkWhole(year, "year")
  .checkWhole(id, "id")

  px  <- "px-x-0102010000_101"
  url <- .bfsUrl(px)
  # metadata and spatial reference are fetched and cached as one unit;
  # an unreadable table page gives an unknown stand, never an older one
  meta  <- .popMeta(px, url, cache, refresh)
  stale <- isTRUE(attr(meta, "cacheFallback", exact = TRUE))
  sel   <- .popSelection(meta, year, population, level = "municipality")
  stand <- meta$spatial$date
  known <- !is.na(stand)
  if (!known)
    warning(paste("The spatial reference (municipality stand) of the cube",
                  "could not be read from the table page; gem_stand_d is NA",
                  "and the result is not cached."), call. = FALSE)

  if (!is.null(id)) {
    id <- as.integer(id)
    miss <- setdiff(id, as.integer(sel$region))
    if (length(miss))
      stop(sprintf("Argument 'id': municipality number(s) %s not in the cube.",
                   paste(head(miss, 10), collapse = ", ")), call. = FALSE)
  }

  parts <- lapply(sel$years, function(y) {
    .cached("pxweb", px, c(.popBlockFormat[["municipality"]], population, y,
                           format(stand)),
            cache = cache && known, refresh = refresh,
            validate = .validPopBlock(sel, y, stand), fetch = function() {
      if (stale)
        stop(sprintf(paste("the cube metadata could not be refreshed, so the",
                           "spatial reference of new data for %s cannot be",
                           "verified"), y), call. = FALSE)
      .popFetch(url, px, meta, sel, y, stand)
    })
  })
  out <- do.call(rbind, parts)
  if (!is.null(id)) out <- out[out$gem_id %in% id, , drop = FALSE]

  .popAssemble(out, parts, url, sel, "popGemeinde()",
               note = meta$spatial$text %||% NA_character_,
               allowNA = "gem_stand_d")
}


# Shared helpers of popGemeinde() and popKanton() --------------------------

# Format versions of the cached cube metadata and of the year blocks per
# spatial level; increase one whenever its structure changes, so entries of
# older package versions are not read and the other level keeps its cache.
.popMetaFormat  <- "v2"
.popBlockFormat <- c(municipality = "v1", canton = "v1")

# Key columns per spatial level; the blocks also carry kanton_c (cantons),
# age_open_l and ch_n.
.popKey <- list(
  municipality = c("jahr_n", "gem_stand_d", "gem_id", "sex_c", "age_n"),
  canton       = c("jahr_n", "kanton_id", "sex_c", "age_n"))

# Cube metadata together with the spatial reference of the table page.
.popMeta <- function(px, url, cache, refresh) {
  .cached("pxweb", px, c("metadata", .popMetaFormat), cache = cache,
          refresh = refresh, mode = "remote-first", validate = .validPopMeta,
          store = function(m) !is.na(m$spatial$date),
          fetch = function() {
            m <- .bfsMetadata(url)
            m$spatial <- .bfsSpatialRef(px)
            m
          })
}

.validPopMeta <- function(m) {
  is.list(m) && is.list(m$variables) && is.list(m$spatial) &&
    inherits(m$spatial$date, "Date") && length(m$spatial$date) == 1L
}

# Reason why a year block is incomplete or inconsistent, NULL if it is
# complete: exactly one row per region, sex and age of the selection, and
# consistent region columns (canton number and abbreviation, municipality
# stand of the block). A present cell with ch_n = NA is valid.
.popBlockProblem <- function(x, sel, y, stand = as.Date(NA)) {
  key  <- .popKey[[sel$level]]
  cols <- c(key, if (sel$level == "canton") "kanton_c", "age_open_l", "ch_n")
  if (!is.data.frame(x) || !all(cols %in% names(x)))
    return("columns missing")
  okReg <- switch(sel$level,
                  municipality = x$gem_id %in% .asInt(sel$region),
                  canton = x$kanton_c %in% sel$region)
  okLink <- switch(sel$level,
    municipality = x$gem_stand_d %in% as.Date(stand),
    canton = x$kanton_id == match(x$kanton_c, .kantonAbbrev))
  n <- length(sel$region) * length(sel$sex) * length(sel$age)
  if (!all(x$jahr_n %in% .asInt(y))) return("rows of other years")
  if (!all(okReg)) return("unknown region codes")
  if (!isTRUE(all(okLink)))
    return(switch(sel$level, municipality = "other municipality stand",
                  canton = "canton number and abbreviation differ"))
  if (!all(x$sex_c %in% sel$sexMap)) return("unknown sex codes")
  if (!all(x$age_n %in% .asInt(sel$age))) return("unknown age codes")
  if (anyDuplicated(x[key])) return("duplicated keys")
  if (nrow(x) != n) return(sprintf("%d of %d cells", nrow(x), n))
  NULL
}

# Cache validator: only complete blocks with source metadata are read.
.validPopBlock <- function(sel, y, stand = as.Date(NA)) function(x)
  is.null(.popBlockProblem(x, sel, y, stand)) &&
    inherits(sourceInfo(x), "SourceInfo")

# Download and parse one year for the whole of Switzerland.
.popFetch <- function(url, px, meta, sel, y, stand = as.Date(NA)) {
  v <- sel$var
  query <- setNames(
    list(y, sel$region, sel$popType, sel$nat, sel$sex, sel$age),
    c(v$year, v$region, v$popType, v$nat, v$sex, v$age))
  raw <- .bfsQuery(url, query)
  out <- .parsePop(raw, sel, stand)
  prob <- .popBlockProblem(out, sel, y, stand)
  if (!is.null(prob))
    stop(sprintf("Incomplete PXWeb response for %s (%s); it is not cached.",
                 y, prob), call. = FALSE)
  .attachSourceMetadata(out, .sourceMeta(
    sprintf("BFS PXWeb %s: %s", px, meta$title), url, version = y,
    query = attr(raw, "queries", exact = TRUE)))
}

# Check the key and attach the combined source metadata of all year blocks.
.popAssemble <- function(out, parts, url, sel, caller, note, allowNA = NULL) {
  metas <- lapply(parts, sourceInfo)
  .validateUniqueKey(out, .popKey[[sel$level]], caller, allowNA = allowNA)
  .attachSourceMetadata(.resetRownames(out), .sourceMeta(
    metas[[1L]]$source, url,
    retrievedAt = do.call(c, lapply(metas, `[[`, "retrievedAt")),
    version = vapply(metas, `[[`, "", "version"),
    # one JSON string per POST request, years in the order of sel$years
    query = unlist(lapply(metas, `[[`, "query"), use.names = FALSE),
    notes = c(sprintf("population type: %s", sel$popTypeText),
              "reference date of the counts: 31 December", note)))
}

# Resolve all selections against the cube metadata.
.popSelection <- function(meta, year, population,
                          level = c("municipality", "canton")) {
  level <- match.arg(level)

  vYear <- .bfsVariable(meta, "^Jahr$")
  vReg  <- .bfsVariable(meta, "Gemeinde")
  vPop  <- .bfsVariable(meta, "lkerungstyp")
  vNat  <- .bfsVariable(meta, "Staatsangeh")
  vSex  <- .bfsVariable(meta, "^Geschlecht$")
  vAge  <- .bfsVariable(meta, "^Alter$")

  avail <- as.integer(vYear$values)
  years <- if (is.null(year)) max(avail) else sort(unique(as.integer(year)))
  bad <- setdiff(years, avail)
  if (length(bad))
    stop(sprintf("Argument 'year': %s not available; available are %s.",
                 paste(bad, collapse = ", "),
                 paste(range(avail), collapse = "-")), call. = FALSE)

  # The levels are marked in the value labels of the region variable
  # "Kanton (-) / Bezirk (>>) / Gemeinde (......)"; the codes are checked
  # in addition (cantons: ZH, BE, ...; municipalities: BFS numbers).
  isRegion <- switch(level,
    canton       = startsWith(vReg$valueTexts, "- ") &
                   grepl("^[A-Z]{2}$", vReg$values),
    municipality = startsWith(vReg$valueTexts, "......") &
                   grepl("^[0-9]+$", vReg$values))
  if (!any(isRegion))
    stop(sprintf("No %s level found in the PXWeb region variable.", level),
         call. = FALSE)
  # guards against a change in the coding of the region variable
  if (level == "canton" && !setequal(vReg$values[isRegion], .kantonAbbrev))
    stop(sprintf(paste("The cantons of the PXWeb region variable (%d found)",
                       "do not match the 26 BFS cantons."), sum(isRegion)),
         call. = FALSE)

  # ASCII-only patterns: "Staendige" versus "Nichtstaendige Wohnbevoelkerung"
  popType <- .bfsValue(vPop, if (population == "permanent") "^St" else "^Nicht")
  sex <- c(.bfsValue(vSex, "^Mann$"), .bfsValue(vSex, "^Frau$"))

  ageTot  <- vAge$values == .bfsTotal(vAge)
  age     <- vAge$values[!ageTot]
  ageText <- vAge$valueTexts[!ageTot]
  ageNum  <- .asInt(age)
  if (anyNA(ageNum))
    stop("Unexpected non-numeric age codes in the PXWeb metadata.",
         call. = FALSE)
  open <- grepl("und mehr|oder mehr|\\+|plus", ageText, ignore.case = TRUE)
  if (!open[which.max(ageNum)])
    warning("The top age class is not labelled as open-ended; check the cube.",
            call. = FALSE)

  list(
    level = level,
    var = list(year = vYear$code, region = vReg$code, popType = vPop$code,
               nat = vNat$code, sex = vSex$code, age = vAge$code),
    years = as.character(years),
    region = vReg$values[isRegion],
    popType = popType,
    popTypeText = vPop$valueTexts[vPop$values == popType],
    nat = .bfsTotal(vNat),
    sex = sex,
    sexMap = setNames(c("m", "w"), sex),
    age = age,
    ageOpen = setNames(open, age))
}

# Parse a PXWeb response into the long format of the given level; only the
# region columns differ between the levels.
.parsePop <- function(df, sel, stand = as.Date(NA)) {
  v <- sel$var
  .requireCols(df, c(v$year, v$region, v$sex, v$age, "value"),
               "PXWeb population response")
  # codes as character: integer codes would index by position (age 0 selects
  # nothing), factors by their internal codes
  sexCode <- as.character(df[[v$sex]])
  ageCode <- as.character(df[[v$age]])

  reg <- switch(sel$level,
    municipality = data.frame(gem_stand_d = rep(as.Date(stand), nrow(df)),
                              gem_id = .asInt(df[[v$region]])),
    canton = {
      kc <- as.character(df[[v$region]])
      data.frame(kanton_id = match(kc, .kantonAbbrev), kanton_c = kc,
                 stringsAsFactors = FALSE)
    })
  out <- data.frame(jahr_n = .asInt(df[[v$year]]), reg,
                    sex_c = unname(sel$sexMap[sexCode]),
                    age_n = .asInt(ageCode),
                    age_open_l = unname(sel$ageOpen[ageCode]),
                    ch_n = as.integer(round(df$value)),
                    stringsAsFactors = FALSE)
  if (anyNA(out$sex_c))
    stop("Unmapped sex code in the PXWeb response.", call. = FALSE)
  if (anyNA(out$age_open_l))
    stop("Unmapped age code in the PXWeb response.", call. = FALSE)

  # municipalities and cantons by their BFS number
  regOrd <- switch(sel$level, municipality = out$gem_id,
                   canton = out$kanton_id)
  out[order(out$jahr_n, regOrd, out$sex_c, out$age_n), , drop = FALSE]
}
