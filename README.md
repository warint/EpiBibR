# EpiBibR traffic statistics

GitHub keeps the traffic statistics of a repository for 14 days only. The
[Archive traffic](https://github.com/warint/EpiBibR/actions/workflows/archive-traffic.yml)
workflow saves them here every day, so the full history is kept.

| File | Content |
|---|---|
| `views.csv` | Views of the repository's GitHub pages per day, and unique visitors |
| `clones.csv` | Git clones per day, and unique cloners |
| `referrers.csv` | Sites that sent visitors, over the 14 days before each snapshot |
| `paths.csv` | Most viewed pages, over the 14 days before each snapshot |
| `downloads.csv` | Cumulative downloads of each release file, at each snapshot; `manifest.csv` of the `data` release counts the R sessions that loaded EpiBibR's data |

The history starts on 2026-11-13, the oldest day GitHub still had when the
archive began (2026-11-27). Visits to the website (warint.github.io/EpiBibR)
are not included: GitHub does not count them.
