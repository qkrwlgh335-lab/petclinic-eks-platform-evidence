# Known limitations

This was a short learning project, not a production reference architecture.

| Current project state | Production-oriented next step |
|---|---|
| MySQL 1 replica on single-AZ EBS | RDS/Aurora Multi-AZ, backup and PITR |
| HTTP port 80 | ACM certificate and HTTPS listener |
| Runtime-created Kubernetes Secret | AWS Secrets Manager + External Secrets |
| Manual `kubectl apply` | GitOps or CI/CD with reviewed manifests |
| Screenshot and CLI observation | Prometheus/Grafana, centralized logs, alert rules |
| Single NAT gateway | Cost/availability decision based on service requirements |
| Fixed Service CIDR in the policy example | Template it from the actual cluster network configuration |

HPA 2→6 demonstrates scale-out mechanics. It does not prove throughput, latency, high availability or an SLA.

