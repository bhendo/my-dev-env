# Key Facts

This file stores project constants, configuration, and frequently-needed **non-sensitive** information.

**NEVER store passwords, API keys, or credentials here.** This file is committed to version control.

---

## Kubernetes Environment

**Namespace:** `my-dev-env`

**Target Platform:** Docker Desktop with Kubernetes enabled

## Database Services

### MySQL
- Image: `mysql:8.0`
- Port: `3306`
- Default database: `app`
- Default user: `user`

### Redis
- Image: `redis:latest`
- Port: `6379`

### PostgreSQL (disabled by default)
- Image: `postgres:15`
- Port: `5432`
- Default database: `app`
- Default user: `user`

### Neo4j
- Image: `neo4j:5`
- Bolt port: `7687`
- HTTP/Browser port: `7474`

## Local Development

**Data directories (gitignored):**
- `_data/mysql/` - MySQL persistent storage
- `_data/redis/` - Redis persistent storage
- `_data/postgresql/` - PostgreSQL persistent storage
- `_data/neo4j/` - Neo4j persistent storage
- `_data/_snapshot/` - Database backups

**Credentials:**
- Stored in `values.yaml` (development only, not for production use)
