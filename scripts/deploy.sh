#!/usr/bin/env bash
set -euo pipefail

root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)
remote=${DEVOPS_REMOTE:-devops}
target=/var/www/devops-site/
ca=${DEVOPS_CA:-"$HOME/devops.crt"}
site_url=https://devops.local/
options=(-av --delete --chmod=D755,F644)

case "${1:-}" in
    '') ;;
    --dry-run) options+=(--dry-run) ;;
    *) printf 'Использование: %s [--dry-run]\n' "$0" >&2; exit 1 ;;
esac
[[ $# -le 1 ]] || exit 1
[[ -f "$root/site/index.html" ]] || { echo 'Нет site/index.html' >&2; exit 1; }
[[ -z $(git -C "$root" status --porcelain) ]] || { echo 'Незафиксированные изменения' >&2; exit 1; }

rsync "${options[@]}" -e 'ssh -o BatchMode=yes -o ConnectTimeout=5' -- "$root/site/" "$remote:$target" || exit 1
[[ ${1:-} == --dry-run ]] && exit 0
curl_args=(-fsS --noproxy '*' --max-time 10 --cacert "$ca")
if [[ -n ${DEVOPS_RESOLVE:-} ]]; then
    curl_args+=(--resolve "devops.local:443:$DEVOPS_RESOLVE")
fi
curl "${curl_args[@]}" -o /dev/null "$site_url" || exit 1
printf 'Развёрнут коммит %s\n' "$(git -C "$root" rev-parse --short HEAD)"
