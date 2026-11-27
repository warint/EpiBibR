# Research output by first author's country

Which countries produce coronavirus research? Ranks countries by the
number of references whose first author is based there, with each
country's share and its 95% confidence interval (Wilson), the share of
references with a known country, and the concentration of output
(Herfindahl-Hirschman index).

## Usage

``` r
EpiBib_plot_countries(data = EpiBib_references(years = "all"), top = 15)
```

## Arguments

- data:

  Data frame from an EpiBibR function. Defaults to all years.

- top:

  Number of countries shown.

## Value

A ggplot; its `$data` is the country table.

## Examples

``` r
# \donttest{
EpiBib_plot_countries(EpiBib_references(years = 2020:2022))

# }
```
