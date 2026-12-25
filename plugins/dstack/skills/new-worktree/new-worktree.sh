#!/usr/bin/env bash
# new-worktree.sh — create the same-named worktree and branch in one or more
# repos, each based on the latest commit of its remote's default branch.
#
# Usage: new-worktree.sh -s <session-id> <slug> <repo>...
#
#   -s <session-id>  the session creating the worktrees; may be left out when
#                    $CLAUDE_CODE_SESSION_ID is set
#   <slug>           names the branch (drewinglis/<slug>) and the worktree
#                    (<repo>/.claude/worktrees/<slug>)
#   <repo>           any path inside the repo
#
# Every repo is checked and fetched before the first worktree is created.
# Prints the path of each worktree and records it as "session<TAB>path" in
# ${XDG_STATE_HOME:-~/.local/state}/agent-worktrees, where the cleanup skill
# finds it. Exits non-zero at the first failure.

set -euo pipefail

PREFIX=drewinglis
REGISTRY=${XDG_STATE_HOME:-$HOME/.local/state}/agent-worktrees

die() { echo "error: $*" >&2; exit 1; }
usage() { echo "usage: new-worktree.sh -s <session-id> <slug> <repo>..." >&2; exit 1; }

SESSION=${CLAUDE_CODE_SESSION_ID:-}
while getopts s: opt; do
  case $opt in
    s) SESSION=$OPTARG ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
(( $# >= 2 )) || usage
SLUG=$1; shift
[[ $SLUG =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "slug must be lowercase letters, digits and dashes: $SLUG"
[[ -n $SESSION ]] || die "no session id: pass -s <session-id>"
[[ $SESSION != *[[:space:]]* ]] || die "session id contains whitespace: $SESSION"

BRANCH=$PREFIX/$SLUG

parents=()
for repo in "$@"; do
  common=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir) || die "not a git repository: $repo"
  parent=$(dirname "$common")
  for seen in ${parents[@]+"${parents[@]}"}; do
    [[ $seen != "$parent" ]] || die "$repo is the same repository as an earlier argument"
  done
  ! git -C "$parent" show-ref --verify --quiet "refs/heads/$BRANCH" || die "branch $BRANCH already exists in $parent"
  [[ ! -e $parent/.claude/worktrees/$SLUG ]] || die "$parent/.claude/worktrees/$SLUG already exists"
  parents+=("$parent")
done

for parent in "${parents[@]}"; do
  git -C "$parent" fetch --quiet origin || die "could not fetch origin in $parent"
  git -C "$parent" rev-parse --verify --quiet origin/HEAD >/dev/null \
    || git -C "$parent" remote set-head origin --auto >/dev/null \
    || die "could not find the default branch of origin in $parent"
done

mkdir -p "$(dirname "$REGISTRY")"
touch "$REGISTRY"

for parent in "${parents[@]}"; do
  wt=$parent/.claude/worktrees/$SLUG
  # --no-track, so that a bare `git push` can't target the default branch.
  git -C "$parent" worktree add --quiet --no-track -b "$BRANCH" "$wt" origin/HEAD \
    || die "could not create $wt"
  wt=$(git -C "$wt" rev-parse --show-toplevel)
  printf '%s\t%s\n' "$SESSION" "$wt" >> "$REGISTRY"
  printf '%s\n' "$wt"
done
