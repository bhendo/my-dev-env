# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A Helm chart that deploys a local development database environment to Kubernetes on Docker Desktop. Supports MySQL 8.0, Redis, PostgreSQL 15, and Neo4j 5.

## Common Commands

```bash
make install              # Deploy/upgrade the chart to the my-dev-env namespace
make uninstall            # Remove the release (keeps data directories)
make status               # Check pod health (expect 1/1 ready for each StatefulSet)
make update               # Restart all StatefulSets to pull new images

make snapshot             # Create MySQL snapshot (default)
make snapshot postgresql  # Create PostgreSQL snapshot
make snapshot neo4j       # Create Neo4j snapshot
make restore              # Restore most recent MySQL snapshot
make restore postgresql   # Restore most recent PostgreSQL snapshot
make restore neo4j        # Restore most recent Neo4j snapshot
make restore MYSQLSNAPSHOT=mysql-20240627T151112.sql.gz  # Restore specific snapshot
```

Validate template changes before installing:
```bash
helm lint
helm template . --namespace my-dev-env
```

## Architecture

- **Chart root**: `Chart.yaml`, `values.yaml`, `Makefile`
- **Templates**: `templates/db/{mysql,redis,postgresql,neo4j}/` - each contains StatefulSet and Service definitions
- **Data directories** (gitignored): `_data/{mysql,redis,postgresql,neo4j}` for persistence, `_data/_snapshot` for backups

Each database is toggled via `db.<name>.enabled` in `values.yaml`. PostgreSQL is disabled by default.

## Conventions

- Resource names must be prefixed with `my-dev-env-` (Makefile targets depend on this)
- YAML: two-space indentation, quote templated strings only when required
- New settings go in `values.yaml` with `lower_snake_case` keys
- Prefer Helm helper functions over hard-coded names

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
