# Repository Clone and Update Workflow

The repository catalog is maintained in
[`scripts/repositories/repository-catalog.ps1`](../../scripts/repositories/repository-catalog.ps1).
GitHub access uses the developer's configured Git credential helper or SSH
agent; the scripts do not accept or store access tokens.

## Clone

```powershell
.\scripts\repositories\clone-all.ps1
.\scripts\repositories\clone-all.ps1 -Repository Nova_order_service
.\scripts\repositories\clone-all.ps1 -Repository Nova_order_service -Branch dev
```

By default, clones are placed beside this infrastructure directory using the
catalog's expected local folder names. With no `-Branch`, Git checks out each
repository's remote default branch.

Existing Git repositories are skipped and left untouched. If a target path
exists but is not a Git repository, it is reported as a failure and is not
overwritten.

## Update

```powershell
.\scripts\repositories\update-all.ps1
.\scripts\repositories\update-all.ps1 -Repository Nova_order_service -Branch dev
```

Updates fetch from `origin` and use fast-forward-only pulls. Any repository
with staged or unstaged local changes is skipped. A branch without an upstream
requires an explicit `-Branch` selection. Review each reported failure rather
than resetting or overwriting local work.

## Limitations

The script catalog includes repositories whose GitHub URLs were verified from
local remotes or GitHub search. The local `Nova_export_service` has no origin
configured and is omitted until its upstream URL is known. A synchronized
README snapshot is informational and is not auto-refreshed by these scripts.
