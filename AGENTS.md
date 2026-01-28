# Repository Guidelines

## Project Structure & Module Organization

- The chart root contains `Chart.yaml` metadata, the `Makefile`, and `values.yaml` defaults for MySQL and Redis images, ports, and credentials.
- Helm templates live under `templates/db/mysql` and `templates/db/redis`; each subfolder holds the StatefulSet, persistent volumes, services, and configmaps for its datastore.
- Runtime data and snapshots are written to `_data/mysql`, `_data/redis`, and `_data/_snapshot` (created by Make targets); keep these out of source control when updating.

## Build, Test, and Development Commands

- `make install` deploys or upgrades the chart into the configured namespace (defaults to `my-dev-env`) and wires host paths for local persistence.
- `make status` shows pod health; expect both StatefulSets to report `1/1` ready before validating changes.
- `make snapshot` and `make restore [MYSQLSNAPSHOT=...]` manage local MySQL backups under `_data/_snapshot`.
- `make update` restarts the StatefulSets to pull newer container images; `make uninstall` removes the release but leaves data directories intact.
- Run `helm template . --namespace my-dev-env` if you need to diff rendered manifests before installing.

## Coding Style & Naming Conventions

- Author YAML with two-space indentation, quote templated strings only when required, and keep value keys aligned with `values.yaml`.
- Maintain resource names prefixed with `my-dev-env-` so the Make targets continue to locate StatefulSets and services.
- Prefer Helm helper functions over inlining hard-coded names; add new settings to `values.yaml` with lower_snake_case keys.

## Testing Guidelines

- There are no automated tests; validate by running `make install`, then `make status` and `kubectl get all -n my-dev-env` to confirm pods, services, and load balancers are ready.
- Verify template changes with `helm lint` and `helm template` before raising a PR to catch syntax issues.
- For data migrations, rehearse `make snapshot` and `make restore` to ensure the backup flow still succeeds.

## Commit & Pull Request Guidelines

- Follow the existing history: concise, imperative summaries (e.g., `rename healthcheck to status`) and reference issues with `(#id)` when applicable.
- Each PR should describe the motivation, enumerate user-visible changes, and include manual validation steps (command output or screenshots).
- Highlight required configuration changes in the PR description so reviewers can update their local `values.yaml` overrides.

## Project Memory System

This project maintains institutional knowledge in `docs/project_notes/` for consistency across sessions.

### Memory Files

- **bugs.md** - Bug log with dates, solutions, and prevention notes
- **decisions.md** - Architectural Decision Records (ADRs) with context and trade-offs
- **key_facts.md** - Project configuration, ports, important constants
- **issues.md** - Work log with ticket IDs, descriptions, and URLs

### Memory-Aware Protocols

**Before proposing architectural changes:**
- Check `docs/project_notes/decisions.md` for existing decisions
- Verify the proposed approach doesn't conflict with past choices
- If it does conflict, acknowledge the existing decision and explain why a change is warranted

**When encountering errors or bugs:**
- Search `docs/project_notes/bugs.md` for similar issues
- Apply known solutions if found
- Document new bugs and solutions when resolved

**When looking up project configuration:**
- Check `docs/project_notes/key_facts.md` for ports, service names, namespaces
- Prefer documented facts over assumptions

**When completing work on tickets:**
- Log completed work in `docs/project_notes/issues.md`
- Include ticket ID, date, brief description, and URL

**When user requests memory updates:**
- Update the appropriate memory file (bugs, decisions, key_facts, or issues)
- Follow the established format and style (bullet lists, dates, concise entries)
