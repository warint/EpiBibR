"""Archive the GitHub traffic statistics of a repository.

GitHub keeps traffic data for 14 days only. Run this script at least once
a week (the workflow runs it daily) to keep the full history in CSV files:

  views.csv       date, views, unique_visitors        (one row per day)
  clones.csv      date, clones, unique_cloners        (one row per day)
  referrers.csv   snapshot, referrer, views, unique_visitors (last 14 days)
  paths.csv       snapshot, path, title, views, unique_visitors (last 14 days)
  downloads.csv   snapshot, release, asset, downloads (cumulative counts)

Usage: GITHUB_TOKEN=... python archive_traffic.py OWNER/REPO OUTPUT_DIR
The token needs read access to the repository's administration (traffic).
"""
import csv
import datetime
import json
import os
import sys
import urllib.request

repo, out = sys.argv[1], sys.argv[2]
token = os.environ.get("GITHUB_TOKEN", "")
if not token:
    sys.exit("GITHUB_TOKEN is not set.")
today = datetime.date.today().isoformat()


def get(path):
    req = urllib.request.Request(
        f"https://api.github.com/repos/{repo}/{path}",
        headers={"Authorization": f"Bearer {token}",
                 "Accept": "application/vnd.github+json",
                 "X-GitHub-Api-Version": "2022-11-28",
                 "User-Agent": "traffic-archiver"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def read(name):
    p = os.path.join(out, name)
    if not os.path.exists(p):
        return []
    with open(p, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def write(name, fields, rows):
    with open(os.path.join(out, name), "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)


def daily(kind, count_name, unique_name):
    # Daily counts: the newest data win, as GitHub completes the last days.
    rows = {r["date"]: r for r in read(f"{kind}.csv")}
    for d in get(f"traffic/{kind}?per=day")[kind]:
        date = d["timestamp"][:10]
        rows[date] = {"date": date, count_name: d["count"], unique_name: d["uniques"]}
    write(f"{kind}.csv", ["date", count_name, unique_name],
          [rows[k] for k in sorted(rows)])
    return len(rows)


def snapshot(name, fields, new_rows):
    # 14-day aggregates: one snapshot per day, replaced if run twice.
    rows = [r for r in read(name) if r["snapshot"] != today]
    write(name, ["snapshot"] + fields, rows + [dict(snapshot=today, **r) for r in new_rows])


os.makedirs(out, exist_ok=True)
n_views = daily("views", "views", "unique_visitors")
n_clones = daily("clones", "clones", "unique_cloners")
snapshot("referrers.csv", ["referrer", "views", "unique_visitors"],
         [{"referrer": r["referrer"], "views": r["count"], "unique_visitors": r["uniques"]}
          for r in get("traffic/popular/referrers")])
snapshot("paths.csv", ["path", "title", "views", "unique_visitors"],
         [{"path": p["path"], "title": p["title"], "views": p["count"], "unique_visitors": p["uniques"]}
          for p in get("traffic/popular/paths")])
snapshot("downloads.csv", ["release", "asset", "downloads"],
         [{"release": rel["tag_name"], "asset": a["name"], "downloads": a["download_count"]}
          for rel in get("releases?per_page=100") for a in rel["assets"]])
print(f"{repo}: {n_views} days of views, {n_clones} days of clones archived ({today}).")
