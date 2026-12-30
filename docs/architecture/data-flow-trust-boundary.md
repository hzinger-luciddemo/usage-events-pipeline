# Usage Events Pipeline - Data Flow and Trust Boundaries

Trust boundaries: **TB1** Internet / external parties. **TB2** Acme AWS VPC (private data plane). **TB3** Databricks control plane (Databricks-managed AWS account).

```mermaid
flowchart LR
    subgraph TB1["TB1 - Internet / External"]
        PA["Partner Applications"]
        AN["Analysts (BI Tool)"]
    end
    subgraph TB2["TB2 - Acme AWS VPC (private)"]
        ING["Ingestion Service (ECS Fargate)"]
        KDS[("Kinesis Data Stream")]
        FH["Data Firehose"]
        LND[("S3 Landing")]
        DBX["Databricks Compute (clusters)"]
        UC[("Unity Catalog Delta tables")]
        WH["Databricks SQL Warehouse"]
    end
    subgraph TB3["TB3 - Databricks Control Plane"]
        CP["Databricks Control Plane (workspace and metastore)"]
    end
    PA -->|"Flow 1: usage events, HTTPS TLS 1.2, API key"| ING
    ING -->|"Flow 2: put records, IAM"| KDS
    KDS -->|"Flow 3: delivery"| FH
    FH -->|"Flow 4: raw JSON files, KMS encrypted"| LND
    LND -->|"Flow 5: Auto Loader ingest to bronze"| DBX
    DBX -->|"Flow 6: bronze, silver, gold Delta writes"| UC
    UC -->|"Flow 7: curated tables"| WH
    WH -->|"Flow 8: read-only SQL, HTTPS, SSO"| AN
    DBX -->|"Flow 9: cluster control and metadata, PrivateLink TLS"| CP
```

## Flow table
| Flow | From | To | Data | Classification | Protocol | AuthN |
|---|---|---|---|---|---|---|
| 1 | Partner Applications | Ingestion Service | Usage events | Confidential | HTTPS, TLS 1.2 | Partner API key |
| 2 | Ingestion Service | Kinesis Data Stream | Events | Confidential | AWS API over TLS | IAM task role |
| 3 | Kinesis Data Stream | Data Firehose | Events | Confidential | AWS internal | IAM role |
| 4 | Data Firehose | S3 Landing | Raw JSON files | Confidential | AWS internal, KMS | IAM role |
| 5 | S3 Landing | Databricks Compute | Raw files (Auto Loader) | Confidential | S3 via gateway endpoint | Unity Catalog external location |
| 6 | Databricks Compute | Unity Catalog tables | Delta writes (bronze, silver, gold) | Confidential / Internal | S3 via gateway endpoint | Unity Catalog grants |
| 7 | Unity Catalog tables | Databricks SQL Warehouse | Curated gold tables | Internal | Internal | Unity Catalog grants |
| 8 | Databricks SQL Warehouse | Analysts (BI Tool) | Query results | Internal | HTTPS, TLS 1.2 | Okta SSO |
| 9 | Databricks Compute | Databricks Control Plane | Cluster control, job and table metadata (**TB2 to TB3**) | Internal | PrivateLink, TLS | Workspace token, secure cluster connectivity |

## Controls
- TLS 1.2 on all TB1 to TB2 crossings; WAF and API key on ingestion.
- All S3 buckets and the Kinesis stream encrypted with a KMS customer-managed key.
- Workspace is private (no public access); control plane reached only over PrivateLink; no public IPs on clusters.
- Analysts have read-only access to the `gold` schema only, enforced by Unity Catalog grants and Okta SSO.
