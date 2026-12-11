# Internal utilities shared by all source modules ---------------------------

`%||%` <- function(x, y) if (is.null(x)) y else x


# "Nothing" in the flexible argument pattern (design rules 6.3): FALSE or a
# single NA. NULL is not nothing. Mirrors bedrock::isNone(); helvetia does
# not depend on bedrock.
.isNone <- function(x) {
  isFALSE(x) || (length(x) == 1L && is.atomic(x) && is.na(x))
}


.checkFlag <- function(x, name = deparse(substitute(x))) {
  if (!is.logical(x) || length(x) != 1L || is.na(x))
    stop(sprintf("Argument '%s' must be TRUE or FALSE.", name), call. = FALSE)
  invisible(x)
}


# Coerce a reference date argument (Date or "YYYY-MM-DD") to a single Date.
# Strings must be exactly YYYY-MM-DD and a valid calendar date: as.Date()
# alone reads "01-02-2024" as the year 1 and ignores trailing text.
.asDate <- function(x, name = "date", default = Sys.Date()) {
  if (is.null(x)) return(as.Date(default))
  if (inherits(x, "POSIXt")) x <- as.Date(x)
  if (is.character(x) && length(x) == 1L && !is.na(x) &&
      grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)) {
    d <- as.Date(x, format = "%Y-%m-%d", optional = TRUE)
    x <- if (!is.na(d) && format(d, "%Y-%m-%d") == x) d else as.Date(NA)
  }
  if (!inherits(x, "Date") || length(x) != 1L || is.na(x))
    stop(sprintf("Argument '%s' must be a single Date or \"YYYY-MM-DD\".",
                 name), call. = FALSE)
  x
}


# Resolve a multiple selection against its choices element by element.
# match.arg(several.ok = TRUE) silently drops invalid entries as long as
# one is valid; here every entry must match a choice exactly or as an
# unambiguous abbreviation, otherwise the call stops naming the argument
# and the offending values.
.matchChoices <- function(x, choices, name) {
  if (!is.character(x) || !length(x) || anyNA(x))
    stop(sprintf("Argument '%s' must be a character vector without NA.",
                 name), call. = FALSE)
  i <- pmatch(x, choices, duplicates.ok = TRUE)
  if (anyNA(i))
    stop(sprintf("Argument '%s': unknown or ambiguous value(s) %s; use %s.",
                 name, paste(dQuote(x[is.na(i)], FALSE), collapse = ", "),
                 paste(dQuote(choices, FALSE), collapse = ", ")),
         call. = FALSE)
  unique(choices[i])
}


# Validate a single year; NULL yields the default.
.asYear <- function(x, name = "year", default = NULL) {
  if (is.null(x)) return(default)
  if (length(x) != 1L || !.isWhole(x))
    stop(sprintf("Argument '%s' must be a single whole number.", name),
         call. = FALSE)
  as.integer(x)
}


# Validate an optional vector of whole numbers (years, ids).
.checkWhole <- function(x, name) {
  if (is.null(x)) return(invisible(NULL))
  if (!length(x) || !all(.isWhole(x)))
    stop(sprintf("Argument '%s' must be a vector of whole numbers without NA.",
                 name), call. = FALSE)
  invisible(x)
}


# Finite whole numbers within the integer range (so as.integer() is exact).
.isWhole <- function(x) {
  is.numeric(x) && !anyNA(x) && all(is.finite(x)) &&
    all(abs(x) <= .Machine$integer.max) && all(x == round(x))
}


# Parse dates as delivered by the various sources (dd.mm.yyyy, dd-mm-yyyy,
# yyyy-mm-dd). Empty strings become NA.
.parseDateAny <- function(x) {
  x <- trimws(as.character(x))
  x[x == ""] <- NA_character_
  out <- as.Date(rep(NA_character_, length(x)))
  for (fmt in c("%d.%m.%Y", "%d-%m-%Y", "%Y-%m-%d", "%d/%m/%Y")) {
    todo <- is.na(out) & !is.na(x)
    if (!any(todo)) break
    out[todo] <- as.Date(x[todo], format = fmt, optional = TRUE)
  }
  bad <- is.na(out) & !is.na(x)
  if (any(bad))
    stop(sprintf("Unparseable date value(s) in the source: %s.",
                 paste(head(unique(x[bad]), 5), collapse = ", ")),
         call. = FALSE)
  out
}


.asInt <- function(x) {
  x <- trimws(as.character(x))
  x[x == ""] <- NA_character_
  suppressWarnings(as.integer(x))
}


# Stop with a schema error naming the missing columns and the source.
.requireCols <- function(x, cols, what) {
  miss <- setdiff(cols, names(x))
  if (length(miss))
    stop(sprintf(paste0("Unexpected schema of %s: column(s) %s missing.\n",
                        "Available: %s.\nThe source format may have changed."),
                 what, paste(sQuote(miss, FALSE), collapse = ", "),
                 paste(names(x), collapse = ", ")),
         call. = FALSE)
  invisible(TRUE)
}


# Official cantonal numbering (BFS) -> abbreviation. Stable since 1979 (JU).
.kantonAbbrev <- c(
  "ZH", "BE", "LU", "UR", "SZ", "OW", "NW", "GL", "ZG", "FR", "SO", "BS",
  "BL", "SH", "AR", "AI", "SG", "GR", "AG", "TG", "TI", "VD", "VS", "NE",
  "GE", "JU"
)


.resetRownames <- function(x) {
  rownames(x) <- NULL
  x
}
