# Security notes

- AWS account IDs, resource ARNs and credentials are intentionally excluded.
- Database credentials are created at deployment time as a Kubernetes Secret.
- Do not commit `.env`, kubeconfig, private keys, rendered Secret YAML or cloud credentials.
- The sample manifests are educational evidence, not a production security baseline.

