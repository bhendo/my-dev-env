# K8s Development Environment

A Helm chart that deploys a development database environment to a local Kubernetes cluster on Docker Desktop.

This environment includes:

* MySQL 8.0
* Redis (latest)
* Neo4j 5
* PostgreSQL 15 (disabled by default, enable via `values.yaml`)

## Prerequisites

* Docker Desktop with Kubernetes enabled
* Helm

### Installing Helm

```bash
brew install helm
```

## Getting started

If you've used `kubectl` for other clusters, switch to Docker Desktop:

```bash
kubectl config use-context docker-desktop
```

Install or upgrade the chart:

```bash
make install
```

## Uninstall

Remove the release but keep data directories:

```bash
make uninstall
```

## Snapshots

Create a snapshot for a database (defaults to MySQL):

```bash
make snapshot                 # MySQL
make snapshot postgresql      # PostgreSQL
make snapshot neo4j           # Neo4j
```

Restore the most recent snapshot:

```bash
make restore                  # MySQL
make restore postgresql       # PostgreSQL
make restore neo4j            # Neo4j
```

Restore a specific snapshot:

```bash
make restore MYSQLSNAPSHOT=mysql-20240627T151112.sql.gz
make restore postgresql POSTGRESQLSNAPSHOT=postgresql-20240627T151112.sql.gz
make restore neo4j NEO4JSNAPSHOT=neo4j-20240627T151112.tar.gz
```

## Health check

Check the status of the deployment:

```bash
make status
```

A healthy state should look like:

```
kubectl get all -n my-dev-env
NAME                                     READY   STATUS    RESTARTS   AGE
pod/my-dev-env-mysql-stateful-set-0      1/1     Running   0          2m
pod/my-dev-env-neo4j-stateful-set-0      1/1     Running   0          2m
pod/my-dev-env-redis-stateful-set-0      1/1     Running   0          2m

NAME                                     TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)          AGE
service/my-dev-env-mysql-db-service      LoadBalancer   10.106.1.77     localhost     3306:30778/TCP   2m
service/my-dev-env-neo4j-db-service      LoadBalancer   10.106.1.78     localhost     7687:30779/TCP   2m
service/my-dev-env-redis-db-service      LoadBalancer   10.101.34.138   localhost     6379:31483/TCP   2m

NAME                                             READY   AGE
statefulset.apps/my-dev-env-mysql-stateful-set   1/1     2m
statefulset.apps/my-dev-env-neo4j-stateful-set   1/1     2m
statefulset.apps/my-dev-env-redis-stateful-set   1/1     2m
```

## Troubleshooting

If pods are not running, check the node status:

```bash
kubectl describe node docker-desktop
```

If you see `Warning  EvictionThresholdMet  ...  Attempting to reclaim ephemeral-storage`, increase the virtual disk limit:

**Docker Desktop** → Settings → Resources → Advanced → Virtual disk limit → 128 GB
