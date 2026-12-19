#!/usr/bin/env bash
# Prints what the probe reports. Usage: summary.sh OUT
set -uo pipefail
out=$1
{
  echo "## Result"
  echo "wall time of pym verify: $(cat "$out/wall-seconds.txt") s ($(awk -v s="$(cat "$out/wall-seconds.txt")" 'BEGIN { printf "%.1f", s / 60 }') min)"
  echo "exit status of pym verify: $(cat "$out/exit-status.txt")"
  echo "nproc: $(nproc)"
  echo "cpu model: $(grep -m1 'model name' /proc/cpuinfo)"
  lscpu | grep -E '^(Model name|Thread|Core|Socket|CPU\(s\)|NUMA node\(s\))' || true
  free -m | head -2
  cat "$out/setting.txt"
  echo "## Red rabbits by status"
  if [ -f "$out/mutation/mutation.json" ]; then
    jq -r '[.files[].mutants[]] | "total: \(length)", "static: \(map(select(.static == true)) | length)", (group_by(.status) | .[] | "\(.[0].status): \(length)")' "$out/mutation/mutation.json"
    jq -r '[.files[].mutants[] | select(.static == true)] | group_by(.status) | .[] | "static \(.[0].status): \(length)"' "$out/mutation/mutation.json"
  else
    echo "no mutation.json"
  fi
  echo "## Miss rate lines of the log"
  grep -i -E 'miss rate|andon' "$out/pym.log" | tail -10
  echo "## End of the log"
  tail -40 "$out/pym.log"
} 2>&1 | tee "$out/summary.txt"
cat "$out/summary.txt" >>"${GITHUB_STEP_SUMMARY:-/dev/null}"
