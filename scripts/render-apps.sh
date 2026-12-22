#!/usr/bin/env bash
# Render every Argo CD Application under argocd/apps into plain Kubernetes
# manifests, the way Argo CD would: Helm charts are templated with the values file
# the Application points at, and plain-manifest folders are copied. That gives
# tools that read manifests (Pluto) the objects that really get applied, instead
# of just the Application wrappers in Git.
#
# Usage: scripts/render-apps.sh <output-dir> [kube-version]
#   kube-version   e.g. v1.39.0; passed to `helm template --kube-version` so charts
#                  that branch on the cluster version render as they would then.
#
# Needs helm, yq (mikefarah v4) and jq. A chart that fails to render is skipped and
# listed in <output-dir>/_render-failures.txt; the script itself still exits 0, so
# one flaky chart repo does not hide the results for everything else.
set -uo pipefail

out=${1:?usage: render-apps.sh <output-dir> [kube-version]}
kube_version=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)

mkdir -p "$out"
: >"$out/_render-failures.txt"

kube_args=()
[ -n "$kube_version" ] && kube_args=(--kube-version "$kube_version")

# helm talks to chart repositories on every run, and one slow repository should
# not drop an app from the check: try each render up to three times.
helm_retry() {
  local attempt
  for attempt in 1 2 3; do
    helm "$@" && return 0
    [ "$attempt" -lt 3 ] && sleep 5
  done
  return 1
}

rendered=0
failed=0

for app in "$root"/argocd/apps/*/application.yaml; do
  name=$(yq '.metadata.name' "$app")
  namespace=$(yq '.spec.destination.namespace' "$app")
  # `spec.sources` (multi-source) or `spec.source` (single), as a list either way.
  count=$(yq '(.spec.sources // [.spec.source]) | length' "$app")

  for ((i = 0; i < count; i++)); do
    src=$(yq -o=json -I=0 "(.spec.sources // [.spec.source])[$i]" "$app")
    chart=$(jq -r '.chart // empty' <<<"$src")
    path=$(jq -r '.path // empty' <<<"$src")
    dest="$out/$name-$i.yaml"

    if [ -n "$chart" ]; then
      repo=$(jq -r '.repoURL' <<<"$src")
      version=$(jq -r '.targetRevision' <<<"$src")
      release=$(jq -r '.helm.releaseName // empty' <<<"$src")
      release=${release:-$name}

      values_args=()
      while read -r vf; do
        # "$values/argocd/apps/x/values.yaml" -> <repo root>/argocd/apps/x/values.yaml
        [ -n "$vf" ] && values_args+=(-f "$root/${vf#\$values/}")
      done < <(jq -r '.helm.valueFiles[]?' <<<"$src")

      case $repo in
        http://* | https://*) chart_ref=("$chart" --repo "$repo") ;;
        *) chart_ref=("oci://$repo/$chart") ;; # Argo CD writes OCI repos without the scheme
      esac

      if helm_retry template "$release" "${chart_ref[@]}" --version "$version" \
        --namespace "$namespace" --include-crds "${kube_args[@]}" \
        "${values_args[@]}" >"$dest" 2>"$dest.err"; then
        rendered=$((rendered + 1))
      else
        failed=$((failed + 1))
        echo "$name: chart $chart $version: $(head -c 300 "$dest.err" | tr '\n' ' ')" >>"$out/_render-failures.txt"
        rm -f "$dest"
      fi
      rm -f "$dest.err"

    elif [ -n "$path" ] && ! [[ $(jq -r '.repoURL' <<<"$src") == */atanus-homelab* ]]; then
      # A chart that lives in someone else's git repository (e.g. renovate).
      repo=$(jq -r '.repoURL' <<<"$src")
      rev=$(jq -r '.targetRevision' <<<"$src")
      release=$(jq -r '.helm.releaseName // empty' <<<"$src")
      release=${release:-$name}
      clone=$(mktemp -d)

      values_args=()
      while read -r vf; do
        [ -n "$vf" ] && values_args+=(-f "$root/${vf#\$values/}")
      done < <(jq -r '.helm.valueFiles[]?' <<<"$src")

      if git clone --quiet --depth 1 --branch "$rev" "$repo" "$clone" 2>"$dest.err" &&
        { helm dependency build "$clone/$path" >/dev/null 2>&1 || true; } &&
        helm_retry template "$release" "$clone/$path" --namespace "$namespace" \
          --include-crds "${kube_args[@]}" "${values_args[@]}" >"$dest" 2>>"$dest.err"; then
        rendered=$((rendered + 1))
      else
        failed=$((failed + 1))
        echo "$name: git chart $repo $path@$rev: $(head -c 300 "$dest.err" | tr '\n' ' ')" >>"$out/_render-failures.txt"
        rm -f "$dest"
      fi
      rm -rf "$clone" "$dest.err"

    elif [ -n "$path" ]; then
      # A folder of plain manifests, minus the Application itself and any values
      # file. Non-Kubernetes YAML in the folder (app config files) is dropped.
      : >"$dest"
      while IFS= read -r -d '' f; do
        yq 'select(has("apiVersion") and has("kind"))' "$f" >>"$dest" 2>/dev/null && echo '---' >>"$dest"
      done < <(find "$root/$path" -maxdepth 1 -type f \( -name '*.yaml' -o -name '*.yml' \) \
        ! -name application.yaml ! -name values.yaml -print0 | sort -z)
      rendered=$((rendered + 1))
    fi
    # A source with only `ref:` (the values reference) renders nothing.
  done
done

echo "Rendered $rendered sources into $out ($failed failed)"
if [ "$failed" -gt 0 ]; then
  echo "Failed to render:"
  sed 's/^/  - /' "$out/_render-failures.txt"
fi
exit 0
