# Product Card: Usage Events Pipeline

| Field | Value |
|---|---|
| Name | Usage Events Pipeline |
| Type | Data pipeline (Databricks lakehouse on AWS) |
| Owner | Head of Data (Data Platform) |
| Engineering contact | #data-platform-eng |
| Tier | 2 |
| Environments | dev, staging, prod (AWS us-east-1) |
| Workspace | `acme-prod`, Unity Catalog catalog `usage` (schemas `core`, `gold`) |
| Data classification | Confidential (partner usage events); no end-user PII |
| Consumers | Analysts (BI Tool via Databricks SQL warehouse), Finance reporting |
| SLO | Gold tables refreshed within 2 hours of ingestion, 99% of days |
| Runbook | docs/runbook.md (not yet written) |

## Dependencies
- Partner Applications (event producers)
- AWS: ECS, Kinesis, Firehose, S3, KMS, Secrets Manager, VPC PrivateLink, Network Firewall
- Databricks (control plane, compute, Unity Catalog), Okta (SSO), BI Tool
- Firmographic Enrichment API (third party, added in PR #17)

## Compliance
- SOC 2 in scope. SSO for all users, encryption at rest (KMS) and in transit, private workspace access, audit logs retained 1 year.
- Third-party data sharing: hashed domains only (see ADR 0003).
