# Coronavirus research at a glance

This article describes the coronavirus literature in PubMed with the
charts of EpiBibR and a few lines of R. It is rebuilt with the data: the
figures below use the data of **2026-11-27**, **541,506 references**
from 1949 to today. Each chart shows its code; copy it to run the same
analysis on a subset (a topic, a country, a journal).

## Three outbreaks, one explosion

``` r
EpiBib_plot_growth()
```

![Line chart of coronavirus references per year on a log scale, with
SARS, MERS and COVID-19
marked](at-a-glance_files/figure-html/growth-1.png)

Coronavirus research was a small field for half a century: **169
references a year** on average from 1980 to 2002. The **SARS** outbreak
multiplied it by 9 in 2003, then it declined slowly; **MERS** (2012)
caused a smaller rise. **COVID-19** is of another order: 78,183
references in 2020, 89 times 2019, and a peak of 123,193 in 2021. Since
then, output has fallen every year, but 2025 (39,797 references) is
still 45 times the pre-pandemic level.

## The 2020 shock changed what was published

In 2020, journals filled with short, fast formats. Letters, comments and
editorials went from a few percent of the references to a quarter of
them, then returned to their usual level as research articles caught up.

``` r
types <- c("Letters, comments and editorials" = "LETTER|COMMENT|EDITORIAL",
           "Reviews" = "REVIEW",
           "Case reports" = "CASE REPORTS")
d <- all[all$PY >= 2005 & all$PY <= this_year, ]
shares <- do.call(rbind, lapply(names(types), function(t) {
  s <- tapply(grepl(types[[t]], d$DT), d$PY, mean)
  data.frame(type = t, year = as.integer(names(s)), share = as.numeric(s))
}))
shares$type <- factor(shares$type, levels = names(types))

ggplot(shares, aes(year, share, colour = type)) +
  geom_vline(xintercept = c(2003, 2012, 2020), colour = "#c3c2b7", linetype = "dashed", linewidth = 0.4) +
  geom_line(linewidth = 0.7) +
  geom_point(size = 1.4) +
  scale_colour_manual(values = c("#2a78d6", "#eb6834", "#1baf7a"), name = NULL) +
  scale_y_continuous(labels = function(x) paste0(100 * x, "%")) +
  labs(title = "Document types in coronavirus research",
       subtitle = "Share of each year's references (a reference can have several types)",
       x = NULL, y = NULL,
       caption = paste0(this_year, ": year to date. Source: PubMed, courtesy of the U.S. National Library of Medicine.")) +
  theme_epibib()
```

![Line chart of the share of letters, comments and editorials, reviews
and case reports per year since
2005](at-a-glance_files/figure-html/doctypes-1.png)

Letters, comments and editorials were **2.7%** of the references in
2019, **24.5%** in 2020 and **2.6%** in 2025. The same pattern, on a
smaller scale, followed MERS: they reached 10.7% in 2015. Reviews, by
contrast, did not change with the pandemic: they stayed between 10% and
14% of the references every year since 2010.

## Larger teams

``` r
au <- lengths(strsplit(ifelse(is.na(all$AU), "", all$AU), ";", fixed = TRUE))
team <- data.frame(year = as.integer(names(tapply(au, all$PY, mean))),
                   mean = as.numeric(tapply(au, all$PY, mean)),
                   share10 = as.numeric(tapply(au >= 10, all$PY, mean)))
team <- team[team$year >= 1975 & team$year <= this_year, ]

ggplot(team, aes(year, mean)) +
  geom_line(colour = "#2a78d6", linewidth = 0.7) +
  geom_point(colour = "#2a78d6", size = 1.4) +
  labs(title = "Authors per reference",
       subtitle = sprintf("Mean number of authors  ·  %d: %.1f  ·  %d: %.1f  ·  references with 10 or more authors in %d: %s",
                          1990, team$mean[team$year == 1990], last_full, team$mean[team$year == last_full],
                          last_full, pct(team$share10[team$year == last_full])),
       x = NULL, y = NULL,
       caption = "Source: PubMed, courtesy of the U.S. National Library of Medicine.") +
  theme_epibib()
```

![Line chart of the mean number of authors per reference per year since
1975](at-a-glance_files/figure-html/teams-1.png)

Coronavirus research is done by ever larger teams: 3.8 authors per
reference on average in 1990, 7.5 in 2019 and 8.1 in 2025. The only
break is 2020 (5.9), when the short formats, often signed by one or two
authors, pulled the mean down.

## Who publishes

``` r
EpiBib_plot_countries(covid)
```

![Bar chart of the share of references by first author country since
2020, with 95% confidence
intervals](at-a-glance_files/figure-html/countries-1.png)

Since 2020, the first authors of coronavirus research are spread over
180 countries. The **USA** leads with 22.8% of the references with a
known country, ahead of **China** (10.5%).

``` r
EpiBib_plot_country_trends()
```

![Line chart of the yearly share of references for the five leading
countries since
2003](at-a-glance_files/figure-html/country-trends-1.png)

The long view tells a different story. China’s share was at its highest
in 2003, the year of SARS (43.0%, against 18.1% for the USA), and China
led again from 2017 to 2019 (26.7% in 2019, against 18.4%). In 2020, the
rest of the world entered the field: China’s share fell to 8.4% in 2021,
and has been rising since (13.0% in 2025).

## Where it is published

``` r
EpiBib_plot_journals(covid)
```

![Bar chart of the 15 journals with the most coronavirus references
since 2020](at-a-glance_files/figure-html/journals-1.png)

COVID-19 research is spread over many journals, led by large open-access
titles (*PLOS ONE*, *IJERPH*, *Scientific Reports*, *Cureus*) rather
than by the specialised virology journals. It is much less concentrated
than before the pandemic: the top 15 journals published 27.9% of the
references from 2010 to 2019, and 13.2% since 2020.

## What it is about

``` r
p <- EpiBib_plot_topics()
p
```

![Heatmap of the 20 most frequent MeSH terms by year, sorted by
trend](at-a-glance_files/figure-html/topics-1.png)

MeSH terms, assigned by NLM indexers, show how attention moved during
the pandemic. The terms that gained the most ground since 2020 are
covid-19 vaccines (+1.0 pp/yr), vaccination (+1.0 pp/yr), spike
glycoprotein, coronavirus (+0.5 pp/yr); those that lost the most are
covid-19 testing (-0.8 pp/yr), communicable disease control (-0.7
pp/yr), china (-0.2 pp/yr). Recent references have fewer MeSH terms, as
indexing takes some months.

## Themes in titles and abstracts

The MeSH terms come late and in a controlled vocabulary. Titles and
abstracts show new themes earlier.
[`EpiBib_abstract()`](https://warint.github.io/EpiBibR/reference/EpiBib_abstract.md)
searches them live on PubMed and keeps the references that are in
EpiBibR; here, three themes, as a share of each year’s references:

``` r
themes <- c("Long COVID" = '"long covid" OR "post-covid" OR "post-acute sequelae"',
            "Artificial intelligence" = '"machine learning" OR "deep learning" OR "artificial intelligence"',
            "Mental health" = '"mental health" OR depression OR anxiety')
yrs <- 2020:last_full
trend <- do.call(rbind, lapply(names(themes), function(t) {
  hits <- EpiBib_abstract(themes[[t]], years = yrs)
  data.frame(theme = t, year = yrs,
             share = as.numeric(table(factor(hits$PY, levels = yrs))) / as.numeric(n_year[as.character(yrs)]))
}))
trend$theme <- factor(trend$theme, levels = names(themes))

ggplot(trend, aes(year, share, colour = theme)) +
  geom_line(linewidth = 0.7) +
  geom_point(size = 1.6) +
  scale_colour_manual(values = c("#2a78d6", "#eb6834", "#1baf7a"), name = NULL) +
  scale_y_continuous(labels = function(x) paste0(100 * x, "%"), limits = c(0, NA)) +
  labs(title = "Themes in the titles and abstracts of coronavirus research",
       subtitle = "Share of each year's references mentioning the theme (live PubMed search)",
       x = NULL, y = NULL,
       caption = "Source: PubMed, courtesy of the U.S. National Library of Medicine.") +
  theme_epibib()
```

![Line chart of the share of references mentioning Long COVID,
artificial intelligence and mental health per
year](at-a-glance_files/figure-html/abstracts-1.png)

Long COVID went from 0.7% of the references in 2020 to 10.2% in 2025,
and artificial intelligence from 1.2% to 3.5%. Mental health, a theme
from the first months of the pandemic, kept growing too, from 6.4% in
2020 to 12.5% in 2025.

## Languages

97.3% of the references are in English, and the share keeps rising:
87.7% in the 1970s, 89.8% in the 2000s, 97.4% since 2020. The next
languages are SPA, GER, FRE, CHI (PubMed’s codes), each under 1%.

------------------------------------------------------------------------

*Data: PubMed, courtesy of the U.S. National Library of Medicine. See
[Data and
methods](https://warint.github.io/EpiBibR/articles/data-methods.md) for
how the data are built and their limits.*

*If you use EpiBibR, please cite Warin (2020)
<https://doi.org/10.2196/19615> and Warin (2021)
<https://doi.org/10.2196/31510>.*
