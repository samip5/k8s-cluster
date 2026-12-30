#!/usr/bin/env bash
# Comment the rendered diff of each changed cluster on the pull request.
set -euo pipefail
source "$(dirname "$0")/pr.sh"

tmp=$(mktemp -d)
failed=0
for dir in $(changed_clusters); do
  # flate exits 1 on render failures (on either side) but still prints the diff it could produce
  status=0
  flate diff all --path "${dir}/flux" --output github --no-progress > "${tmp}/diff" 2> "${tmp}/err" || status=$?
  echo "=== ${dir}"; cat "${tmp}/diff"; cat "${tmp}/err" >&2

  {
    echo "### Flux diff: \`${dir}\`"
    if [[ -s "${tmp}/diff" ]]; then
      echo '```diff'
      head -c 60000 "${tmp}/diff"
      if [[ $(wc -c < "${tmp}/diff") -gt 60000 ]]; then printf '\n... truncated, see the job log for the full diff\n'; fi
      echo '```'
    else
      echo "No changes to rendered resources."
    fi
    if [[ "${status}" != 0 ]]; then
      printf '\n> [!CAUTION]\n> flate failed to render some resources (on this PR or on the base branch):\n\n```\n'
      head -c 4000 "${tmp}/err"
      echo '```'
    fi
  } > "${tmp}/comment.md"
  upsert_comment "flux-diff:${dir}" "${tmp}/comment.md"

  # Gate only on the PR side: errors already on the base branch must not block a PR fixing them
  flate test all --path "${dir}/flux" --no-progress || failed=1
done
exit "${failed}"
