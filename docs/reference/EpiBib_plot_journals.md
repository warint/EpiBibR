# Top journals in coronavirus research

Where is coronavirus research published? Ranks journals by number of
references and reports how concentrated publication is: the number of
journals, the share of the top journals and how many journals publish
half of all references.

## Usage

``` r
EpiBib_plot_journals(
  data = EpiBib_references(years = 2020:as.integer(format(Sys.Date(), "%Y"))),
  top = 15
)
```

## Arguments

- data:

  Data frame from an EpiBibR function. Defaults to 2020 onwards.

- top:

  Number of journals shown.

## Value

A ggplot; its `$data` is the journal table.

## Examples

``` r
# \donttest{
EpiBib_plot_journals(EpiBib_references(years = 2020:2022))

# }
```
