# ADR 0001: Medallion lakehouse on Databricks with Unity Catalog

Status: Accepted

## Context
Usage events arrive at roughly 50M per day. Analysts need curated, deduplicated tables with predictable refresh and fine-grained access control.

## Decision
- Land events in S3 through Kinesis and Firehose; ingest with Auto Loader in a Delta Live Tables pipeline (bronze, silver with expectations).
- Build gold tables in a daily Databricks Workflow task.
- Govern all tables in Unity Catalog (`usage.core`, `usage.gold`); analysts get `SELECT` on gold only.
- Define pipelines and jobs as code with Databricks Asset Bundles.

## Consequences
- Clear lineage and replay from the landing bucket.
- Access control lives in Unity Catalog grants, not bucket policies.
- New external dependencies or egress paths must be reflected in the architecture artifacts.
