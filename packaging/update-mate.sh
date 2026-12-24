#!/bin/bash
# Moves the MATE components in packages.conf to the releases MATE has
# published since, one at a time. Each new version is built, installed on a
# clean Debian and tried in a running session; it is kept only if all of that
# works. Otherwise the old version stays, and an issue says what went wrong.
#
# Usage: packaging/update-mate.sh   (in the GitHub Action "MATE updates")
# Prints what it does; the new versions are left in packages.conf, committed.
set -uo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
cd "$top" || exit 1
conf=packaging/packages.conf
export DISTRO=debian SUITE=${SUITE:-forky}
logs=${LOGS:-/tmp/update-mate}
mkdir -p "$logs"

newest() {
    git ls-remote --tags --refs "https://github.com/mate-desktop/$1" | sed 's#.*refs/tags/v\{0,1\}##' |
        grep -E '^[0-9]+(\.[0-9]+)+$' | sort -V | tail -1
}

# Build, install and run what packages.conf says now.
try() {
    # "&&": "set -e" has no effect in a function called by "if".
    {
        sudo env DISTRO=debian SUITE="$SUITE" MWD_GIT_VERSIONS=1 packaging/build-all.sh &&
            sudo rm -rf "$top/trial" &&
            packaging/make-apt-repo.sh packaging/build trial "$SUITE" https://example.invalid &&
            sudo env DISTRO=debian SUITE="$SUITE" packaging/test-install.sh trial &&
            packaging/test-session.sh trial "$logs/shots"
    } > "$logs/$1.log" 2>&1 < /dev/null
}

report() { # <name> <old> <new> <log>
    local title="MATE: $1 $3"
    gh issue list --state all --limit 500 --json title --jq '.[].title' | grep -qxF "$title" && return
    gh issue create --title "$title" --body "È uscita la versione **$3** di $1, ma la prova automatica non è riuscita: resta la $2, e non è stato pubblicato niente.

Novità: https://github.com/mate-desktop/$1/releases
Prova completa: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID

Ultime righe:
\`\`\`
$(tail -25 "$4" | cut -c1-300)
\`\`\`"
}

updates=
while read -r name have; do
    new=$(newest "$name")
    [ -n "$new" ] || { echo "$name: no releases found" >&2; exit 1; }
    if [ "$(printf '%s\n%s\n' "$have" "$new" | sort -V | tail -1)" = "$have" ]; then
        echo "$name $have: up to date"
    elif ! curl -fsIL -o /dev/null "https://github.com/mate-desktop/$name/releases/download/v$new/$name-$new.tar.xz"; then
        echo "$name $have: $new is tagged but not released yet"
    else
        echo "$name $have: $new is out"
        updates="$updates $name:$have:$new"
    fi
done < <(grep -v -e '^#' -e '^$' "$conf")
[ -n "$updates" ] || exit 0

# A throwaway key: nothing made here is published.
gpg --batch --passphrase '' --quick-generate-key 'trial <trial@example.invalid>' rsa3072 sign never 2>/dev/null

echo "Trying the present versions first"
if ! try present; then
    tail -60 "$logs/present.log"
    echo "::error::The present versions do not pass the test either: nothing was updated."
    exit 1
fi

for update in $updates; do
    IFS=: read -r name have new <<< "$update"
    echo "Trying $name $new"
    sed -i "s/^$name .*/$name $new/" "$conf"
    git commit -qm "$name $new" "$conf"
    if try "$name"; then
        echo "$name $new works"
    else
        tail -60 "$logs/$name.log"
        echo "::warning::$name $new does not pass the test: $have stays."
        git reset -q --hard HEAD~1
        report "$name" "$have" "$new" "$logs/$name.log"
    fi
done
