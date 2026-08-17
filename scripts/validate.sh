#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="petclinic"

kubectl -n "${NAMESPACE}" get pods,svc,ingress,hpa,pvc -o wide
kubectl -n "${NAMESPACE}" rollout status deployment/nginx
kubectl -n "${NAMESPACE}" rollout status deployment/app
kubectl -n "${NAMESPACE}" rollout status statefulset/mysql

echo "Run an in-cluster request through the Web tier:"
kubectl -n "${NAMESPACE}" run smoke-test --rm -i --restart=Never \
  --image=curlimages/curl:8.10.1 -- \
  curl -fsS http://nginx/

echo "Check that an unlabeled Pod cannot connect directly to MySQL:"
kubectl -n "${NAMESPACE}" run denied-client --rm -i --restart=Never \
  --image=busybox:1.36 -- \
  sh -c 'timeout 5 nc -vz mysql 3306 && exit 1 || exit 0'

echo "Observe HPA while generating Web-tier traffic in a separate terminal:"
echo "kubectl -n ${NAMESPACE} get hpa,pods -w"
echo "kubectl -n ${NAMESPACE} run load-gen --labels='tier=web' --rm -it --restart=Never --image=busybox:1.36 -- sh -c 'while true; do wget -qO- http://nginx.petclinic.svc.cluster.local/ >/dev/null; done'"

