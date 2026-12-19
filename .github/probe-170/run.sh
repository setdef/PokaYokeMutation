#!/usr/bin/env bash
# Runs `pym verify` from this repository's source on a project. Usage: run.sh PROJECT PROJECT_RUBY OUT [pym verify flags...]
set -uo pipefail
PYM=$(cd "$(dirname "$0")/../.." && pwd)
project=$1 project_ruby=$2 out=$3
shift 3
mkdir -p "$out"
version=$("$project_ruby" -e 'print RUBY_VERSION')
eval "$(mise -C "$PYM" env -s bash)"
cd "$PYM/packaging/app" || exit 2
{
  echo "pym commit: $(git -C "$PYM" rev-parse HEAD)"
  echo "app ruby: $(ruby -v)"
  echo "project ruby: $("$project_ruby" -v)"
  echo "arguments: verify $*"
} | tee "$out/setting.txt"
start=$(date +%s)
env PYM_PROJECT_RUBY="$project_ruby" PYM_PROJECT_RUBY_VERSION="$version" \
  PYM_PROJECT_SEARCH_PATH="$(dirname "$project_ruby"):/usr/local/bin:/usr/bin:/bin" \
  bundle exec ruby "$PYM/benchmark/strykers/harness/scripts/pym.rb" "$project" verify "$@" 2>&1 | tee "$out/pym.log"
status=${PIPESTATUS[0]}
end=$(date +%s)
echo "$status" >"$out/exit-status.txt"
echo "$((end - start))" >"$out/wall-seconds.txt"
cp -R "$project/reports/mutation" "$out/mutation" 2>/dev/null || echo "no reports/mutation in $project"
echo "pym exited with $status after $((end - start)) s"
exit 0
