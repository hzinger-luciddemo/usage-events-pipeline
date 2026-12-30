# Guidance for AI agents working in this repo

## Architecture artifacts
- `docs/architecture/*.md` are the source of truth for the Lucid artifacts in `lucid-map.yml`. Never edit published Lucid documents directly.
- When a change adds, removes or renames a component, external system, data flow, network path, secret, Unity Catalog object or trust-boundary crossing, update every affected doc in the same PR, even if the change is only in code, `databricks.yml` or Terraform.
- Keep Mermaid node labels stable. The Lucid sync matches elements by label; a renamed label looks like a delete plus an add.
- Flow numbers in `data-flow-trust-boundary.md` are referenced by the flow table. Add new flows with new numbers; never renumber.
- Egress and ingress IDs (`IN-n`, `EG-n`) in `ingress-egress.md` are stable. New paths get the next number.

## What triggers which artifact
- System Context: new or removed services, Databricks jobs or pipelines, external vendors, identity providers, secret stores.
- Data Flow and Trust Boundary: new or changed data movement, protocol, authentication, Unity Catalog table or data classification, trust-boundary crossing.
- Ingress/Egress: security groups, VPC endpoints, NAT or firewall rules, load balancer or WAF rules, workspace network settings, public endpoints.
One change often touches several artifacts. Decide by meaning, not only by path.

## Conventions
- Databricks: all tables live in Unity Catalog under `usage.<layer>`; no DBFS or hive_metastore tables. Jobs are defined in `databricks.yml`, never in the UI.
- Python 3.11, type hints. Pipelines are idempotent and keyed by `event_id`.
- Terraform: every egress rule needs a comment naming the destination and owner.
- Record significant decisions as ADRs in `docs/adr/`.
