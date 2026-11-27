# Search with several criteria (EpiBibR 0.1.0)

Searches the references with several criteria at once (from EpiBibR
0.1.0). Empty arguments are ignored; with no argument, every reference
is returned. The `EpiBib_*` functions do the same for one criterion
each.

## Usage

``` r
epibibr_data(
  author = "",
  year = "",
  country = "",
  title = "",
  source = "",
  abstract = ""
)
```

## Arguments

- author:

  The name of an author.

- year:

  Publication year(s), e.g. `"2020"` or `2020:2021`. Empty for every
  year.

- country:

  Country of the first author's affiliation.

- title:

  Keyword in the title.

- source:

  Name of the journal.

- abstract:

  Keyword in the title or abstract, searched live on PubMed (see
  [`EpiBib_abstract`](https://warint.github.io/EpiBibR/reference/EpiBib_abstract.md)).

## Value

Data frame with the matching references.

## Examples

``` r
# \donttest{
df <- epibibr_data(author = "Colson", year = "2020")
# }
```
