# Runs each port's tests with coverage: check-ports.sh PORT... (such as bench-ts bench-rb-x2)
set -uo pipefail
top="$PWD"
export MISE_TRUSTED_CONFIG_PATHS="$top"
export SBT_OPTS="${SBT_OPTS:-} -Dsbt.server.autostart=false -Dsbt.supershell=false -Dsbt.color=false"
for port in "$@"; do
  cd "$top/$port"
  echo "=== $port"
  case "$port" in
    bench-ts*) mise install -q && mise x -- npm ci --no-audit --no-fund >/dev/null && mise x -- npx vitest run --coverage 2>&1 | tail -40 ;;
    bench-rb*) mise install -q && mise x -- bundle install --quiet && mise x -- bundle exec rake test 2>&1 | tail -15 ;;
    bench-cs*) mise install -q && mise x -- dotnet tool restore >/dev/null && mise x -- dotnet test /p:CollectCoverage=true 2>&1 | tail -30 ;;
    bench-scala*) mise install -q && mise x -- sbt -batch clean coverage test coverageReport 2>&1 | grep -E "Total number|Tests:|coverage\.|error" ;;
  esac
  echo "=== $port exit ${PIPESTATUS[0]}"
done
