# usage-events-pipeline

Databricks lakehouse pipeline on AWS. Partner applications send product usage events to an ingestion service; events flow through Kinesis and Firehose to S3, are ingested by Auto Loader into Delta tables governed by Unity Catalog (bronze, silver, gold), and are served to analysts through a Databricks SQL warehouse and the BI tool.

- **Owner:** Data Platform (head of data)
- **Tier:** 2 (internal analytics)
- **Runtime:** Databricks on AWS (us-east-1), classic compute in the customer VPC with PrivateLink to the control plane
- **Deploy:** Databricks Asset Bundles (`databricks.yml`) and Terraform (`infra/terraform/`)

## Layout
| Path | What lives here |
|---|---|
| `src/ingestion/` | Ingestion Service (ECS Fargate): validates events, puts records on Kinesis |
| `src/pipelines/` | Delta Live Tables pipeline: Auto Loader bronze, silver with expectations |
| `src/jobs/` | Databricks Workflow task code (gold aggregation) |
| `databricks.yml` | Bundle: DLT pipeline, daily workflow, clusters, permissions |
| `infra/terraform/` | AWS (VPC, endpoints, NAT, ALB, ECS, Kinesis, Firehose, S3, KMS) and Databricks (workspace, Unity Catalog) |
| `docs/architecture/` | Architecture artifacts (source of truth for Lucid) |
| `docs/adr/` | Architecture decision records |
| `lucid-map.yml` | Maps each architecture doc to its governed Lucid artifact |

## Architecture docs and Lucid
Markdown in `docs/architecture/` is the source of truth. The governed diagrams in Lucid are updated one way: GitHub change, Lucid draft, owner review and approval, publish. See `CLAUDE.md`.
