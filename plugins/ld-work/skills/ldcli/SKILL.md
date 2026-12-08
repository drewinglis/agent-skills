---
name: ldcli
description: How to run the LaunchDarkly `ldcli` CLI against Catamorphic, the dogfood instance that holds gonfalon's own feature flags. Read this before running any `ldcli` command. To change a dogfood flag, start with the change-dogfood-flag skill, which prefers the LaunchDarkly Catamorphic MCP and uses `ldcli` only as a fallback.
---

# ldcli

`ldcli` talks to Catamorphic, not to app.launchdarkly.com.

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

```bash
ldcli flags update --base-uri https://app.ld.catamorphic.com --project default \
  --flag <flag> --semantic-patch --dry-run=true \
  -d '{"environmentKey":"<env>","comment":"...","instructions":[{"kind":"turnFlagOn"}]}'
```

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
  Look team keys up with `ldcli teams list` rather than guessing them.
- **List or get**: `list-approvals-for-flag`, or `get-approval-for-flag --id <id>`.
- **Review**: `create-review-for-flag --id <id> -d '{"kind":"approve","comment":"..."}'`
  (or `"kind":"decline"`).
- **Apply**: `create-apply-for-flag --id <id> -d '{"comment":"..."}'`.

The commands without `-for-flag` (`create`, `get`, `list`, `create-review`,
`create-apply`) use the generic `/api/v2/approval-requests` endpoints.
