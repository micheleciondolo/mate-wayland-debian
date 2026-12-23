#!/bin/sh
# Compares packaging/packages.conf with the releases MATE has published.
# Usage: packaging/check-versions.sh [--issues]
# --issues (in the GitHub Action) opens one issue per new version.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
grep -v -e '^#' -e '^$' "$here/packages.conf" | while read -r name have; do
    tags=$(git ls-remote --tags --refs "https://github.com/mate-desktop/$name")
    newest=$(printf '%s\n' "$tags" | sed 's#.*refs/tags/v\{0,1\}##' |
        grep -E '^[0-9]+(\.[0-9]+)+$' | sort -V | tail -1)
    [ -n "$newest" ] || { echo "$name: no releases found" >&2; exit 1; }
    if [ "$(printf '%s\n%s\n' "$have" "$newest" | sort -V | tail -1)" = "$have" ]; then
        echo "$name $have: up to date"
        continue
    fi
    echo "$name $have: $newest is out"
    [ "${1:-}" = --issues ] || continue
    title="MATE: $name $newest"
    if gh issue list --repo "$GITHUB_REPOSITORY" --state all --limit 500 --json title --jq '.[].title' |
        grep -qxF "$title"; then
        continue
    fi
    gh issue create --repo "$GITHUB_REPOSITORY" --title "$title" --body "È uscita la versione **$newest** di $name (qui si compila la $have).

Novità: https://github.com/mate-desktop/$name/releases

Per provarla: cambiare il numero in \`packaging/packages.conf\`. Se una patch in \`packaging/$name/patches/\` non si applica più, la build si ferma e non pubblica niente."
done
