# Preset charts (EpiBibR 0.1.0)

Preset charts from EpiBibR 0.1.0, on all years: references per year
(`"line_1"`, now
[`EpiBib_plot_growth`](https://warint.github.io/EpiBibR/reference/EpiBib_plot_growth.md)),
most productive authors (`"bar_1"`) and most productive countries
(`"bar_2"`, now
[`EpiBib_plot_countries`](https://warint.github.io/EpiBibR/reference/EpiBib_plot_countries.md)).

## Usage

``` r
epibibr_visual(chart = "line_1", title = TRUE)
```

## Arguments

- chart:

  `"line_1"`, `"bar_1"` or `"bar_2"`.

- title:

  If `FALSE`, the chart has no title.

## Value

A ggplot.

## Examples

``` r
# \donttest{
epibibr_visual(chart = "line_1")

# }
```
