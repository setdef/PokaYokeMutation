#!/usr/bin/env bash
# build-cop.yml's one step, described at the top of that file. Asks
# tasks/build_cop.rb what to do next about the oldest red run of fast.yml, or
# else of ci.yml, on trunk after its newest green one that is not settled (see
# build-cop.yml), and does it:
#
#   none    nothing is red: deletes the bisect/* branches left over
#   wait    a run it needs has not finished
#   bisect  pushes the commit to bisect/SHA, which starts ci.yml there when
#           the commit's ci.yml runs on pushes to bisect/**, and starts it
#           by hand, once, when it does not and can be started
#   rerun   runs the failed jobs of the run that blames a commit again
#   revert  reverts the commit on trunk, with the later commits its revert
#           conflicts with, in one push, which starts ci.yml on trunk; when no
#           set of reverts applies cleanly, opens an issue labeled bug that
#           names the red run, the commit, and why (or comments on the one
#           it opened for that run), and fails the run
#   stuck   says why, for a person
#   unjudgeable
#           a red run that only a job fails which no trial can judge, and
#           that failed again: opens an issue labeled bug that names the red
#           run and why, and reverts nothing (or comments on the one it
#           opened for that run)
#
# BUILD_COP_DRY_RUN=true says what it would do and does nothing. The two
# tokens come on standard input, one to a line: the run's token, which the
# task and gh use, then the token of the GitHub App that may push workflow
# files, which every push uses, and which is empty for a dry run. The run's
# token may not push a workflow file, and GitHub refuses a push of a commit
# whose tree holds one that no branch holds with "refusing to allow a GitHub
# App to create or update workflow". The checkout keeps no credentials.
#
# No process gets a token in its environment or arguments, which the system
# shows to every user and every child process inherits. The task reads the
# run's token from its standard input. gh reads it from the file hosts.yml in
# its configuration folder, and git reads the App's token from a file that
# a credential helper prints, so neither file is in any process's arguments.
# Both files are private to the user, and are deleted when the script ends.
set -euo pipefail

IFS= read -r run_token || true
IFS= read -r push_token || true
dry=${BUILD_COP_DRY_RUN:-false}
output=${GITHUB_OUTPUT:-/dev/null}
summary=${GITHUB_STEP_SUMMARY:-/dev/null}
server=${GITHUB_SERVER_URL:-https://github.com}
repository=${GITHUB_REPOSITORY:-setdef/PokaYokeMutation}
# The task reads the same repository from the environment.
export GITHUB_REPOSITORY=$repository
bot=(-c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com")

# Whether the commit +$1+ undoes the commit +$2+, which only git can say: a
# commit that has the line "This reverts commit $2" may be a note, or a revert
# that a person changed. A revert is git's merge of the parent of +$2+ into the
# parent of +$1+, with +$2+ as the merge's base, so a commit undoes +$2+ when
# its tree is that merge's. A merge that conflicts, or a commit git cannot
# find or that has no parent, undoes nothing. The option --merge-base of
# merge-tree needs git 2.40, and git 2.39 and before answer it with the usage
# status 129, which would make every revert look like no revert, so the run
# stops.
undoes() {
  local merged status=0
  merged=$(git merge-tree --write-tree "--merge-base=$2" "$1^" "$2^" 2>/dev/null) || status=$?
  if [ "$status" = 129 ]; then
    echo "::error::The build cop needs git 2.40 or later: this runner's git does not know git merge-tree --merge-base." >&2
    exit 1
  fi
  [ "$status" = 0 ] && [ "${merged%%$'\n'*}" = "$(git rev-parse --verify --quiet "$1^{tree}")" ]
}

mkdir -p tmp
git fetch --quiet origin trunk
git rev-list --first-parent --max-count=300 FETCH_HEAD >tmp/build-cop-commits.txt
# The commits that say they revert one, as "REVERT REVERTED" lines.
git log --first-parent --max-count=300 --format=%H --grep='^This reverts commit [0-9a-f]\{40\}' FETCH_HEAD |
  while read -r revert; do
    git log -1 --format=%B "$revert" | sed -n "s/^This reverts commit \([0-9a-f]\{40\}\).*/$revert \1/p"
  done >tmp/build-cop-claims.txt
# The commits that undo one they say they revert: a red run stops blocking the
# cop once a commit it covers has been reverted.
while read -r revert reverted; do
  if undoes "$revert" "$reverted"; then
    echo "$revert $reverted"
  fi
done <tmp/build-cop-claims.txt >tmp/build-cop-reverts.txt
ruby -r ./tasks/build_cop -e 'print(BuildCop.main(ARGV.fetch(0), ARGV.fetch(1)))' tmp/build-cop-commits.txt tmp/build-cop-reverts.txt \
  <<<"$run_token" >tmp/build-cop.txt
cat tmp/build-cop.txt >>"$output"
field() { sed -n "s/^$1=//p" tmp/build-cop.txt; }
action=$(field action)
commit=$(field commit)
run=$(field run)
reason=$(field reason)
red_run=$server/$repository/actions/runs/$run
echo "${action}${commit:+ $commit}: $reason" | tee -a "$summary"
if [ "$dry" = true ]; then
  echo "Dry run: did nothing."
  exit 0
fi

# Where gh reads its login, and where git's credential helper reads the App's
# token. Both files are made with a mode that only this user can read, by
# printf, a built-in of the shell, so no token is in any process's arguments,
# where "https://x-access-token:TOKEN@..." would put it.
export GH_CONFIG_DIR=$PWD/tmp/gh
credentials=$PWD/tmp/build-cop-push-token
trap 'rm -rf "$GH_CONFIG_DIR" "$credentials"' EXIT
(
  umask 077
  mkdir -p "$GH_CONFIG_DIR"
  printf 'github.com:\n    user: "github-actions[bot]"\n    oauth_token: %s\n    git_protocol: https\n' "$run_token" >"$GH_CONFIG_DIR/hosts.yml"
  printf '%s\n' "$push_token" >"$credentials"
)

# Answers git's request for a login with the App's token, which the file
# $credentials holds.
credential_helper="!f() { if [ \"\$1\" = get ]; then printf 'username=x-access-token\\npassword='; cat '$credentials'; fi; }; f"

# Pushes to the repository with the App's token. The empty credential.helper
# first leaves out any helper that the runner configures, so that the token is
# the only login git can send.
push() {
  if [ -z "$push_token" ]; then
    echo "The App token, the second line of standard input, is empty." >&2
    exit 1
  fi
  GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c "credential.helper=$credential_helper" \
    push --quiet "https://${server#https://}/$repository" "$@"
}

# The newest commit at or before +$1+ that reverts +$2+, if there is one. Not
# a pipe into a reader that leaves early: with pipefail, git log would die of
# SIGPIPE, and the test would then say "not reverted".
reverted_on() {
  local each
  for each in $(git log --format=%H --grep="^This reverts commit $2" "$1"); do
    if undoes "$each" "$2"; then
      echo "$each"
      return
    fi
  done
}

# Whether the ci.yml on standard input runs on a push to a bisect branch: an
# older commit's does not. A file that is not YAML does not.
runs_on_bisect_push() {
  ruby -ryaml -e '
    on = begin
      YAML.safe_load($stdin.read, aliases: true)
    rescue Psych::Exception
      nil
    end
    on = on.is_a?(Hash) ? on.fetch(true) { on["on"] } : nil
    push = on.is_a?(Hash) ? on["push"] : nil
    exit(push.is_a?(Hash) && Array(push["branches"]).include?("bisect/**"))
  '
}

# Deletes every bisect/* branch, which only this script writes.
clean() {
  git ls-remote --heads origin 'bisect/*' | while read -r _ ref; do
    push --delete "${ref#refs/heads/}"
  done
}

# Whether the commit +$1+ is a revert, the cop's or a person's. A revert of a
# revert would undo its work: a person decides those.
is_revert() {
  case "$(git log -1 --format=%s "$1")" in
  "revert: "* | "revert("* | "revert!"* | "Revert \""*) return 0 ;;
  *) return 1 ;;
  esac
}

# Whether the commit +$1+ is a merge commit. Git reverts one only when told
# which of its parents to keep, which the cop can't know.
is_merge() {
  local parents
  read -ra parents < <(git rev-list --parents --max-count=1 "$1")
  [ "${#parents[@]}" -gt 2 ]
}

# Reverts $commit on FETCH_HEAD, with the later commits on trunk that its
# revert conflicts with, such as one that changed a file it created. The set
# to revert, $included, starts with $commit and grows only as far as it must:
# while a revert of the set conflicts, it takes in the newest later commit
# that changed a file of the conflict. It never takes in a revert or a merge
# commit, and fails the cop's run when it would need one, or when git cannot revert a commit at
# all, after it tells people (see give_up). Leaves HEAD at the last revert, and in $reverted a line for each.
revert_cleanly() {
  included=" $commit "
  : >tmp/build-cop-because.txt
  while true; do
    revert_included
    [ -z "$failed" ] && return
    if [ -z "$conflicts" ]; then
      give_up "git cannot revert $failed"
    fi
    files=${conflicts//$'\n'/, }
    next=$(newest_changing)
    if [ -z "$next" ]; then
      give_up "the revert of $failed conflicts on $files, which no later commit changed"
    fi
    if is_merge "$next"; then
      give_up "the revert of $failed conflicts on $files with $next, which is a merge commit, a person's to revert"
    fi
    if is_revert "$next"; then
      give_up "the revert of $failed conflicts on $files with $next, which is a person's to revert"
    fi
    included="$included$next "
    echo "$next the revert of $failed conflicts with it on $files" >>tmp/build-cop-because.txt
  done
}

# Tells a person what a run's notice doesn't, since the notice goes to the
# account that started the run, which reaches nobody: opens an issue labeled
# bug with the title +$1+ and the body +$2+, and assigns and mentions nobody.
# When an open issue that the cop opened names the red run, $red_run, already,
# it comments +$3+ there instead, so that a cop that runs every half hour
# opens one issue for a red run. When GitHub refuses either, it warns.
tell_a_person() {
  issue=$(gh issue list --state open --label bug --author app/github-actions --limit 100 --json number,body |
    ruby -rjson -e 'puts JSON.parse($stdin.read).find { |issue| issue["body"].match?(%r{#{Regexp.escape(ARGV[0])}(?!\d)}) }&.fetch("number")' "$red_run" || true)
  if [ -n "$issue" ]; then
    gh issue comment "$issue" --body "$3" ||
      echo "::warning::GitHub would not take a comment on issue $issue"
  else
    gh issue create --title "$1" --label bug --body "$2" ||
      echo "::warning::GitHub would not open an issue about run $run"
  fi
}

# Ends the run, red, when no set of reverts applies cleanly: +$1+ says why. A
# red run reaches nobody, so this also tells a person (see tell_a_person) the
# red run, $commit, and why.
give_up() {
  echo "::error::$commit does not revert cleanly on trunk: $1: $reason"
  tell_a_person "The build cop could not revert $commit" \
    "The build cop blamed $commit for the red run $red_run, since $reason. No set of reverts applies cleanly on trunk: $1. It reverted nothing, so a person must revert it or fix trunk." \
    "It still blames $commit for $red_run, and no set of reverts applies cleanly on trunk: $1."
  exit 1
}

# Reverts each commit of $included on FETCH_HEAD, newest first, as a revert
# commit each, and leaves $failed empty. When a revert conflicts, puts the
# commit in $failed and the files of the conflict in $conflicts, a line each,
# and goes back to FETCH_HEAD.
revert_included() {
  failed=
  conflicts=
  reverted=
  git checkout --quiet --detach FETCH_HEAD
  for each in $(git rev-list --first-parent "^$commit" FETCH_HEAD) "$commit"; do
    case "$included" in *" $each "*) ;; *) continue ;; esac
    if ! git "${bot[@]}" revert --no-edit --no-commit "$each"; then
      failed=$each
      conflicts=$(git -c core.quotePath=false diff --name-only --diff-filter=U)
      git revert --abort || true
      git checkout --quiet --detach FETCH_HEAD
      return
    fi
    why=$(sed -n "s/^$each //p" tmp/build-cop-because.txt)
    revert_message "$each" "$why" | git "${bot[@]}" commit --quiet --file -
    reverted+="Reverted $each on trunk as $(git rev-parse HEAD)${why:+, since $why}."$'\n'
  done
}

# The message of the revert of +$1+. +$2+ says why the cop reverts +$1+ along
# with $commit, and is empty for $commit itself.
revert_message() {
  printf 'revert: %s\n\nThis reverts commit %s.\n\n' "$(git log -1 --format=%s "$1")" "$1"
  if [ -z "$2" ]; then
    printf '%s\n' "The build cop found that it turned trunk red: $reason" \
      "(.github/workflows/build-cop.yml). Land it again with the fix."
  else
    printf '%s\n' "The build cop reverted it with $commit, which it found turned trunk red:" \
      "$reason (.github/workflows/build-cop.yml), since $2." \
      "Land it again once $commit lands again with its fix."
  fi
}

# The newest later commit on trunk, not in $included yet, that changed a file
# in $conflicts.
newest_changing() {
  paths=()
  while IFS= read -r path; do paths+=("$path"); done <<<"$conflicts"
  for each in $(git --literal-pathspecs log --first-parent --format=%H "^$commit" FETCH_HEAD -- "${paths[@]}"); do
    case "$included" in *" $each "*) ;; *)
      echo "$each"
      return
      ;;
    esac
  done
}

case "$action" in
none)
  clean
  ;;
wait) ;;
bisect)
  branch=bisect/$commit
  # The push of the branch, which the App's token makes, starts ci.yml where
  # the commit's own copy runs on such pushes, and the end of that run sends a
  # workflow_run, as the end of the run of fast.yml that the push starts does.
  # Otherwise ci.yml can be run on a branch only where the copy lists
  # workflow_dispatch, which an older commit's may not; GitHub refuses the
  # dispatch, and the cop's run would go red every half hour. A person judges
  # that commit. Not a pipe into grep -q (see revert).
  workflow=$(git show "$commit:.github/workflows/ci.yml" 2>/dev/null || true)
  if runs_on_bisect_push <<<"$workflow"; then
    event=push
  elif grep -q '^  workflow_dispatch:' <<<"$workflow"; then
    event=workflow_dispatch
  else
    echo "::warning::The build cop cannot run ci.yml on $commit: its copy has no workflow_dispatch, so a person judges that commit: $reason"
    exit 0
  fi
  # The branch says the run was asked for. GitHub may list that run only
  # minutes later, and until it does the next call finds no run of the commit
  # and says to bisect it again; dispatching again would run it twice. A
  # branch whose runs were all canceled, by a person or by the next
  # dispatch, asks again.
  if git ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; then
    any=$(gh run list --workflow ci.yml --branch "$branch" --event "$event" --json databaseId --jq length)
    if [ "${any:-0}" = 0 ]; then
      echo "The run of ci.yml on $branch is not listed yet; not starting it again." | tee -a "$summary"
      exit 0
    fi
    push --delete "$branch"
  fi
  push "$commit:refs/heads/$branch"
  # A branch with no run to come would make every later call wait.
  if [ "$event" = workflow_dispatch ] && ! gh workflow run ci.yml --ref "$branch"; then
    push --delete "$branch"
    echo "::error::GitHub did not start ci.yml on $branch"
    exit 1
  fi
  # The next call reads the run as waiting only once GitHub lists it.
  started=
  for _ in $(seq "${BUILD_COP_LIST_TRIES:-30}"); do
    started=$(gh run list --workflow ci.yml --branch "$branch" --event "$event" --json databaseId,conclusion --jq '[.[] | select(.conclusion != "cancelled") | .databaseId] | first // empty')
    [ -n "$started" ] && break
    sleep "${BUILD_COP_LIST_PAUSE:-10}"
  done
  echo "Started ${started:-a run} of ci.yml on $branch." | tee -a "$summary"
  ;;
rerun)
  # GitHub refuses a run with no failed job, or one already running again:
  # the next call reads the runs as they are.
  gh run rerun "$run" --failed || echo "::warning::GitHub would not run the failed jobs of run $run again: $reason"
  ;;
revert)
  already=$(reverted_on FETCH_HEAD "$commit")
  if [ -n "$already" ]; then
    echo "$commit is reverted on trunk already as $already; trunk's next green run ends this." | tee -a "$summary"
    exit 0
  fi
  subject=$(git log -1 --format=%s "$commit")
  if is_merge "$commit"; then
    echo "::warning::The build cop would revert $commit ($subject), which is a merge commit, a person's to revert: $reason"
    exit 0
  fi
  if is_revert "$commit"; then
    echo "::warning::The build cop would revert $commit ($subject), which is a person's to revert: $reason"
    exit 0
  fi
  # Off until a person has seen the cop bisect and name a commit in a dry run.
  if [ "${BUILD_COP_REVERT:-false}" != true ]; then
    echo "::warning::The build cop would revert $commit ($subject); BUILD_COP_REVERT is not true: $reason"
    exit 0
  fi
  for _ in 1 2 3; do
    git fetch --quiet origin trunk
    git checkout --quiet --detach FETCH_HEAD
    # A push is refused when trunk moved, and what moved it may be a revert of
    # this commit, a person's or another call's, which a second revert would
    # undo.
    already=$(reverted_on FETCH_HEAD "$commit")
    if [ -n "$already" ]; then
      echo "$commit is reverted on trunk already as $already, which landed first; trunk's next green run ends this." | tee -a "$summary"
      exit 0
    fi
    revert_cleanly
    if push HEAD:refs/heads/trunk; then
      printf '%s' "$reverted" | tee -a "$summary"
      # The push starts the usual run on trunk, which judges the revert.
      clean
      exit 0
    fi
  done
  echo "::error::trunk moved under every try to revert $commit"
  exit 1
  ;;
stuck)
  echo "::warning::The build cop cannot go on: $reason"
  ;;
unjudgeable)
  # The run stays green, since a red run would call a person every half hour
  # for a run that only the person can judge, and the issue is the notice.
  echo "::warning::The build cop cannot blame a commit for run $run: $reason"
  tell_a_person "The build cop cannot tell which commit turned trunk red" \
    "The build cop found $red_run red: $reason. Read the failed job's log on that run's page." \
    "It still cannot tell which commit turned trunk red in $red_run: $reason."
  ;;
*)
  echo "::error::tasks/build_cop.rb said nothing it knows: $action"
  exit 1
  ;;
esac
