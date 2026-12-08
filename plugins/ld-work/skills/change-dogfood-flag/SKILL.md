---
name: change-dogfood-flag
description: Change one of gonfalon's dogfood feature flags on Catamorphic, LaunchDarkly's dogfood instance. Covers turning a flag on or off, changing its rollout, targeting or rules, and approval requests for environments that need one. Use whenever the user asks to change a dogfood flag, and for phrases like "turn the flag on in staging", "flip the dogfood flag", "roll this flag out to production", "enable it in catamorphic", or "open an approval request for this flag".
---

# change-dogfood-flag

Gonfalon's dogfood flags are in project `default` on Catamorphic.

## Use the MCP first

Make changes with the LaunchDarkly Catamorphic MCP server: the one with tools
such as `get-flags`, `toggle-flag` and `create-approval-request`. Use `ldcli`
only for a step that no MCP tool covers, and follow the ldcli skill when you
do. Don't use `curl`.

| Step | MCP tool |
|---|---|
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
