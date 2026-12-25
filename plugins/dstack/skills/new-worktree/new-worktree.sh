#!/usr/bin/env bash
# new-worktree.sh — create a same-named worktree in one or more repos, on a new
# branch or an existing one.
#
# Usage: new-worktree.sh -s <session-id> [-r <remote>] [-b <branch> | -c <branch>]
#                        <slug> <repo>...
#
#   -s <session-id>  the session creating the worktrees; may be left out when
#                    $CLAUDE_CODE_SESSION_ID is set
#   -r <remote>      the remote to work from; defaults to origin
#   -b <branch>      name the new branch this instead of drewinglis/<slug>
#   -c <branch>      check out this existing branch, local or on the remote,
#                    instead of creating one
#   <slug>           names the worktree: <repo>/.claude/worktrees/<slug>
#   <repo>           any path inside the repo
#
# A new branch starts from the latest commit of the remote's default branch and
# tracks nothing. An existing local branch that is behind the remote is
# fast-forwarded; one that has diverged is an error.
#
# Every repo is checked and fetched before the first worktree is created.
# Prints the path of each worktree and records it as "session<TAB>path" in
# ${XDG_STATE_HOME:-~/.local/state}/agent-worktrees, where the cleanup skill
# finds it. Exits non-zero at the first failure.

set -euo pipefail

PREFIX=drewinglis
REGISTRY=${XDG_STATE_HOME:-$HOME/.local/state}/agent-worktrees

die() { echo "error: $*" >&2; exit 1; }
usage() {
  echo "usage: new-worktree.sh -s <session-id> [-r <remote>] [-b <branch> | -c <branch>] <slug> <repo>..." >&2
  exit 1
}

SESSION=${CLAUDE_CODE_SESSION_ID:-}
REMOTE=origin; NEW=""; EXISTING=""
while getopts s:r:b:c: opt; do
  case $opt in
    s) SESSION=$OPTARG ;;
    r) REMOTE=$OPTARG ;;
    b) NEW=$OPTARG ;;
    c) EXISTING=$OPTARG ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
(( $# >= 2 )) || usage
SLUG=$1; shift
[[ $SLUG =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "slug must be lowercase letters, digits and dashes: $SLUG"
[[ -n $SESSION ]] || die "no session id: pass -s <session-id>"
[[ $SESSION != *[[:space:]]* ]] || die "session id contains whitespace: $SESSION"
[[ -z $NEW || -z $EXISTING ]] || die "-b and -c can't be combined"

BRANCH=${EXISTING:-${NEW:-$PREFIX/$SLUG}}
git check-ref-format "refs/heads/$BRANCH" || die "not a valid branch name: $BRANCH"

has_ref() { git -C "$1" show-ref --verify --quiet "$2"; }

parents=()
for repo in "$@"; do
  common=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir) || die "not a git repository: $repo"
  parent=$(dirname "$common")
  for seen in ${parents[@]+"${parents[@]}"}; do
    [[ $seen != "$parent" ]] || die "$repo is the same repository as an earlier argument"
  done
  [[ ! -e $parent/.claude/worktrees/$SLUG ]] || die "$parent/.claude/worktrees/$SLUG already exists"
  if [[ -n $EXISTING ]]; then
    ! git -C "$parent" worktree list --porcelain | grep -Fx "branch refs/heads/$BRANCH" >/dev/null \
      || die "$BRANCH is already checked out in a worktree of $parent"
  else
    ! has_ref "$parent" "refs/heads/$BRANCH" || die "branch $BRANCH already exists in $parent; use -c to check it out"
  fi
  parents+=("$parent")
done

for parent in "${parents[@]}"; do
  git -C "$parent" fetch --quiet "$REMOTE" || die "could not fetch $REMOTE in $parent"
  local_ref=refs/heads/$BRANCH remote_ref=refs/remotes/$REMOTE/$BRANCH
  if [[ -z $EXISTING ]]; then
    git -C "$parent" rev-parse --verify --quiet "$REMOTE/HEAD" >/dev/null \
      || git -C "$parent" remote set-head "$REMOTE" --auto >/dev/null \
      || die "could not find the default branch of $REMOTE in $parent"
  elif has_ref "$parent" "$local_ref"; then
    ! has_ref "$parent" "$remote_ref" \
      || git -C "$parent" merge-base --is-ancestor "$local_ref" "$remote_ref" \
      || git -C "$parent" merge-base --is-ancestor "$remote_ref" "$local_ref" \
      || die "$BRANCH and $REMOTE/$BRANCH have diverged in $parent"
  else
    has_ref "$parent" "$remote_ref" || die "no branch $BRANCH in $parent or on its remote $REMOTE"
  fi
done

mkdir -p "$(dirname "$REGISTRY")"
touch "$REGISTRY"

for parent in "${parents[@]}"; do
  wt=$parent/.claude/worktrees/$SLUG
  if [[ -z $EXISTING ]]; then
    # --no-track, so that a bare `git push` can't target the default branch.
    args=(--no-track -b "$BRANCH" "$wt" "$REMOTE/HEAD")
  elif has_ref "$parent" "refs/heads/$BRANCH"; then
    args=("$wt" "$BRANCH")
  else
    args=(--track -b "$BRANCH" "$wt" "$REMOTE/$BRANCH")
  fi
  git -C "$parent" worktree add --quiet "${args[@]}" || die "could not create $wt"
  wt=$(git -C "$wt" rev-parse --show-toplevel)
  printf '%s\t%s\n' "$SESSION" "$wt" >> "$REGISTRY"
  if [[ -n $EXISTING ]] && has_ref "$parent" "refs/remotes/$REMOTE/$BRANCH"; then
    git -C "$wt" merge --quiet --ff-only "refs/remotes/$REMOTE/$BRANCH" >/dev/null \
      || die "created $wt, but could not fast-forward it to $REMOTE/$BRANCH"
  fi
  printf '%s\n' "$wt"
done
