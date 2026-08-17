#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="${CLUSTER_NAME:-petclinic-eks}"
REGION="${AWS_REGION:-ap-northeast-2}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
: "${ALB_POLICY_ARN:?Set ALB_POLICY_ARN to the official AWS Load Balancer Controller policy ARN in your account}"

eksctl create iamserviceaccount \
  --cluster "${CLUSTER_NAME}" \
  --region "${REGION}" \
  --namespace kube-system \
  --name ebs-csi-controller-sa \
  --role-name "${CLUSTER_NAME}-ebs-csi" \
  --attach-policy-arn arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy \
  --approve \
  --override-existing-serviceaccounts

eksctl create addon \
  --cluster "${CLUSTER_NAME}" \
  --region "${REGION}" \
  --name aws-ebs-csi-driver \
  --service-account-role-arn "arn:aws:iam::${ACCOUNT_ID}:role/${CLUSTER_NAME}-ebs-csi" \
  --force

eksctl create iamserviceaccount \
  --cluster "${CLUSTER_NAME}" \
  --region "${REGION}" \
  --namespace kube-system \
  --name aws-load-balancer-controller \
  --role-name "${CLUSTER_NAME}-alb-controller" \
  --attach-policy-arn "${ALB_POLICY_ARN}" \
  --approve \
  --override-existing-serviceaccounts

helm repo add eks https://aws.github.io/eks-charts
helm repo update

helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName="${CLUSTER_NAME}" \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller
