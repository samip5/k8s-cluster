# Helpers for pull request jobs. Needs FORGEJO_TOKEN, PR_NUMBER and FLATE_BASE.

api() {
  local method=$1 path=$2; shift 2
  curl -fsS --retry 3 -X "${method}" -H "Authorization: token ${FORGEJO_TOKEN}" \
    -H "Content-Type: application/json" "${GITHUB_API_URL}/repos/${GITHUB_REPOSITORY}/${path}" "$@"
}

# Only directories with a Flux entrypoint (<cluster>/flux) can be rendered
changed_clusters() {
  git diff --name-only "${FLATE_BASE}" HEAD -- k8s ':!k8s/base' | cut -d/ -f1,2 | sort -u \
    | while read -r dir; do if [[ -d "${dir}/flux" ]]; then echo "${dir}"; fi; done
}

# upsert_comment <marker> <file>: keep one comment per marker
upsert_comment() {
  local marker="<!-- $1 -->" id body
  body=$(jq -Rs --arg m "${marker}" '{body: ($m + "\n" + .)}' < "$2")
  id=$(api GET "issues/${PR_NUMBER}/comments" | jq -r --arg m "${marker}" '[.[] | select(.body | startswith($m)) | .id][0] // empty')
  if [[ -n "${id}" ]]; then
    api PATCH "issues/comments/${id}" -d @- <<< "${body}" > /dev/null
  else
    api POST "issues/${PR_NUMBER}/comments" -d @- <<< "${body}" > /dev/null
  fi
}
