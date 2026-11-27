# EpiBib_AU_YE

Searches references by author and year.

## Usage

``` r
EpiBib_AU_YE(author = NULL, year = NULL)
```

## Arguments

- author:

  The name of the author.

- year:

  One or more years. Defaults to the current year.

## Value

Data frame with the references from the selected author and year(s).

## Examples

``` r
# \donttest{
df <- EpiBib_AU_YE(author = "yang", year = 2020)
#> EpiBibR: downloading 78183 references from 2020 (11.6 MB)
# }
```
