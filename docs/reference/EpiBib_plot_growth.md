# Research output per year

How fast is coronavirus research growing? Plots the number of references
per publication year (log scale), marks the SARS (2003), MERS (2012) and
COVID-19 (2020) outbreaks, and reports the peak year, the COVID-19 jump
and the latest change.

## Usage

``` r
EpiBib_plot_growth(data = NULL, from = 1960)
```

## Arguments

- data:

  Optional data frame from an EpiBibR function (e.g. the result of a
  search). By default, all references are counted from the data index,
  without downloading them.

- from:

  First year shown.

## Value

A ggplot; its `$data` is the table of counts per year.

## Examples

``` r
# \donttest{
EpiBib_plot_growth()

EpiBib_plot_growth(EpiBib_title("vaccin", years = "all"))

# }
```
