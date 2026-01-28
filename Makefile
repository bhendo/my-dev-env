SHELL := /bin/bash
SHELLFLAGS := -o pipefail -c

NAMESPACE ?= my-dev-env
TIMESTAMP ?= $(shell date +"%Y%m%dT%H%M%S")
TIMESTAMP := $(TIMESTAMP)
SNAPSHOT_DIR ?= _data/_snapshot
SUPPORTED_DBS := mysql postgresql neo4j
DEFAULT_DB ?= mysql
REQUESTED_DB := $(firstword $(filter $(SUPPORTED_DBS),$(MAKECMDGOALS)))
TARGET_DB ?= $(or $(DB),$(REQUESTED_DB),$(DEFAULT_DB))
MYSQL_POD ?= $(NAMESPACE)-mysql-stateful-set-0
MYSQL_CONTAINER ?= mysql
MYSQLSNAPSHOT ?= $(shell ls -t $(SNAPSHOT_DIR) 2>/dev/null | grep -m 1 '^mysql-.*\.sql\.gz$$')
MYSQL_DB_NAME ?= app
POSTGRESQL_POD ?= $(NAMESPACE)-postgresql-stateful-set-0
POSTGRESQL_CONTAINER ?= postgresql
POSTGRESQLSNAPSHOT ?= $(shell ls -t $(SNAPSHOT_DIR) 2>/dev/null | grep -m 1 '^postgresql-.*\.sql\.gz$$')
POSTGRESQL_DB_NAME ?= app
POSTGRESQL_DB_USER ?= user
POSTGRESQL_DB_PASSWORD ?= password
NEO4J_POD ?= $(NAMESPACE)-neo4j-stateful-set-0
NEO4J_CONTAINER ?= neo4j
NEO4JSNAPSHOT ?= $(shell ls -t $(SNAPSHOT_DIR) 2>/dev/null | grep -m 1 '^neo4j-.*\.tar\.gz$$')
NEO4J_DB_NAME ?= neo4j

.PHONY: help
help:
	@echo "===================================================================="
	@echo "  install                   install or upgrade the helmchart"
	@echo "  uninstall                 uninstall the helmchart"
	@echo "  snapshot [db]             create a database snapshot (mysql default)"
	@echo "  restore  [db]             restore the most recent snapshot for db"
	@echo "  update                    restart all databases to pull new images"
	@echo "  status                    check the health of the deployment"
	@echo "--------------------------------------------------------------------"

.PHONY: install
install:
	helm upgrade --install ${NAMESPACE} ./ \
		--namespace ${NAMESPACE} --create-namespace

.PHONY: uninstall
uninstall:
	helm uninstall ${NAMESPACE} --namespace ${NAMESPACE}

.PHONY: status
status:
	kubectl get all -n ${NAMESPACE}

SNAPSHOT_NAME = ${TARGET_DB}-${TIMESTAMP}.sql.gz

.PHONY: snapshot
snapshot: create-snapshot-dir
	@if [ "$(TARGET_DB)" = "mysql" ]; then \
		kubectl exec -i -n ${NAMESPACE} -c ${MYSQL_CONTAINER} ${MYSQL_POD} -- \
			sh -c 'set -e; DB_NAME=$${MYSQL_DATABASE:-$(MYSQL_DB_NAME)}; mysqldump -uroot -p"$$MYSQL_ROOT_PASSWORD" --databases "$$DB_NAME" --single-transaction --quick --routines --events --add-drop-database --set-gtid-purged=OFF --no-tablespaces' | \
			gzip -c > ${SNAPSHOT_DIR}/${SNAPSHOT_NAME}; \
	elif [ "$(TARGET_DB)" = "postgresql" ]; then \
		kubectl exec -i -n ${NAMESPACE} -c ${POSTGRESQL_CONTAINER} ${POSTGRESQL_POD} -- \
			sh -c 'set -e; DB_NAME=$${POSTGRES_DB:-$(POSTGRESQL_DB_NAME)}; DB_USER=$${POSTGRES_USER:-$(POSTGRESQL_DB_USER)}; export PGPASSWORD="$${POSTGRES_PASSWORD:-$(POSTGRESQL_DB_PASSWORD)}"; pg_dump -U "$$DB_USER" "$$DB_NAME"' | \
			gzip -c > ${SNAPSHOT_DIR}/${SNAPSHOT_NAME}; \
	elif [ "$(TARGET_DB)" = "neo4j" ]; then \
		kubectl exec -i -n ${NAMESPACE} -c ${NEO4J_CONTAINER} ${NEO4J_POD} -- \
			tar cf - -C /data . | \
			gzip -c > ${SNAPSHOT_DIR}/neo4j-${TIMESTAMP}.tar.gz; \
	else \
		echo "Unsupported database '$(TARGET_DB)' for snapshot. Supported options: $(SUPPORTED_DBS)"; \
		exit 1; \
	fi

create-snapshot-dir:
	mkdir -p ${SNAPSHOT_DIR}

.PHONY: restore
restore: ensure-snapshot-file
	@if [ "$(TARGET_DB)" = "mysql" ]; then \
		SNAPSHOT_FILE=${MYSQLSNAPSHOT}; \
		kubectl exec -n ${NAMESPACE} -c ${MYSQL_CONTAINER} ${MYSQL_POD} -- \
			sh -c 'DB_NAME=$${MYSQL_DATABASE:-$(MYSQL_DB_NAME)}; mysql -uroot -p"$$MYSQL_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS \`$$DB_NAME\`;"'; \
		kubectl exec -i -n ${NAMESPACE} -c ${MYSQL_CONTAINER} ${MYSQL_POD} -- \
			sh -c 'set -eo pipefail; gunzip -c | mysql -uroot -p"$$MYSQL_ROOT_PASSWORD"' \
			< ${SNAPSHOT_DIR}/$$SNAPSHOT_FILE; \
		echo "------------------------------------------------------------"; \
		echo "  Snapshot restored from $$SNAPSHOT_FILE"; \
		echo "------------------------------------------------------------"; \
	elif [ "$(TARGET_DB)" = "postgresql" ]; then \
		SNAPSHOT_FILE=${POSTGRESQLSNAPSHOT}; \
		kubectl exec -n ${NAMESPACE} -c ${POSTGRESQL_CONTAINER} ${POSTGRESQL_POD} -- \
			sh -c 'set -e; DB_NAME=$${POSTGRES_DB:-$(POSTGRESQL_DB_NAME)}; DB_USER=$${POSTGRES_USER:-$(POSTGRESQL_DB_USER)}; export PGPASSWORD="$${POSTGRES_PASSWORD:-$(POSTGRESQL_DB_PASSWORD)}"; dropdb --if-exists -U "$$DB_USER" "$$DB_NAME"; createdb -U "$$DB_USER" "$$DB_NAME"'; \
		kubectl exec -i -n ${NAMESPACE} -c ${POSTGRESQL_CONTAINER} ${POSTGRESQL_POD} -- \
			sh -c 'set -eo pipefail; DB_NAME=$${POSTGRES_DB:-$(POSTGRESQL_DB_NAME)}; DB_USER=$${POSTGRES_USER:-$(POSTGRESQL_DB_USER)}; export PGPASSWORD="$${POSTGRES_PASSWORD:-$(POSTGRESQL_DB_PASSWORD)}"; gunzip -c | psql -U "$$DB_USER" "$$DB_NAME"' \
			< ${SNAPSHOT_DIR}/$$SNAPSHOT_FILE; \
		echo "------------------------------------------------------------"; \
		echo "  Snapshot restored from $$SNAPSHOT_FILE"; \
		echo "------------------------------------------------------------"; \
	elif [ "$(TARGET_DB)" = "neo4j" ]; then \
		SNAPSHOT_FILE=${NEO4JSNAPSHOT}; \
		kubectl exec -i -n ${NAMESPACE} -c ${NEO4J_CONTAINER} ${NEO4J_POD} -- \
			sh -c 'set -eo pipefail; rm -rf /data/*; gunzip -c | tar xf - -C /data' \
			< ${SNAPSHOT_DIR}/$$SNAPSHOT_FILE; \
		kubectl rollout restart statefulset -n ${NAMESPACE} ${NAMESPACE}-neo4j-stateful-set; \
		echo "------------------------------------------------------------"; \
		echo "  Snapshot restored from $$SNAPSHOT_FILE"; \
		echo "------------------------------------------------------------"; \
	else \
		echo "Unsupported database '$(TARGET_DB)' for restore. Supported options: $(SUPPORTED_DBS)"; \
		exit 1; \
	fi

ensure-snapshot-file:
	@if [ "$(TARGET_DB)" = "postgresql" ]; then \
		test -n "${POSTGRESQLSNAPSHOT}" || (echo "No PostgreSQL snapshot found in ${SNAPSHOT_DIR}" && exit 1); \
	elif [ "$(TARGET_DB)" = "neo4j" ]; then \
		test -n "${NEO4JSNAPSHOT}" || (echo "No Neo4j snapshot found in ${SNAPSHOT_DIR}" && exit 1); \
	else \
		test -n "${MYSQLSNAPSHOT}" || (echo "No MySQL snapshot found in ${SNAPSHOT_DIR}" && exit 1); \
	fi

scale-down-mysql:
	kubectl scale statefulset -n ${NAMESPACE} --replicas=0 ${NAMESPACE}-mysql-stateful-set

scale-up-mysql:
	kubectl scale statefulset -n ${NAMESPACE} --replicas=1 ${NAMESPACE}-mysql-stateful-set

.PHONY: update
update: install update-mysql update-redis update-neo4j

update-mysql:
	kubectl rollout restart statefulset -n ${NAMESPACE} ${NAMESPACE}-mysql-stateful-set

update-redis:
	kubectl rollout restart statefulset -n ${NAMESPACE} ${NAMESPACE}-redis-stateful-set

update-neo4j:
	kubectl rollout restart statefulset -n ${NAMESPACE} ${NAMESPACE}-neo4j-stateful-set

.PHONY: ${SUPPORTED_DBS}
${SUPPORTED_DBS}:
	@true
