# Usage Events Pipeline - Data Flow and Trust Boundaries

Trust boundaries: **TB1** Internet / external parties. **TB2** Acme AWS VPC (private data plane). **TB3** Databricks control plane (Databricks-managed AWS account).

```mermaid
flowchart LR
    subgraph TB1["TB1 - Internet / External"]
        PA["Partner Applications"]
        AN["Analysts (BI Tool)"]
        FIRM["Firmographic Enrichment API"]
    end
    subgraph TB2["TB2 - Acme AWS VPC (private)"]
        ING["Ingestion Service (ECS Fargate)"]
        KDS[("Kinesis Data Stream")]
        FH["Data Firehose"]
        LND[("S3 Landing")]
        DBX["Databricks Compute (clusters)"]
        UC[("Unity Catalog Delta tables")]
        WH["Databricks SQL Warehouse"]
        ENR["Enrichment Task (Databricks job)"]
        SEC[("AWS Secrets Manager")]
        NAT["NAT Gateway + Network Firewall (allow-list)"]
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
    UC -->|"Flow 10: read silver accounts"| ENR
    SEC -->|"Flow 11: enrichment API key"| ENR
    ENR -->|"Flow 12a: hashed domains, 100 req/s"| NAT
    NAT -->|"Flow 12b: HTTPS TLS 1.2 egress, TB2 to TB1"| FIRM
    FIRM -->|"Flow 12c: firmographic attributes"| NAT
    ENR -->|"Flow 13: enriched accounts to silver"| UC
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
| 9 | Databricks Compute | Databricks Control Plane | Cluster control, metadata (**TB2 to TB3**) | Internal | PrivateLink, TLS | Workspace token, secure cluster connectivity |
| 10 | Unity Catalog tables | Enrichment Task | Account ids and domains (silver_accounts) | Internal | Internal | Unity Catalog grants |
| 11 | AWS Secrets Manager | Enrichment Task | Enrichment API key | Restricted | AWS API over TLS (interface endpoint) | IAM instance profile |
| 12a | Enrichment Task | NAT Gateway + Network Firewall | SHA-256 hashed domains | Internal | HTTPS | n/a |
| 12b | NAT Gateway + Network Firewall | Firmographic Enrichment API | Hashed domains (**TB2 to TB1**) | Internal | HTTPS, TLS 1.2, allow-listed host | Vendor API key |
| 12c | Firmographic Enrichment API | NAT Gateway + Network Firewall | Firmographic attributes | Internal | HTTPS | n/a |
| 13 | Enrichment Task | Unity Catalog tables | Enriched accounts (silver_enriched_accounts) | Internal | Internal | Unity Catalog grants |

## Controls
- TLS 1.2 on all TB1 to TB2 crossings; WAF and API key on ingestion.
- All S3 buckets and the Kinesis stream encrypted with a KMS customer-managed key.
- Workspace is private; control plane reached only over PrivateLink; no public IPs on clusters.
- Analysts have read-only access to the `gold` schema only (Unity Catalog grants, Okta SSO).
- Enrichment egress only through the Network Firewall (TLS SNI allow-list, one host) and NAT gateway, rate limited to 100 req/s.
- Only hashed domains leave the VPC; no usage events or user identifiers are sent to the third party.
- Enrichment API key in Secrets Manager with 90-day rotation; read only by the cluster instance profile.
