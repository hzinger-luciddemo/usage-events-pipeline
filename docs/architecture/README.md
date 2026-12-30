# Architecture artifacts

Standard artifacts for a data pipeline. Source docs here; governed copies in Lucid.

| Artifact | Source doc | Lucid template | Form in Lucid | Status |
|---|---|---|---|---|
| Product Card | `product-card.md` | Product Card | none | Markdown only |
| System Context | `system-context.md` | System Context | Mermaid diagram | Synced to Lucid |
| Data Flow and Trust Boundary | `data-flow-trust-boundary.md` | Data Flow and Trust Boundary | Mermaid diagram | Synced to Lucid |
| Ingress / Egress | `ingress-egress.md` | Ingress/Egress | AWS-shape network diagram | Synced to Lucid |

Not yet required: authentication workflow, pipeline phases.

## Review flow
1. Change lands in GitHub (code, `databricks.yml`, Terraform or docs).
2. Affected artifacts are identified (`lucid-map.yml` triggers and `CLAUDE.md`).
3. A Lucid draft of each affected artifact is created and updated.
4. The owner reviews, submits for approval and publishes. Nothing is published automatically.
