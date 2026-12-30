# Usage Events Pipeline - Ingress and Egress

Every network path into and out of the VPC for this pipeline. Sources: `infra/terraform/network.tf`, `ingestion.tf`, `databricks_workspace.tf`, `secrets.tf`. Lucid artifact: "Usage Events Pipeline - Ingress and Egress" (AWS-shape network diagram).

## Ingress
| ID | Source | Destination | Port / protocol | Control | Purpose |
|---|---|---|---|---|---|
| IN-1 | Partner Applications (internet) | ALB with WAF | 443 / HTTPS | WAF rate limit, TLS 1.2, partner API key | Event delivery |
| IN-2 | Analysts (BI Tool) | Databricks SQL warehouse | 443 / HTTPS | Okta SSO, IP allow-list, private access settings | Read-only queries |
| IN-3 | ALB | Ingestion Service (ECS Fargate) | 8080 / HTTP | Security group from ALB only | Forwarded requests |

## Egress
| ID | Source | Destination | Port / protocol | Control | Purpose |
|---|---|---|---|---|---|
| EG-1 | Databricks clusters | Databricks control plane | 443 and 6666 / HTTPS | Back-end PrivateLink (REST API, secure cluster connectivity relay) | Cluster management |
| EG-2 | Databricks clusters | S3 (Unity Catalog storage, landing) | 443 / HTTPS | S3 gateway VPC endpoint (no internet path) | Lake storage |
| EG-3 | Ingestion Service | Kinesis Data Stream | 443 / HTTPS | Kinesis interface endpoint, IAM task role | Event publishing |
| EG-4 | Databricks clusters | Package mirrors, Databricks artifact repos | 443 / HTTPS | NAT gateway, allow-listed hosts | Libraries and runtime artifacts |
| EG-5 | Enrichment Task (Databricks clusters) | api.firmographics.example.com (third party) | 443 / HTTPS | Network Firewall TLS SNI allow-list, NAT gateway, 100 req/s, hashed domains only | Firmographic enrichment (PR #17) |
| EG-6 | Databricks clusters | AWS Secrets Manager | 443 / HTTPS | Secrets Manager interface endpoint, IAM instance profile | Read enrichment API key (PR #17) |

## Rules
- No other internet egress is permitted from private subnets.
- New egress requires a row here, a named owner and a security review.
