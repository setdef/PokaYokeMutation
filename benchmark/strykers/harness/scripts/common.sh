# Sourced by setup.sh and measure.sh, from the top of the workspace (benchmark/strykers/harness). measure.sh sources it
# again after it changes folder, so it keeps a top that is already set.
top="${top:-$PWD}"
# The repository's root, where pym's source, its mise.toml, and its Fledge app are.
pym_root="$(cd "$top/../../.." && pwd)"
export MISE_TRUSTED_CONFIG_PATHS="$top:$pym_root"
# No build server outlives a run of Stryker.NET.
export MSBUILDDISABLENODEREUSE=1 DOTNET_CLI_USE_MSBUILD_SERVER=0 UseSharedCompilation=false
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
# sbt's server would outlive a run.
export SBT_OPTS="${SBT_OPTS:-} -Dsbt.server.autostart=false"
project_ruby() { mise -C "$top/bench-rb" where ruby; }
# Runs a script of this harness on the Ruby of the repository's mise.toml. The command starts in the repository's
# folder, so give it absolute paths.
helper_ruby() { mise -C "$pym_root" exec -- ruby "$@"; }
