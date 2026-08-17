#!/usr/bin/env bash
set -euo pipefail

: "${ECR_IMAGE:?Set ECR_IMAGE to the built PetClinic image URI}"
: "${DB_PASSWORD:?Set DB_PASSWORD at runtime; do not commit it}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kubectl apply -f "${ROOT_DIR}/k8s/00-namespace.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/01-storageclass.yaml"

kubectl -n petclinic create secret generic mysql-secret \
  --from-literal=root-password="${DB_PASSWORD}" \
  --from-literal=username=petclinic \
  --from-literal=password="${DB_PASSWORD}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f "${ROOT_DIR}/k8s/10-mysql-configmap.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/12-mysql-service.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/14-mysql-statefulset.yaml"
kubectl -n petclinic rollout status statefulset/mysql --timeout=10m

kubectl apply -f "${ROOT_DIR}/k8s/20-app-configmap.yaml"
sed "s|REPLACE_WITH_ECR_IMAGE|${ECR_IMAGE}|" "${ROOT_DIR}/k8s/22-app-deployment.yaml" | kubectl apply -f -
kubectl apply -f "${ROOT_DIR}/k8s/24-app-service.yaml"
kubectl -n petclinic rollout status deployment/app --timeout=10m

# Initialize the fresh database once, then restart the application with init disabled.
kubectl -n petclinic patch configmap app-config --type merge \
  -p '{"data":{"SPRING_SQL_INIT_MODE":"never"}}'
kubectl -n petclinic scale deployment/app --replicas=2
kubectl -n petclinic rollout restart deployment/app
kubectl -n petclinic rollout status deployment/app --timeout=10m

kubectl apply -f "${ROOT_DIR}/k8s/26-app-hpa.yaml"

kubectl apply -f "${ROOT_DIR}/k8s/30-nginx-configmap.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/32-nginx-deployment.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/34-nginx-service.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/36-ingress.yaml"
kubectl apply -f "${ROOT_DIR}/k8s/40-networkpolicy.yaml"

kubectl -n petclinic rollout status deployment/nginx --timeout=10m
kubectl -n petclinic get pods,svc,ingress,hpa,pvc
