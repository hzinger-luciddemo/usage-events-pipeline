# Usage Events Pipeline - System Context

Partner applications send usage events to an ingestion service on AWS. Events are buffered through Kinesis and Firehose into S3, ingested by Databricks (Auto Loader) into Unity Catalog tables, enriched with third-party firmographic data, and served to analysts through a Databricks SQL warehouse and the BI tool.

```mermaid
flowchart LR
    PA["Partner Applications"] -->|"usage events over HTTPS"| ING
    DE["Data Engineers"] -->|"deploy bundles and operate workflows"| DBX
    AN["Analysts"] -->|"query curated tables"| BI
    subgraph PIPE["Usage Events Pipeline (AWS us-east-1)"]
        ING["Ingestion Service (ECS Fargate)"] -->|"events"| KDS[("Kinesis Data Stream")]
        KDS -->|"delivery"| FH["Data Firehose"]
        FH -->|"raw JSON files"| LND[("S3 Landing")]
        LND -->|"Auto Loader"| DBX["Databricks Workspace (compute plane)"]
        DBX -->|"Delta pipelines and jobs"| UC[("Unity Catalog: bronze, silver, gold")]
        UC -->|"curated tables"| WH["Databricks SQL Warehouse"]
        UC -->|"silver accounts"| ENR["Enrichment Task (Databricks Workflow)"]
        ENR -->|"enriched accounts"| UC
        SEC[("AWS Secrets Manager")] -->|"API key"| ENR
    end
    ENR -->|"hashed domains over HTTPS"| FIRM["Firmographic Enrichment API (third party)"]
    WH -->|"read-only SQL"| BI["BI Tool"]
    OKTA["Okta SSO"] -->|"authenticates users"| DBX
    OKTA -->|"authenticates users"| BI
    DBX -->|"secure cluster connectivity (PrivateLink)"| CP["Databricks Control Plane"]
```

## Components
- **Ingestion Service (ECS Fargate)**: `src/ingestion/`, `infra/terraform/ingestion.tf`.
- **Kinesis Data Stream, Data Firehose, S3 Landing**: buffering and landing of raw events.
- **Databricks Workspace (compute plane)**: classic compute in the VPC running the DLT pipeline and the daily workflow (`databricks.yml`).
- **Unity Catalog**: catalog `usage`, schemas `core` and `gold`.
- **Enrichment Task (Databricks Workflow)** (new, PR #17): `src/jobs/enrich_accounts.py`; calls the Firmographic Enrichment API.
- **AWS Secrets Manager** (new, PR #17): enrichment API key, 90-day rotation (`infra/terraform/secrets.tf`).
- **Databricks SQL Warehouse**: read-only serving to the BI tool.
- **Databricks Control Plane**: Databricks-managed; reached over PrivateLink.

## External systems
Partner Applications, BI Tool, Okta SSO, Databricks Control Plane, Firmographic Enrichment API (new, PR #17).
