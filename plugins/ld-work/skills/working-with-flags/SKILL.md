---
name: working-with-flags
description: Create or change one of gonfalon's dogfood feature flags on Catamorphic, LaunchDarkly's dogfood instance. Covers creating a flag, turning a flag on or off, changing its rollout, targeting or rules, and approval requests for environments that need one. Use whenever the user asks to create or change a dogfood flag, and for phrases like "create a dogfood flag", "turn the flag on in staging", "flip the dogfood flag", "roll this flag out to production", "enable it in catamorphic", or "open an approval request for this flag".
---

# working-with-flags

Gonfalon's dogfood flags are in project `default` on Catamorphic.

## MCP or ldcli

Use the LaunchDarkly Catamorphic MCP server (the one with tools such as
`get-flags`, `toggle-flag` and `create-approval-request`) when one MCP call
makes the whole change. Make each change as a single flag patch: if the MCP
would need several calls for what one semantic patch does, such as turning a
flag on and changing its fallthrough, use one `ldcli` patch instead. Also use
`ldcli` for a step that no MCP tool covers. Follow the ldcli skill whenever
you use it, and don't use `curl`.

| Step | MCP tool |
|---|---|
| Create a flag | `create-flag` |
| Read a flag in one environment | `get-flags` with `flagKey` and `env` |
| Compare a flag across environments | `get-flag-status-across-envs` |
| Turn a flag on or off | `toggle-flag` |
| Change the fallthrough or a rollout | `update-rollout` |
| Change rules | `update-targeting-rules` |
| Change individual targets or prerequisites | `update-flag-targeting` |
| Change the off variation | `update-off-variation` |
| Create an approval request | `create-approval-request` |
| Check an approval request | `get-approval-requests` |
| Apply an approved request | `apply-approval-request` |
| Approve or decline a request | none. Use `ldcli approval-requests create-review-for-flag` |

If the MCP server isn't connected, or a tool errors after one corrected retry,
say so and fall back to `ldcli`.

## Workflow

1. **Confirm the flag and environments.** If the user hasn't named an
   environment, ask. Read the flag's current state in each one first.
2. **Dry run.** Pass `dryRun: true` on the change. The dry run also runs the
   approval check, so it tells you whether the environment needs an approval
   request.
3. **Make the change.** Most tools take one environment per call. In an
   approval-gated environment, create an approval request instead (see
   below).
4. **Read the flag back** and confirm each environment now serves what the
   user asked for.

## Turning a flag on

- **`turnFlagOn` goes first.** In a semantic patch on a flag that's off,
  including the instructions of an approval request, `turnFlagOn` must be the
  first instruction in the list.
- **The fallthrough must match the off variation.** Before turning a flag on,
  check that its fallthrough (default rule) serves the same variation as its
  off variation, so turning it on doesn't change what it serves. If they
  differ, fix the fallthrough as part of the same change: in a patch or an
  approval request, add `updateFallthroughVariationOrRollout` with the off
  variation's `variationId` right after `turnFlagOn`. `toggle-flag` can't
  carry the second instruction, so in an environment that allows direct
  changes, use one `ldcli` patch rather than separate MCP calls.

## Creating a flag

Create the flag with `create-flag`, and set `defaults.onVariation` and
`defaults.offVariation` to the same variation: the one the code falls back to.
New environments then serve the same value whether the flag is on or off.

## Approval-gated environments

| Environment | Direct change |
|---|---|
| `staging` | allowed |
| `production` | needs approval |
| `managed-federal-stg` | allowed |
| `catamorphic` | needs approval |
| `managed-eu-production` | needs approval |
| `managed-federal-prod` | needs approval |

A direct change to a gated environment fails with
`method_not_allowed: Flag configuration updates require approval`.

For a gated environment:

1. Create the request with `create-approval-request`. Pass only the reviewers
   the user named, in `notifyTeamKeys` or `notifyMemberIds`. If the user named
   a team without its key, look the key up rather than guessing it.
2. Give the user the request's `url`, then stop. Someone else has to review
   it, and you can't approve your own request.
3. Check it later with `get-approval-requests` and the request's `id`. It is
   approved when `reviewStatus` is `approved`. Its `status` stays `pending`
   until it is applied.
4. Apply it with `apply-approval-request` only if the user asked you to and
   `reviewStatus` is `approved`. A successful apply returns `status: completed`.
