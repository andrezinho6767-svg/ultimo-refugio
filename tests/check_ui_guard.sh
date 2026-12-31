#!/usr/bin/env bash
# Guarda de integração: 0 deleções e 0 mudanças em scenes/ ou ui/.
set -euo pipefail
BASE_REF="${1:-origin/cursor/integracao-lobby-forja-economia-e6e7}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "UI-GUARD base=${BASE_REF} head=$(git rev-parse --abbrev-ref HEAD)"
echo "=== git diff --name-status ${BASE_REF}...HEAD ==="
git diff --name-status "${BASE_REF}...HEAD"

DEL_COUNT="$(git diff --name-status "${BASE_REF}...HEAD" | awk '$1=="D"{c++} END{print c+0}')"
UI_COUNT="$(git diff --name-status "${BASE_REF}...HEAD" -- scenes ui | awk 'NF{c++} END{print c+0}')"

echo "DELETIONS=${DEL_COUNT}"
echo "SCENES_UI_CHANGES=${UI_COUNT}"

if [[ "${DEL_COUNT}" -ne 0 ]]; then
	echo "FAIL: há deleções"
	exit 1
fi
if [[ "${UI_COUNT}" -ne 0 ]]; then
	echo "FAIL: há mudanças em scenes/ ou ui/"
	exit 1
fi
echo "PASS: 0 deleções, 0 mudanças em scenes/ e ui/"
