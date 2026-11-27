# EpiBib_author

Searches references by author name.

## Usage

``` r
EpiBib_author(author = NULL, years = NULL)
```

## Arguments

- author:

  The name of the author.

- years:

  Publication years to use: `NULL` (the default) for the current year,
  `"all"` for every year, or a vector such as `2020:2022`. See
  [`EpiBib_years`](https://warint.github.io/EpiBibR/reference/EpiBib_years.md)
  for what is available.

## Value

Data frame with the references from the selected author.

## Examples

``` r
# \donttest{
df <- EpiBib_author("Yang")
#> EpiBibR: downloading 27107 references from 2026 (5.5 MB)
df <- EpiBib_author("Colson", years = "all")
#> EpiBibR: downloading 313,023 references from 77 year(s) (55.9 MB)
# }
```
