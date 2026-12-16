# Local cache ---------------------------------------------------------------
#
# Layout:  <cache>/<source>/<version>/<key>.rds
# Every cached object is the *parsed* result including its source metadata,
# so a cache hit returns exactly what the original download returned.

#' @importFrom tools R_user_dir
.cacheDir <- function() {
  getOption("helvetia.cacheDir", R_user_dir("helvetia", "cache"))
}


.cachePath <- function(source, version, ...) {
  clean <- function(x) gsub("[^A-Za-z0-9._-]", "_", as.character(x))
  key <- paste(clean(c(...)), collapse = "_")
  if (!nzchar(key)) key <- "data"
  file.path(.cacheDir(), clean(source), clean(version), paste0(key, ".rds"))
}


# Fetch through the cache.
#   maxAge: age in days up to which a cached copy is used without asking
#           the source (unless refresh). An older copy, or none, means the
#           source is tried; if it is unreachable, an existing copy is
#           returned as fallback. maxAge = Inf (default) uses any cached
#           copy; maxAge = 0 always tries the source first (small,
#           frequently changing metadata).
# With cache = FALSE nothing is read from or written to the cache.
#   validate: optional function(x) -> TRUE/FALSE; a cached entry that fails
#             it (e.g. written by an older package version) is ignored, as
#             if absent, and never returned as fallback.
#   store:    optional function(x) -> TRUE/FALSE; a fresh result failing it
#             is returned but not written, so it cannot replace a good entry.
# A cached copy returned because the source failed carries the attribute
# "cacheFallback" = TRUE, so callers can avoid combining it with new data.
.cached <- function(source, version, key, fetch, cache = TRUE, refresh = FALSE,
                    maxAge = Inf, validate = NULL, store = NULL) {
  .checkFlag(cache)
  .checkFlag(refresh)
  if (!is.numeric(maxAge) || length(maxAge) != 1L || is.na(maxAge) ||
      maxAge < 0)
    stop("Argument 'maxAge' must be a single non-negative number (days).",
         call. = FALSE)
  path <- .cachePath(source, version, key)
  old <- if (cache && file.exists(path)) .readCached(path, validate)
  have <- !is.null(old)

  if (have && !refresh &&
      as.numeric(difftime(Sys.time(), file.mtime(path), units = "days")) <=
        maxAge)
    return(old)

  res <- tryCatch(fetch(), error = function(e) e)

  if (inherits(res, "error")) {
    if (have) {
      warning(sprintf(
        "%s could not be retrieved (%s); using the cached copy from %s.",
        source, conditionMessage(res),
        format(file.mtime(path), "%Y-%m-%d %H:%M")), call. = FALSE)
      attr(old, "cacheFallback") <- TRUE
      return(old)
    }
    stop(res)
  }
  if (!is.null(validate) && !isTRUE(validate(res)))
    stop(sprintf("Unexpected structure of the %s result.", source),
         call. = FALSE)

  if (cache && (is.null(store) || isTRUE(store(res)))) .saveAtomic(res, path)
  res
}


# Write to a temporary file in the same directory and move it into place,
# so that a concurrent reader never sees a half-written entry.
.saveAtomic <- function(x, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(paste0(basename(path), "."), tmpdir = dirname(path),
                  fileext = ".part")
  on.exit(unlink(tmp), add = TRUE)
  saveRDS(x, tmp)
  .moveFile(tmp, path)
}


#' List and Clear the Local Cache
#'
#' Downloads are kept in a local cache so that repeated calls are fast and
#' work offline. `cacheList()` shows what is stored, e.g. to see which stands
#' are available without network access; `cacheClear()` removes entries,
#' e.g. to free disk space or to force a complete new download.
#'
#' The cache lives in [tools::R_user_dir()]`("helvetia", "cache")`; set
#' `options(helvetia.cacheDir = <path>)` to use another directory. A
#' single result is refreshed with the argument `refresh = TRUE` of the
#' respective data function.
#'
#' Only files helvetia writes itself are listed and removed: the `.rds`
#' entries in the version directories that each source creates (e.g.
#' `pxweb/px-x-0102010000_101/`) and the ThemaKart archives (`set.zip`).
#' Other files and directories, also inside the cache directory or a
#' source directory, are left alone, and symbolic links are not followed.
#'
#' @param source optional source name to restrict the operation to, one of
#'   `"agvch"`, `"pxweb"`, `"sdmx"`, `"area"`, `"geometry"`, `"themakart"`,
#'   `"priminfo"`; `NULL` for all sources.
#'
#' @return `cacheList()` returns a data.frame with the columns `source`,
#'   `version`, `file`, `sizeMb` and `modified`; it is an administrative
#'   table, not part of the data model, and its columns follow the general
#'   naming rule. `cacheClear()` returns the number of removed files
#'   invisibly.
#'
#' @family swiss.source
#' @concept caching
#' @concept reproducibility
#' @examples
#' cacheList()
#' @export
cacheList <- function(source = NULL) {
  f <- .cacheFiles(source)
  if (!nrow(f))
    return(data.frame(source = character(), version = character(),
                      file = character(), sizeMb = numeric(),
                      modified = as.POSIXct(character())))
  info <- file.info(f$path)
  data.frame(source   = f$source,
             version  = f$version,
             file     = basename(f$path),
             sizeMb   = round(info$size / 2^20, 2),
             modified = info$mtime)
}


#' @rdname cacheList
#' @export
cacheClear <- function(source = NULL) {
  f <- .cacheFiles(source)
  n <- sum(file.remove(f$path))
  message(sprintf("%d cached file(s) removed.", n))
  invisible(n)
}


# Read a cache entry; unreadable or invalid entries count as absent.
.readCached <- function(path, validate = NULL) {
  x <- tryCatch(readRDS(path), error = function(e) NULL)
  if (is.null(x) || (!is.null(validate) && !isTRUE(validate(x)))) return(NULL)
  x
}


# The cache sources; cacheList()/cacheClear() accept only these names, so a
# value like "../x" can never address a directory outside the cache.
.cacheSources <- c("agvch", "pxweb", "sdmx", "area", "geometry", "themakart",
                   "priminfo")

# Version directories each source writes (after .cachePath() cleaning), and
# the files allowed in them. A directory or file of another name in the
# cache is not helvetia's and is never listed or removed. Keep in step with
# the .cached() calls and .themakartDir().
.cacheLayout <- list(
  agvch     = list(version = "^(snapshot|mutations|levels)$"),
  pxweb     = list(version = "^px-x-[0-9]+_[0-9]+$"),
  sdmx      = list(version = "^(DF|CL)_[A-Z0-9_]+$"),
  area      = list(version = "^[0-9]{4}_[0-9]{2}$"),
  geometry  = list(version = "^(stac|swissboundaries3d[A-Za-z0-9._-]*)$"),
  themakart = list(version = "^(sets|[0-9]{4})$",
                   file = "^(index\\.rds|set\\.(zip|rds))$"),
  priminfo  = list(version = "^[0-9]{4}$"))

.checkCacheSource <- function(source) {
  if (is.null(source)) return(.cacheSources)
  if (!is.character(source) || length(source) != 1L || is.na(source) ||
      !source %in% .cacheSources)
    stop(sprintf("Argument 'source' must be NULL or one of %s.",
                 paste(sprintf("\"%s\"", .cacheSources), collapse = ", ")),
         call. = FALSE)
  source
}


# The files helvetia owns in the cache: <root>/<source>/<version>/<key>.rds
# for every source, and <root>/themakart/<set>/set.zip. Everything else is
# not touched, even inside the cache directory: the cache may be set to a
# directory shared with other files. Paths are checked after normalisation
# (no symbolic links out of the source directory). Returns a data.frame
# with path, source and version.
.cacheFiles <- function(source = NULL) {
  root <- normalizePath(.cacheDir(), winslash = "/", mustWork = FALSE)
  out <- lapply(.checkCacheSource(source), function(src) {
    base <- file.path(root, src)
    if (!dir.exists(base) || .isLink(base)) return(NULL)
    lay <- .cacheLayout[[src]]
    vers <- list.dirs(base, recursive = FALSE, full.names = TRUE)
    vers <- vers[grepl(lay$version, basename(vers)) & !.isLink(vers)]
    files <- unlist(lapply(vers, function(v) {
      f <- list.files(v, pattern = lay$file %||% "\\.rds$", full.names = TRUE)
      f[!dir.exists(f) & !.isLink(f)]
    }), use.names = FALSE)
    if (!length(files)) return(NULL)
    norm <- normalizePath(files, winslash = "/", mustWork = FALSE)
    if (!all(startsWith(norm, paste0(normalizePath(base, winslash = "/"), "/"))))
      stop("Refusing to touch files outside the cache directory.",
           call. = FALSE)
    data.frame(path = files, source = src,
               version = basename(dirname(files)), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out)
  if (is.null(out))
    out <- data.frame(path = character(), source = character(),
                      version = character(), stringsAsFactors = FALSE)
  out
}


.isLink <- function(path) {
  l <- Sys.readlink(path)
  !is.na(l) & nzchar(l)
}
