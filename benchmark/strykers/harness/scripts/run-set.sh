# run-set.sh [--setup] NAME...: runs measure.sh for each NAME, written TOOL:SIZE:CONFIG:REP.
set -uo pipefail
if [ "${1:-}" = --setup ]; then shift; mkdir -p results; bash scripts/setup.sh > results/setup.log 2>&1 || { cat results/setup.log; exit 1; }; tail -20 results/setup.log; fi
mkdir -p results
# The computer's load average through the measured runs, every 5 seconds.
( while :; do printf '%s\t%s\n' "$(date +%s.%N)" "$(cat /proc/loadavg)"; sleep 5; done ) > results/loadavg.tsv & loadavg=$!
for spec in "$@"; do IFS=: read -r tool size config rep <<< "$spec"; bash scripts/measure.sh "$tool" "$size" "$config" "$rep"; done
kill $loadavg
