# measure.sh TOOL SIZE CONFIG REP: runs one tool once on one port and keeps its output, memory, and report in results/.
# TOOL: strykerjs, strykernet, stryker4s, pym. SIZE: x1 or x2. CONFIG: static (static mutants run) or ignore-static.
set -uo pipefail
. scripts/common.sh
tool=$1 size=$2 config=$3 rep=$4
suffix=""; [ "$size" = x2 ] && suffix="-x2"
name="$tool-$size-$config-r$rep"
out="$top/results/$name"; rm -rf "$out"; mkdir -p "$out"
case "$tool" in
  strykerjs) dir="$top/bench-ts$suffix"; rm -rf "$dir/reports" "$dir/.stryker-tmp"
    envfile=bench-ts$suffix; cmd=(npx stryker run); [ "$config" = ignore-static ] && cmd+=(--ignoreStatic) ;;
  strykernet) dir="$top/bench-cs$suffix/test/Logsum.Tests"; rm -rf "$dir/StrykerOutput"
    envfile=bench-cs$suffix; cmd=(dotnet stryker) ;;
  stryker4s) dir="$top/bench-scala$suffix"; rm -rf "$dir"/target/stryker4s-report*
    envfile=bench-scala$suffix; cmd=(sbt -batch stryker) ;;
  pym) dir="$pym_root/packaging/app"; project="$top/bench-rb$suffix"; rm -rf "$project/reports"
    ruby_path="$(project_ruby)/bin/ruby"
    envfile=pym; cmd=(env COVERAGE=off PYM_PROJECT_RUBY="$ruby_path" PYM_PROJECT_RUBY_VERSION="$("$ruby_path" -e 'print RUBY_VERSION')"
         PYM_PROJECT_SEARCH_PATH="$(dirname "$ruby_path"):/usr/local/bin:/usr/bin:/bin"
         bundle exec ruby "$top/scripts/pym.rb" "$project" verify); [ "$config" = ignore-static ] && cmd+=(--ignore-static) ;;
esac
mkfifo "$out/.o" "$out/.e"
helper_ruby "$top/scripts/stamp.rb" "$out/stdout.txt" "$out/stdout.stamped" < "$out/.o" & so=$!
helper_ruby "$top/scripts/stamp.rb" "$out/stderr.txt" "$out/stderr.stamped" < "$out/.e" & se=$!
cd "$dir"
load_start="$(cat /proc/loadavg)"
start=$(date +%s.%N)
( . "$top/results/env/$envfile.sh"; . "$top/scripts/common.sh"; exec "${cmd[@]}" ) > "$out/.o" 2> "$out/.e" < /dev/null & pid=$!
helper_ruby "$top/scripts/sampler.rb" $pid "$out" & sp=$!
wait $pid; status=$?
end=$(date +%s.%N)
load_end="$(cat /proc/loadavg)"
wait $sp $so $se
rm -f "$out/.o" "$out/.e"
printf '{"tool":"%s","size":"%s","config":"%s","rep":%s,"start":%s,"end":%s,"exit":%s,"command":"%s","dir":"%s","loadavg_start":"%s","loadavg_end":"%s"}\n' \
  "$tool" "$size" "$config" "$rep" "$start" "$end" "$status" "${cmd[*]}" "$dir" "$load_start" "$load_end" > "$out/meta.json"
case "$tool" in
  strykerjs) cp "$dir/reports/mutation/mutation.json" "$out/report.json" ;;
  strykernet) cp "$(find "$dir/StrykerOutput" -name mutation-report.json | head -1)" "$out/report.json" ;;
  stryker4s) cp "$(find "$dir/target" -path '*stryker4s-report*' -name report.json | head -1)" "$out/report.json" ;;
  pym) cp "$project/reports/mutation/mutation.json" "$out/report.json" ;;
esac
echo "$name exit=$status wall=$(awk "BEGIN{print $end - $start}")"
