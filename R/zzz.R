.onAttach <- function(libname, pkgname) {
  packageStartupMessage(
    "EpiBibR: PubMed citation data, courtesy of the U.S. National Library of Medicine,\n",
    "rebuilt monthly (it may not reflect the most current PubMed data).\n",
    "If EpiBibR helps your work, please cite Warin (2020) and Warin (2021): ",
    "citation(\"EpiBibR\")."
  )
}

# Caption for charts: source attribution (NLM terms), the articles to cite
# and the data date. Charts travel into papers and slides with their caption.
.epibib_caption <- function() {
  m <- .epibib_env$manifest
  date <- if (is.null(m)) format(Sys.Date()) else max(m$updated)
  paste0("Source: PubMed, courtesy of the U.S. National Library of Medicine; ",
         "EpiBibR (Warin, 2020, 2021), data as of ", date, ".")
}

# `.data` is the ggplot2/rlang pronoun used inside aes().
utils::globalVariables(".data")
