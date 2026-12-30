#!/usr/bin/env bash
# Check that images new in this pull request exist, and comment their known vulnerabilities.
set -euo pipefail
source "$(dirname "$0")/pr.sh"

tmp=$(mktemp -d)
for dir in $(changed_clusters); do
  # Render failures are reported by Flux Diff
  flate diff images --path "${dir}/flux" --no-progress >> "${tmp}/images" || echo "could not render everything in ${dir}, see Flux Diff"
done
touch "${tmp}/images"
mapfile -t images < <(grep -v '^\s*$' "${tmp}/images" | sort -u)
if [[ ${#images[@]} -eq 0 ]]; then echo "No new images"; exit 0; fi

failed=0
printf '### New images\n\n| Image | Critical | High |\n|---|---|---|\n' > "${tmp}/comment.md"
for image in "${images[@]}"; do
  if ! crane manifest "${image}" > /dev/null; then
    echo "| \`${image}\` | not found | |" >> "${tmp}/comment.md"
    failed=1
    continue
  fi
  if trivy image --quiet --image-src remote --scanners vuln --severity CRITICAL,HIGH --timeout 10m \
    --format json --output "${tmp}/scan.json" "${image}"; then
    trivy convert --quiet --format table "${tmp}/scan.json"
    jq -r --arg i "${image}" '[.Results[]?.Vulnerabilities[]?.Severity]
      | "| `\($i)` | \(map(select(. == "CRITICAL")) | length) | \(map(select(. == "HIGH")) | length) |"' "${tmp}/scan.json" >> "${tmp}/comment.md"
  else
    echo "| \`${image}\` | scan failed | |" >> "${tmp}/comment.md"
  fi
done
upsert_comment images "${tmp}/comment.md"
exit "${failed}"
