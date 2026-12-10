# frozen_string_literal: true

require "shellwords"
require_relative "scratch_clone"

# What stands in for gh, git, sleep, and the task when the tests run
# .github/scripts/build-cop.sh, each writing down what it was asked, given, and
# read, in the folder +@dir+ of the test.
module BuildCopScriptStandIns
  # The token that the git stand-in lets a push through with.
  TOKEN = "app-token"
  private_constant(:TOKEN)

  # gh as the script asks it: every call written down; a dispatch or a rerun
  # refused when the file gh.fail_dispatch or gh.fail_rerun is there; and the
  # runs it lists are those in gh.live (the ID of the first run that is not
  # cancelled) and gh.any (how many runs there are at all), as the script's two
  # queries ask for; and the issues it lists are the JSON in gh.issues, with an
  # issue create or comment refused when the file gh.fail_issue is there. Each
  # call also writes down its environment in gh.env, the file that holds its
  # login in gh.hosts, and the token of that login after the call's arguments
  # in gh.logins.
  FAKE_GH = <<~SH
    #!/bin/sh
    echo "$@" >>"DIR/gh.log"
    env >>"DIR/gh.env"
    cat "$GH_CONFIG_DIR"/hosts.yml >>"DIR/gh.hosts" 2>/dev/null
    printf '%s => %s\\n' "$*" "$(sed -n 's/.*oauth_token: //p' "$GH_CONFIG_DIR/hosts.yml" 2>/dev/null)" >>"DIR/gh.logins"
    case "$*" in
    *"issue create"* | *"issue comment"*) [ -f "DIR/gh.fail_issue" ] && exit 1 ;;
    *"issue list"*) cat "DIR/gh.issues" 2>/dev/null || echo "[]" ;;
    *"workflow run"*) [ -f "DIR/gh.fail_dispatch" ] && exit 1 ;;
    *"run rerun"*) [ -f "DIR/gh.fail_rerun" ] && { echo "run cannot be rerun" >&2; exit 1; } ;;
    *"run list"*)
      case "$*" in
      *length*) cat "DIR/gh.any" 2>/dev/null ;;
      *) cat "DIR/gh.live" 2>/dev/null ;;
      esac
      ;;
    esac
    exit 0
  SH
  private_constant(:FAKE_GH)

  # git as the script asks it: every call's arguments written down, then the
  # real git (the program that the test found, not one on the PATH) run with
  # them. A push to a URL goes through only when the configuration the script
  # gave that call makes git send the App's token as the password of
  # x-access-token, as GitHub would ask for it; otherwise it fails as GitHub's
  # refusal does. A merge-tree fails as an older git's does, which doesn't know
  # its option --merge-base, when the file git.old is there. The environment of
  # each call is written down in git.env.
  FAKE_GIT = <<~'SH'
    #!/usr/bin/env bash
    printf '%s\n' "$*" >>"DIR/git.log"
    env >>"DIR/git.env"
    real=REAL_GIT
    config=()
    while [ "${1:-}" = -c ]; do
      config+=(-c "$2")
      shift 2
    done
    if [ "${1:-}" = merge-tree ] && [ -f "DIR/git.old" ]; then
      echo "error: unknown option \`merge-base'" >&2
      exit 129
    fi
    if [ "${1:-}" = push ]; then
      for arg in "$@"; do
        case "$arg" in https://*) url=$arg ;; esac
      done
      login=$(printf 'url=%s\n\n' "${url:-}" | GIT_TERMINAL_PROMPT=0 "$real" "${config[@]}" credential fill | awk -F= '/^(username|password)=/ { print substr($0, index($0, "=") + 1) }')
      if [ "$login" != "$(printf 'x-access-token\nTOKEN')" ]; then
        echo "fatal: Authentication failed for '${url:-}'" >&2
        exit 128
      fi
    fi
    exec "$real" "${config[@]}" "$@"
  SH
  private_constant(:FAKE_GIT)

  # sleep without the wait, which writes down how long it was asked for.
  FAKE_SLEEP = <<~SH
    #!/bin/sh
    echo "$@" >>"DIR/sleep.log"
  SH
  private_constant(:FAKE_SLEEP)

  def install_fake_gh
    FileUtils.mkdir_p(File.join(@dir, "bin"))
    File.write(File.join(@dir, "bin", "gh"), in_test_folder(FAKE_GH), perm: 0o755)
    File.write(File.join(@dir, "bin", "sleep"), in_test_folder(FAKE_SLEEP), perm: 0o755)
    fake_git = in_test_folder(FAKE_GIT).gsub("TOKEN", TOKEN).gsub("REAL_GIT") { Shellwords.escape(git_program) }
    File.write(File.join(@dir, "bin", "git"), fake_git, perm: 0o755)
  end

  # A task that keeps the files of commits and reverts that the script gave it
  # in commits.seen and reverts.seen, what it was given on standard input in
  # token.seen, and its environment in task.env, and gives the lines of FIELDS
  # and a reason that is the repository the script gave it.
  FAKE_TASK = <<~'RUBY'
    class BuildCop
      def self.main(commits, reverts)
        File.write("DIR/commits.seen", File.read(commits))
        File.write("DIR/reverts.seen", File.read(reverts))
        File.write("DIR/token.seen", $stdin.read)
        File.write("DIR/task.env", ENV.to_h.map { |name, value| "#{name}=#{value}" }.join("\n"))
        [*FIELDS, "reason=#{ENV['GITHUB_REPOSITORY']}"].map { |line| "#{line}\n" }.join
      end
    end
  RUBY
  private_constant(:FAKE_TASK)

  private def in_test_folder(template)
    template.gsub(/\bDIR\b/, @dir)
  end

  private def task_saying(commit, action)
    fields = { action:, commit:, run: 1 }.map { |name, value| "#{name}=#{value}" }
    in_test_folder(FAKE_TASK).gsub("FIELDS", fields.inspect)
  end
end
