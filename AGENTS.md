# Repo policy for AI agents

For every coding agent; `CLAUDE.md` imports this file. This is a Flux-managed home Kubernetes
repository and **it is public**: never write a secret, token or decrypted value into it.

## Clusters

- `k8s/media` is live (k3s, one node). `k8s/nebula` (Talos) is switched off. `k8s/base` is shared.
- Load the cluster's own `.envrc` before using its tools; the default kubeconfig is not the media
  cluster: `direnv exec k8s/media kubectl get pods -A`.
- Use `kubectl` to read. Changes go through git and Flux, not `kubectl apply`, `kubectl edit` or
  `helm upgrade`. Remove any test pod you create.

## Use app-template for workloads

New workloads use the bjw-s `app-template` HelmRelease, including CronJobs with their
ServiceAccount and RBAC (`k8s/media/apps/media/siloserver/app/updater.yaml`). Don't hand-write
those manifests. Look for an existing example first. If the chart seems to rule something out,
prove it with `helm template` and say so before deviating.

Flux replaces `${VAR}` where a Kustomization has `postBuild` substitution; scripts that need their
own opt out with `kustomize.toolkit.fluxcd.io/substitute: disabled`.

## Secrets

New secrets come from 1Password through an `ExternalSecret` (`onepassword-connect` store). Ask the
user to add the value, naming the vault, item and field. Keep `*.sops.yaml` files encrypted.

## Pushing to main deploys

Flux applies `main` within minutes. Commit and push only when the user asks, and fetch first,
because Renovate pushes there too. Stage files by name; leave unrelated untracked files alone.

Before pushing, render with `kubectl kustomize`, run a server-side dry run, and compare
`helm template` output when a workload must not restart. Afterwards, check that Flux applied the
commit and the workload is healthy. Media apps have viewers, so think before restarting one.

## Renovate keeps this repo up to date

Renovate bumps image tags and digests, charts and workflow actions, and merges many of them
without a pull request. Don't hand-bump a version because it looks stale, and don't "fix" a pin.
If something is out of date, the answer is usually a change in `.forgejo/renovate/`.

- Pin images as `tag@sha256:digest`.
- Silo updates at most weekly, and only when nobody is watching. Don't work around that.

## Commits

- Conventional prefix and scope: `fix(bazarr): mark subcleaner volume as safe for git-sync`.
- Keep the message short: what changed and why, not a walkthrough of the files.

## Keep it terse

- Read narrowly: `grep`, `sed -n` and `git diff --stat` over printing whole files.
- Use quiet flags and show only the output that matters.
- Comments give a reason the code can't show, in one line. They never describe the next lines.
- Don't narrate. Answer the question asked, without preambles or a retelling of the steps.
- Check an assumption before acting on it or stating it.
