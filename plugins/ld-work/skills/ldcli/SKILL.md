---
name: ldcli
description: How to run the LaunchDarkly `ldcli` CLI against Catamorphic, the dogfood instance that holds gonfalon's own feature flags. Read this before running any `ldcli` command. Prefer the LaunchDarkly Catamorphic MCP when one MCP call does the whole operation, approvals included. Use `ldcli` for what the MCP doesn't support, and for a flag change that would take several MCP calls but only one `ldcli` patch. To change a dogfood flag, start with the working-with-flags skill.
---

# ldcli

`ldcli` talks to Catamorphic, not to app.launchdarkly.com.

## Prefer the MCP

Use the LaunchDarkly Catamorphic MCP server (the one with tools such as
`get-flags`, `toggle-flag` and `create-approval-request`) when one MCP call
does the whole operation, including reading flags and creating, checking and
applying approval requests. Use `ldcli` when:

- no MCP tool covers the operation, such as approving or declining an
  approval request;
- a flag change would take several MCP calls but only one `ldcli` patch.
  Make each change as a single patch;
- the MCP server isn't connected. Say so when you fall back for this reason.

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

## Semantic patches

Put a single `environmentKey` at the top level of the patch. Catamorphic
rejects an `environmentKey` on each instruction with
`invalid_request: environment not found`, so a change to several environments
takes one patch per environment. `--dry-run=true` validates the patch without
saving it.

In a patch on a flag that's off, `turnFlagOn` must be the first instruction.
Before turning a flag on, follow the working-with-flags skill's rules for the
fallthrough variation.

```bash
ldcli flags update --base-uri https://app.ld.catamorphic.com --project default \
  --flag <flag> --semantic-patch --dry-run=true \
  -d '{"environmentKey":"<env>","comment":"...","instructions":[{"kind":"turnFlagOn"}]}'
```

## Approval requests

Only reviewing (approving or declining) needs `ldcli`. Create, check and apply
requests with the MCP's `create-approval-request`, `get-approval-requests` and
`apply-approval-request`. The commands below are the fallback.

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
  Look team keys up with `ldcli teams list` rather than guessing them.
- **List or get**: `list-approvals-for-flag`, or `get-approval-for-flag --id <id>`.
- **Review**: `create-review-for-flag --id <id> -d '{"kind":"approve","comment":"..."}'`
  (or `"kind":"decline"`).
- **Apply**: `create-apply-for-flag --id <id> -d '{"comment":"..."}'`.

The commands without `-for-flag` (`create`, `get`, `list`, `create-review`,
`create-apply`) use the generic `/api/v2/approval-requests` endpoints.
