# ADR 0002: Private workspace with back-end PrivateLink

Status: Accepted

## Context
The pipeline handles confidential partner data and is in scope for SOC 2. Compute must not traverse the public internet to reach the Databricks control plane.

## Decision
Deploy the workspace in a customer-managed VPC with back-end PrivateLink (REST API and secure cluster connectivity relay), no public IPs on clusters, and public access to the workspace disabled. S3 is reached through a gateway VPC endpoint. A NAT gateway with an allow-list is the only general internet egress path.

## Consequences
- Control-plane traffic is a TB2 to TB3 crossing over PrivateLink.
- Every other internet egress needs an `EG-n` entry, an owner and a security review.
