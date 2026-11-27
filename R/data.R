# Data access: one file per publication year on GitHub Releases, listed in a
# manifest. Files are downloaded on first use, cached on disk and in memory,
# and downloaded again when the manifest shows they have been updated.

.epibib_env <- new.env(parent = emptyenv())

.epibib_default_url <-
  "https://github.com/CIRANO-Research-Center/EpiBibR/releases/download/data/"

# The release folder can be overridden with options(EpiBibR.data_url = "...").
.epibib_url <- function(file) {
  base <- getOption("EpiBibR.data_url", .epibib_default_url)
  paste0(sub("/?$", "/", base), file)
}

.epibib_cache_dir <- function() {
  dir <- tools::R_user_dir("EpiBibR", which = "cache")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  dir
}

.epibib_download <- function(file, dest) {
  url <- .epibib_url(file)
  tmp <- tempfile(tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  tryCatch(
    curl::curl_download(url, tmp, quiet = TRUE),
    error = function(e) {
      stop(
        "EpiBibR could not download ", url, "\n",
        "Reason: ", conditionMessage(e), "\n",
        "Check your internet connection and try again.",
        call. = FALSE
      )
    }
  )
  file.rename(tmp, dest)
  invisible(dest)
}

# The manifest is fetched once per session; offline, the cached copy is used.
.epibib_manifest <- function(refresh = FALSE) {
  if (!refresh && !is.null(.epibib_env$manifest)) {
    return(.epibib_env$manifest)
  }
  cache <- file.path(.epibib_cache_dir(), "manifest.csv")
  tryCatch(
    .epibib_download("manifest.csv", cache),
    error = function(e) {
      if (!file.exists(cache)) stop(e)
      message("EpiBibR: could not check for updated data; using the cached copy.")
    }
  )
  manifest <- utils::read.csv(cache, stringsAsFactors = FALSE)
  .epibib_env$manifest <- manifest
  manifest
}

# Resolves the `years` argument to years present in the manifest.
.epibib_resolve_years <- function(years, manifest) {
  available <- manifest$year
  if (is.null(years)) {
    this_year <- as.integer(format(Sys.Date(), "%Y"))
    return(max(available[available <= this_year]))
  }
  if (identical(years, "all")) {
    return(available)
  }
  years <- suppressWarnings(as.integer(years))
  if (anyNA(years)) {
    stop("`years` must be NULL, \"all\" or a vector of years such as 2020:2022.",
         call. = FALSE)
  }
  missing_years <- setdiff(years, available)
  if (length(missing_years)) {
    warning("No EpiBibR data for: ", paste(missing_years, collapse = ", "),
            ". Available years: ", min(available), "-", max(available), ".",
            call. = FALSE)
  }
  intersect(years, available)
}

.epibib_load_year <- function(row, refresh = FALSE, quiet = FALSE) {
  key <- paste(row$year, row$md5)
  if (!refresh && !is.null(.epibib_env$years[[key]])) {
    return(.epibib_env$years[[key]])
  }
  dest <- file.path(.epibib_cache_dir(), row$file)
  stale <- !file.exists(dest) || unname(tools::md5sum(dest)) != row$md5
  if (refresh || stale) {
    if (!quiet) message(sprintf("EpiBibR: downloading %d references from %d (%.1f MB)",
                    row$records, row$year, row$size / 1e6))
    .epibib_download(row$file, dest)
  }
  data <- readRDS(dest)
  if (is.null(.epibib_env$years)) .epibib_env$years <- list()
  .epibib_env$years[[key]] <- data
  data
}

# Returns the bibliographic data frame for the requested years.
.epibib_data <- function(years = NULL, refresh = FALSE) {
  manifest <- .epibib_manifest(refresh = refresh)
  years <- .epibib_resolve_years(years, manifest)
  if (!length(years)) {
    return(.epibib_load_year(manifest[nrow(manifest), ])[0, ])
  }
  rows <- manifest[match(years, manifest$year), ]
  # Several years to download: one summary message instead of one per year.
  quiet <- FALSE
  if (nrow(rows) > 1) {
    todo <- refresh | vapply(seq_len(nrow(rows)), function(i) {
      dest <- file.path(.epibib_cache_dir(), rows$file[i])
      !file.exists(dest) || unname(tools::md5sum(dest)) != rows$md5[i]
    }, logical(1))
    if (any(todo)) {
      message(sprintf("EpiBibR: downloading %s references from %d year(s) (%.1f MB)",
                      format(sum(rows$records[todo]), big.mark = ","),
                      sum(todo), sum(rows$size[todo]) / 1e6))
    }
    quiet <- TRUE
  }
  parts <- lapply(seq_len(nrow(rows)), function(i) .epibib_load_year(rows[i, ], refresh, quiet))
  data <- do.call(rbind, parts)
  rownames(data) <- NULL
  data
}

#' EpiBib_years
#'
#' @description Lists the publication years available in EpiBibR, with the
#'   number of references and the download size of each year. The data are
#'   rebuilt from PubMed every month.
#'
#' @return A data frame with columns \code{year}, \code{records},
#'   \code{size_mb} and \code{updated}.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_years()
#' }
EpiBib_years <- function() {
  m <- .epibib_manifest()
  data.frame(year = m$year, records = m$records,
             size_mb = round(m$size / 1e6, 1), updated = m$updated)
}

#' EpiBib_clear_cache
#'
#' @description Deletes the EpiBibR data cached on disk and in memory. The
#'   data will be downloaded again the next time a function needs it.
#'
#' @return Invisibly, the path of the deleted cache folder.
#' @export
#'
#' @examples
#' \dontrun{
#' EpiBib_clear_cache()
#' }
EpiBib_clear_cache <- function() {
  dir <- tools::R_user_dir("EpiBibR", which = "cache")
  unlink(dir, recursive = TRUE)
  rm(list = ls(.epibib_env), envir = .epibib_env)
  invisible(dir)
}
