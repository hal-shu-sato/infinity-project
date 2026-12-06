#!/usr/bin/env bash
# Keeps one open issue while the github-pages version that GitHub Pages runs
# differs from the one the Gemfile pins, and closes it once they match again.
set -euo pipefail

pages=$(curl -fsS https://pages.github.com/versions.json | jq -r '."github-pages"')
pinned=$(sed -nE 's/^gem "github-pages", "~> ([0-9]+)".*/\1/p' Gemfile)
[ -n "$pages" ] && [ -n "$pinned" ] || { echo "could not read versions (pages='$pages' pinned='$pinned')" >&2; exit 1; }
echo "GitHub Pages: $pages / Gemfile: ~> $pinned"

prefix='[pages-env]'
open_issue=$(gh issue list --state open --json number,title \
  --jq "map(select(.title | startswith(\"$prefix\"))) | .[0].number // empty")

if [ "$pages" = "$pinned" ]; then
  if [ -n "$open_issue" ]; then
    gh issue close "$open_issue" --comment "GitHub Pages と Gemfile がどちらも github-pages $pages になったので閉じる。"
  fi
elif [ -z "$open_issue" ]; then
  gh issue create \
    --title "$prefix GitHub Pages は github-pages $pages、Gemfile は ~> $pinned" \
    --body "GitHub Pages の環境（https://pages.github.com/versions.json）と Gemfile の github-pages がずれている。

- GitHub Pages: $pages
- Gemfile: ~> $pinned

Dependabot の github-pages の PR があればマージし、なければ Gemfile を直す。そろうと次の実行でこの issue は閉じる。"
fi
