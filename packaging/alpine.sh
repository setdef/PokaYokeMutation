#!/bin/sh
# Builds the platform gem for musl Linux on this computer's processor, and
# checks it, in Alpine containers, since Fledge builds a musl app only on a
# musl Linux. Run it in the repository's folder, with Docker or Podman, as
# `sh packaging/alpine.sh`, or as `sh packaging/alpine.sh unchecked` to build
# the gem without checking it. It leaves the gem in tmp/app/gem, as gem.rb
# does.
#
# It starts two containers, each with the repository's folder mounted, and
# runs itself in each with a step's name:
#
#   build   in Ruby 4.1's Alpine image, whose Ruby runs Fledge: build.rb,
#           then gem.rb
#   check   in Ruby 4.0's Alpine image, the oldest Ruby the project
#           supports: check.rb
#
# The images are Docker's official Ruby images for Alpine 3.24, pinned by the
# digest of each tag's index of platforms. The build compiles ferro-kdl and
# ferro-usage_lib from their source gems for the app's Ruby, with Alpine's
# Rust and the libclang that bindgen reads Ruby's headers with, and Fledge
# packs the app with GNU tar, whose options BusyBox's tar lacks. Each package
# is pinned to its upstream version as Alpine 3.24 served it, as
# NAME~VERSION, which any rebuild of that version satisfies; an Alpine branch
# keeps only each package's newest build, so a new upstream version stops the
# build until the pin moves.
set -eu

build_image=docker.io/library/ruby:4.1.0-preview1-alpine3.24@sha256:95302085717d6a6fecba2c9e93e990167277b4b5ce4519b5fe7bd28436092fbb
check_image=docker.io/library/ruby:4.0.10-alpine3.24@sha256:9d3416708d4f434a62bf265a865deab75d376cc1d260c71651c9fb8708dbb2e7

case "${1:-}" in
  ""|unchecked)
    engine=$(command -v docker || command -v podman) || {
      echo "alpine.sh: neither docker nor podman is on the PATH" >&2
      exit 1
    }
    "$engine" run --rm -v "$PWD:/pym" -w /pym -e BUNDLE_FROZEN "$build_image" sh packaging/alpine.sh build
    [ "${1:-}" = unchecked ] ||
      "$engine" run --rm -v "$PWD:/pym" -w /pym "$check_image" sh packaging/alpine.sh check
    ;;
  build)
    apk add --no-cache build-base~0.5 binutils~2.45.1 tar~1.35 git~2.54.1 rust~1.96.1 cargo~1.96.1 \
      clang22-libclang~22.1.3 clang22-headers~22.1.3
    # The bundle goes outside the repository's folder, which the host shares.
    export BUNDLE_PATH=/tmp/bundle
    (cd packaging && bundle install && bundle exec ruby build.rb)
    ruby packaging/gem.rb
    ;;
  check)
    ruby packaging/check.rb
    ;;
  *)
    echo "alpine.sh: no step is named $1" >&2
    exit 2
    ;;
esac
