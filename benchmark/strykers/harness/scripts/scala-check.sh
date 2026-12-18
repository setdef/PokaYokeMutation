# Runs bench-scala's tests with coverage from the top of the workspace, and lists each statement that no test ran when coverage falls short.
set -euo pipefail
. scripts/common.sh
export SBT_OPTS="$SBT_OPTS -Dsbt.supershell=false -Dsbt.color=false"
cd bench-scala
mise install
mise x -- java -version
mise x -- sbt -batch clean coverage test coverageReport || { helper_ruby "$top/scripts/uncovered.rb" "$top/bench-scala/target/scala-3.9.0/scoverage-report/scoverage.xml"; exit 1; }
