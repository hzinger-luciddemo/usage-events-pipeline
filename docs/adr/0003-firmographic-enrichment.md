# ADR 0003: Enrich accounts with a third-party firmographic API

Status: Accepted (PR #17)

## Context
Analysts need company size and industry alongside usage. Building this data in-house is not practical.

## Decision
Add an `enrich_accounts` task to the daily Workflow, between the bronze/silver pipeline and `build_gold`. It reads `usage.core.silver_accounts`, calls the third-party Firmographic Enrichment API, and writes `usage.core.silver_enriched_accounts`; gold joins it. Only SHA-256 hashed domains are sent; no usage events or user identifiers leave the VPC. The API key lives in AWS Secrets Manager with 90-day rotation and is read through the cluster instance profile. Egress goes through the Network Firewall (TLS SNI allow-list, one host) and the NAT gateway at up to 100 requests per second.

## Consequences
- New external dependency and a new TB2 to TB1 egress path (EG-5).
- Architecture artifacts affected: System Context, Data Flow and Trust Boundary, Ingress/Egress.
- Vendor outage degrades enrichment only; gold keeps the previous enriched table.
