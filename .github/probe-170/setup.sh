#!/usr/bin/env bash
# Installs the tools, the app's bundle, and the project's bundle. Usage: setup.sh self|rdoculous
# The app's bundle goes in its own folder, so that the gems of the app (ferro-usage_lib 0.10.4) aren't installed
# where the project's bundle (0.10.3) is, which a project's process of this repository would find first.
set -euxo pipefail
PYM=$(cd "$(dirname "$0")/../.." && pwd)
APP_BUNDLE_PATH=${APP_BUNDLE_PATH:-$PYM/../app-bundle}
RDOCULOUS=${RDOCULOUS:-$PYM/../rdoculous}
mise -C "$PYM" install
eval "$(mise -C "$PYM" env -s bash)"
ruby -v
(cd "$PYM/packaging/app" && bundle config set --local path "$APP_BUNDLE_PATH" && bundle install)
case "$1" in
  self) (cd "$PYM" && bundle install) ;;
  rdoculous)
    mise -C "$RDOCULOUS" install
    (cd "$RDOCULOUS" && BUNDLE_FROZEN=true mise exec -- bundle install)
    ;;
esac
