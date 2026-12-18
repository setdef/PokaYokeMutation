# Installs every port's dependencies and builds pym's app bundle, so that no measured run downloads anything.
set -euo pipefail
. scripts/common.sh
nproc; grep -m1 "model name" /proc/cpuinfo; free -m | head -2; uname -r
# The Ruby that the helper scripts run on, and the doubled ports, which are generated from the single-size ones.
(cd "$pym_root" && mise install -q)
helper_ruby "$top/scripts/make_x2.rb" "$top"
for d in bench-ts bench-ts-x2; do (cd $d && mise install -q && mise x -- npm ci --no-audit --no-fund >/dev/null && mise x -- npx stryker --version); done
for d in bench-cs bench-cs-x2; do (cd $d && mise install -q && mise x -- dotnet tool restore >/dev/null && mise x -- dotnet build -v q -nologo >/dev/null && mise x -- dotnet --version && mise x -- dotnet stryker --version 2>/dev/null | tail -1 || true); done
for d in bench-scala bench-scala-x2; do (cd $d && mise install -q && mise x -- sbt -batch -Dsbt.color=false update Test/compile >/dev/null && mise x -- java -version 2>&1 | head -1); done
for d in bench-rb bench-rb-x2; do (cd $d && mise install -q && mise x -- bundle install --quiet && mise x -- ruby -v); done
(cd "$pym_root/packaging" && mise install -q)
(cd "$pym_root/packaging/app" && mise x -- bundle install --quiet && mise x -- ruby -v && mise x -- bundle exec ruby "$top/scripts/pym.rb" "$top/bench-rb" --version)
echo "project ruby: $(project_ruby)"
# Each measured command runs in the environment that mise gives its folder, resolved here, so no measured run starts mise.
mkdir -p "$top/results/env"
for d in bench-ts bench-ts-x2 bench-cs bench-cs-x2 bench-scala bench-scala-x2; do
  (cd "$top/$d" && mise env -s bash > "$top/results/env/$d.sh")
done
(cd "$pym_root/packaging/app" && mise env -s bash > "$top/results/env/pym.sh")
