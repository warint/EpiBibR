.onAttach <- function(libname, pkgname) {
  packageStartupMessage(
    "EpiBibR: PubMed citation data, courtesy of the U.S. National Library of Medicine.\n",
    "Rebuilt monthly; it may not reflect the most current PubMed data. ",
    "See citation(\"EpiBibR\")."
  )
}

# Caption for charts: source attribution and data date (NLM terms).
.epibib_caption <- function() {
  m <- .epibib_env$manifest
  date <- if (is.null(m)) format(Sys.Date()) else max(m$updated)
  paste0("Source: PubMed, courtesy of the U.S. National Library of Medicine; ",
         "EpiBibR data as of ", date, ".")
}

# `.data` is the ggplot2/rlang pronoun used inside aes().
utils::globalVariables(".data")
