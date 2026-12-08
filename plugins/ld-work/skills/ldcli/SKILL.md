---
name: ldcli
description: How to run the LaunchDarkly `ldcli` CLI against Catamorphic, the dogfood instance that holds gonfalon's own feature flags. Read this before running any `ldcli` command, including reading a flag, turning a dogfood flag on or off, changing its rollout, or creating, reviewing or applying an approval request. Also use for phrases like "turn the flag on in staging", "flip the dogfood flag", "roll this flag out to production", "what's this flag set to in catamorphic", or "open an approval request for this flag".
---

# ldcli

Use `ldcli` for gonfalon's dogfood flags. They live on Catamorphic, not on
app.launchdarkly.com.

## Every command

- Pass `--base-uri https://app.ld.catamorphic.com`. The token in `~/.ldcli`
  only works there. The default base URI returns 401 `invalid access token`.
- The project is `default`.
- Use `ldcli` instead of `curl`, especially for reads. `curl` GETs against
  Catamorphic sometimes fail with 401 `invalid access token` or
  `Invalid account ID header` even when the token is valid.

## Reading a flag

```bash
ldcli flags get --base-uri https://app.ld.catamorphic.com --project default \
  --flag <flag> --env <env> -o json
```

`.environments[<env>]` holds `on` and `fallthrough`. On boolean flags,
variation 0 is `true` and variation 1 is `false`. Instructions that take a
`variationId` need the ID from `.variations[].id`, not the index.

## Changing a flag

Use a semantic patch with a single, top-level `environmentKey`. Catamorphic
rejects an `environmentKey` on each instruction with
`invalid_request: environment not found`, so a change to several environments
takes one patch per environment.

Validate with `--dry-run=true` first. The dry run also runs the approval
check, so it tells you whether the environment needs an approval request.

```bash
ldcli flags update --base-uri https://app.ld.catamorphic.com --project default \
  --flag <flag> --semantic-patch --dry-run=true \
  -d '{"environmentKey":"<env>","comment":"...","instructions":[{"kind":"turnFlagOn"}]}'
```

Then rerun with `--dry-run=false`, and read the flag back with
`ldcli flags get` to confirm it changed.

## Approval-gated environments

| Environment | Direct patch |
|---|---|
| `staging` | allowed |
| `production` | allowed |
| `managed-federal-stg` | allowed |
| `catamorphic` | needs approval |
| `managed-eu-production` | needs approval |
| `managed-federal-prod` | needs approval |

A direct patch to a gated environment fails with
`method_not_allowed: Flag configuration updates require approval`. Create an
approval request instead.

## Approval requests

The flag-scoped subcommands of `ldcli approval-requests` take
`--project --flag --environment` and a `-d` JSON body that matches the REST
API's schema. The environment comes from `--environment`, so leave
`environmentKey` out of the instructions.

- **Create**
  ```bash
  ldcli approval-requests create-for-flag --base-uri https://app.ld.catamorphic.com \
    --project default --flag <flag> --environment <env> \
    -d '{"description":"...","notifyTeamKeys":["<team-key>"],"instructions":[{"kind":"turnFlagOn"}]}'
  ```
  `notifyTeamKeys` expands to the team's members in the request's
  `notifyMemberIds`. Look team keys up with `ldcli teams list` rather than
  guessing them.
- **List or get**: `list-approvals-for-flag`, or `get-approval-for-flag --id <id>`.
- **Review**: `create-review-for-flag --id <id> -d '{"kind":"approve","comment":"..."}'`
  (or `"kind":"decline"`). You can't approve your own request.
- **Apply**: `create-apply-for-flag --id <id> -d '{"comment":"..."}'`. The
  requester can apply once someone else has approved.

A request is approved when `reviewStatus` is `approved`. Its `status` stays
`pending` until it is applied. A successful apply returns `status: completed`
and an `appliedDate`.

The commands without `-for-flag` (`create`, `get`, `list`, `create-review`,
`create-apply`) use the generic `/api/v2/approval-requests` endpoints.
