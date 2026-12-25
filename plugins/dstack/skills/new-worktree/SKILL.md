---
name: new-worktree
description: >-
  Create a git worktree for a change, in one or more repos, on a new branch or an
  existing one, using a script that gets the location, branch and base right and
  records the worktree so the cleanup skill can remove it later. Always use this
  instead of running `git worktree add` yourself, and always before changing
  files in a repo other than the one the session started in.
---

# new-worktree

Never run `git worktree add` yourself, not even in a loop over several repos.
Run `new-worktree.sh`, a sibling of this file:

```bash
<skill-dir>/new-worktree.sh -s <session-id> [options] <slug> <repo>...
```

- `<slug>` names the change, e.g. `fix-login`. The branch is
  `drewinglis/<slug>` and the worktree is `<repo>/.claude/worktrees/<slug>`.
- For a change that spans repos, pass them all in one call.
- `<session-id>` is your session's id, which `cleanup` uses to tell whose
  worktree it is. Leave `-s` out in Claude Code, which sets it for you. Anywhere
  else it is required. Never make one up; if you don't know yours, ask.

Options:

- `-c <branch>` checks out an existing branch instead of creating one, e.g. to
  pick up an open PR again. A local branch that is behind the remote is
  fast-forwarded.
- `-b <branch>` gives a new branch another name than `drewinglis/<slug>`.
- `-r <remote>` works from a remote other than `origin`: a new branch starts
  from that remote's default branch, and `-c` looks for the branch there.

It fetches each repo, bases a new branch on the remote's default branch, and
prints the path of each worktree. If it fails, it says why; fix that and run it
again for the repos that have no worktree yet, rather than creating one by hand.

Commit in the worktree and push with `git push -u origin <branch>`; a new branch
tracks nothing until then. Leave the worktree in place afterwards.
The `cleanup` skill removes it once the PR has merged.
