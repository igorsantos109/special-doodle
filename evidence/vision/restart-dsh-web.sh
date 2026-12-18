#!/bin/bash
set -uo pipefail
OUT="/home/igor/ia-sh/pc-sala-agent/evidence/vision/dsh-web-restart-status.txt"
{
  printf 'Restart requested: %s\n' "$(date --iso-8601=seconds)"
  if ! systemctl --user restart deepseek-harness.service; then
    printf 'RESULT: FAILED — systemctl restart returned an error\n'
    exit 1
  fi
  ready=0
  for _ in $(seq 1 60); do
    state=$(systemctl --user is-active deepseek-harness.service 2>/dev/null || true)
    http=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 3 http://127.0.0.1:3080/ 2>/dev/null || true)
    if [ "$state" = "active" ] && { [ "$http" = "200" ] || [ "$http" = "401" ]; }; then
      ready=1
      break
    fi
    sleep 1
  done
  printf 'Service state: %s\nGUI HTTP status: %s\n' "$state" "$http"
  if [ "$ready" -eq 1 ]; then
    printf 'RESULT: OK — DSH web restarted and is listening\n'
  else
    printf 'RESULT: FAILED — DSH web did not become ready\n'
    exit 1
  fi
  printf 'Verified: %s\n' "$(date --iso-8601=seconds)"
} >"$OUT" 2>&1
