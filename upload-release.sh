#!/usr/bin/env bash
set -euo pipefail

repo="boveseez-ux/KEIRI-Input"
tag="KEIRI-Input"
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app="$root/KEIRI-Input.app"

for command in gh tar sha256sum; do
    if ! command -v "$command" >/dev/null 2>&1; then
        printf 'Required command not found: %s\n' "$command" >&2
        exit 1
    fi
done

if [[ ! -d "$app" ]]; then
    printf 'Build output not found: %s\n' "$app" >&2
    exit 1
fi

version="$(awk -F '=' '/^[[:space:]]*VERSION[[:space:]]*=/ {gsub(/[[:space:]]/, "", $2); print $2; exit}' "$root/GNUmakefile")"
if [[ -z "$version" ]]; then
    printf 'Could not read VERSION from GNUmakefile\n' >&2
    exit 1
fi

if ! gh auth status >/dev/null; then
    printf 'Authenticate with gh before uploading.\n' >&2
    exit 1
fi

if [[ ! -t 0 ]]; then
    printf 'Interactive confirmation required; skipping release upload.\n' >&2
    exit 0
fi

asset_name="KEIRI-Input-v${version}-app.tar.gz"
archive="$(mktemp "${TMPDIR:-/tmp}/KEIRI-Input-${version}.XXXXXX.tar.gz")"
trap 'rm -f -- "$archive"' EXIT
tar -czf "$archive" -C "$root" KEIRI-Input.app

printf 'Release target: %s, tag %s\n' "$repo" "$tag"
printf 'Asset: %s\nSHA-256: ' "$asset_name"
sha256sum "$archive"
read -r -p 'Create/update the draft release upload now? [y/N] ' answer
if [[ ! "$answer" =~ ^[Yy]$ ]]; then
    printf 'Upload cancelled.\n'
    exit 0
fi

release_exists="$(gh release list --repo "$repo" --limit 1000 --json tagName --jq 'any(.[]; .tagName == "KEIRI-Input")')"
if [[ "$release_exists" != "true" ]]; then
    gh release create "$tag" \
        --repo "$repo" \
        --draft \
        --title "$tag" \
        --notes "Build artifacts for KEIRI-Input."
fi

gh release upload "$tag" "$archive#$asset_name" --repo "$repo"
printf 'Uploaded %s to the draft release. Review it on GitHub before publishing.\n' "$asset_name"
