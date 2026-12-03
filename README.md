# k3d + Argo CD + Kafka

- `cluster.yaml`: k3d cluster config (1 server, 1 agent). Host port 9094 goes to Kafka.
- `argocd/kafka-app.yaml`: the Argo CD Application. It watches `apps/kafka` in this repo.
- `apps/kafka/`: a single-node Kafka 4.0 (KRaft) set up with Kustomize.
- `bootstrap.sh`: creates the cluster, installs Argo CD and registers the app.

## Use
1. Push this repo to GitHub (public) and set `repoURL` in `argocd/kafka-app.yaml`.
2. `./bootstrap.sh` (or `./bootstrap.sh https://github.com/you/repo.git`)
3. Argo CD UI: `kubectl -n argocd port-forward svc/argocd-server 8080:443`, then open https://localhost:8080 (user: admin)

Kafka addresses:
- inside the cluster: `kafka.kafka.svc.cluster.local:9092`
- from your machine: `localhost:9094`

Quick test:
```
kubectl -n kafka exec -it kafka-0 -- /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic test
kubectl -n kafka exec -it kafka-0 -- /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list
```

Teardown: `k3d cluster delete argo-kafka`
