# Add abstracts from PubMed to references

Adds the abstracts (column `AB`) to a set of references by retrieving
them live from PubMed. Abstracts may be protected by copyright: use them
for your own research and do not redistribute them.

## Usage

``` r
EpiBib_add_abstracts(data)
```

## Arguments

- data:

  A data frame returned by an EpiBibR function.

## Value

`data` with an `AB` column (upper case, as the other columns; `NA` when
PubMed has no abstract).

## Examples

``` r
# \donttest{
df <- EpiBib_add_abstracts(EpiBib_author("Colson", years = 2020))
# }
```
