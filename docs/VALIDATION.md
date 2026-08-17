# Validation evidence

The screenshots are selected from the 2026-08-03~08-07 project record. They show the observed result, not a benchmark or a production SLA.

## 1. Service response

![Spring PetClinic response through ALB](screenshots/02-service-response.png)

**Pass condition:** the ALB DNS returns the Spring PetClinic UI through ALB → Nginx → App.

## 2. EBS single-AZ constraint

![Node drain and EBS constraint](screenshots/03-ebs-node-drain.png)

**Observed:** after Node Drain, the single-AZ volume caused volume node affinity/Multi-Attach scheduling constraints. This is evidence of a limitation, not high availability.

## 3. NetworkPolicy denial

![Direct database access denied](screenshots/04-networkpolicy-denied.png)

**Pass condition:** a Pod outside the allowed App path cannot connect directly to MySQL port 3306 and times out.

## 4. HPA scale-out

![HPA scaled to six replicas](screenshots/05-hpa-scale-out.png)

**Observed:** application replicas increased from 2 to 6 under CPU load and later returned to 2. This confirms autoscaling behavior only; it is not a performance or availability benchmark.

## Reproduction commands

See [`scripts/validate.sh`](../scripts/validate.sh). For the stateful failure test, record the target node and PVC AZ before running `kubectl drain`, then compare Pod events, volume attachment events and data after StatefulSet recreation.

