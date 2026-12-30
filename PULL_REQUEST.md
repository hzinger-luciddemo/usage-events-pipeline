# PR #17: Add firmographic enrichment to the daily workflow

## Summary
Adds a third-party Firmographic Enrichment API to the pipeline.

- New `enrich_accounts` Databricks Workflow task between the bronze/silver pipeline and `build_gold` (`src/jobs/enrich_accounts.py`, `databricks.yml`); gold now joins the enriched table.
- New egress from the VPC to the API over HTTPS: Network Firewall TLS SNI allow-list (one host) and the NAT gateway, 100 req/s (`infra/terraform/network.tf`).
- New Secrets Manager secret for the API key with 90-day rotation, read by the cluster instance profile, with a Secrets Manager interface endpoint (`infra/terraform/secrets.tf`).
- Only SHA-256 hashed domains leave the VPC. New dependency: `requests`.
- ADR 0003 records the decision.

## Changed files
- `src/jobs/enrich_accounts.py` (new), `src/jobs/build_gold.py`
- `databricks.yml`, `requirements.txt`
- `infra/terraform/secrets.tf` (new), `infra/terraform/network.tf`
- `docs/adr/0003-firmographic-enrichment.md` (new)
- `docs/architecture/system-context.md`, `data-flow-trust-boundary.md`, `ingress-egress.md`, `product-card.md`

## Architecture impact (by meaning, not by file)
- **System Context**: new external system, new Enrichment Task, new secret store.
- **Data Flow and Trust Boundary**: new flows 10, 11, 12a-c, 13; new TB2 to TB1 crossing; new controls. No existing flow changes.
- **Ingress/Egress**: new egress EG-5 (Network Firewall allow-list plus NAT) and EG-6 (Secrets Manager endpoint).
