#!/usr/bin/env bash
# Shows what each new version changes against the version before it, so a
# reviewer reads the real change instead of a whole new file:
#   - the source file, exchange/{v}.json or standard/{v}.json;
#   - its rendered files in dist/.
# A version is new when its source file was added since BASE (default
# origin/main). Prints Markdown, ready for a CI job summary.
# Needs bash, git and diff. Run from the repository root.
set -euo pipefail
shopt -s nullglob

base=${1:-origin/main}

previous() {
    local folder=$1 version=$2
    for file in "$folder"/*.json; do basename "$file" .json; done \
        | { cat; echo "$version"; } \
        | sort -uV \
        | grep -B1 -x -F "$version" \
        | grep -v -x -F "$version" || true
}

block() {
    local old=$1 new=$2
    echo
    echo "<details><summary><code>$new</code> frente a <code>$old</code></summary>"
    echo
    echo '```diff'
    diff -u --label "$old" --label "$new" "$old" "$new" || true
    echo '```'
    echo
    echo '</details>'
}

added=$(git diff --name-only --diff-filter=A "$base"...HEAD -- 'standard/*.json' 'exchange/*.json')

if [[ -z "$added" ]]; then
    echo "Sin versiones nuevas frente a $base."
    exit 0
fi

for file in $added; do
    folder=$(dirname "$file")
    version=$(basename "$file" .json)
    before=$(previous "$folder" "$version")

    echo "## $folder $version"

    if [[ -z "$before" ]]; then
        echo
        echo "Primera versión de $folder: no hay con qué comparar."
        continue
    fi

    echo
    echo "Cambios frente a $before."
    block "$folder/$before.json" "$file"

    for rendered in "dist/$folder/$version"/*; do
        old="dist/$folder/$before/$(basename "$rendered")"
        [[ -f "$old" ]] && block "$old" "$rendered"
    done
    echo
done
