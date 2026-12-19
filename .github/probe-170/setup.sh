#!/usr/bin/env bash
# Installs the tools, the app's bundle, and the project's bundle. Usage: setup.sh self|rdoculous
set -euxo pipefail
PYM=$(cd "$(dirname "$0")/../.." && pwd)
mise -C "$PYM" install
eval "$(mise -C "$PYM" env -s bash)"
ruby -v
(cd "$PYM/packaging/app" && bundle install)
case "$1" in
  self) (cd "$PYM" && bundle install) ;;
  rdoculous)
    mise -C "$PYM/../rdoculous" install
    (cd "$PYM/../rdoculous" && BUNDLE_FROZEN=true mise exec -- bundle install)
    ;;
esac
