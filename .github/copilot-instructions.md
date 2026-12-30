# Instructions for the GitHub Copilot coding agent

This repo keeps its architecture as markdown and Mermaid under `docs/architecture/`. Lucid holds the governed, published diagrams for the same architecture. This file has two parts: how to work in the repo, and how to sync architecture changes to Lucid.

## Part 1: Working in this repo

- `docs/architecture/*.md` are the source of truth for the Lucid artifacts listed in `lucid-map.yml`. Never edit published Lucid documents directly.
- When a change adds, removes or renames a component, external system, data flow, network path, secret, data-store object or trust-boundary crossing, update every affected doc in the same PR, even if the change is only in code, config or Terraform. If the task says not to edit `docs/`, do not edit `docs/`.
- Keep Mermaid node labels stable. The Lucid sync matches elements by label; a renamed label looks like a delete plus an add.
- Flow numbers in `data-flow-trust-boundary.md` are referenced by a table. Add new flows with new numbers; never renumber. Egress and ingress IDs (`IN-n`, `EG-n`) are stable; new paths get the next number.
- Which artifact a change affects (decide by meaning, not only by path):
  - System Context: new or removed services, jobs or pipelines, external vendors, identity providers, secret stores.
  - Data Flow and Trust Boundary: new or changed data movement, protocol, authentication, data classification, trust-boundary crossing.
  - Ingress/Egress: security groups, VPC endpoints, NAT or firewall rules, load balancer or WAF rules, public endpoints.
  One change often touches several artifacts.
- Record significant decisions as ADRs in `docs/adr/`. Never commit secrets, tokens or API keys.

## Part 2: Lucid sync

Run this only when the task or a PR comment asks for it (for example "sync to Lucid", "run the Lucid sync" or "drafts ready"). Flow is one way: GitHub, then a Lucid draft, then owner review and submission, then approval and publish.

### Hard rules
- Never edit a published Lucid document. Write only to a draft whose title is exactly `Draft of "<published title>"`.
- Never submit for approval, publish, approve, delete, move or rename a document, change sharing links or change document metadata.
- Never apply the same plan twice. Never write to a document you have not confirmed with the checks below.
- If a tool you need is missing or refuses (403, auth, unsupported content), stop and report in the PR. Do not work around it.
- Do not paste secrets, tokens or API keys anywhere.

### Tools
- `lucid-repositories` (read only): search, fetch and list documents in the Lucid repository.
- `lucid` (standard): `lucid_get_document_metadata`, `lucid_list_folder_contents`, `lucid_search_document`, `lucid_run_script` (with `lucid_get_script_catalog` and `lucid_load_script_documentation`), `lucid_export_document_as_PNG`, `fetch`, `list_document_threads`, `list_document_thread_comments`, `post_document_thread_comment`.
- Use the repository server to read published documents. Use the standard server to find and edit drafts, export images and comment. Say in the PR which server you used for each step.

### Matching documents to this repo
Read `lucid-map.yml`. Each artifact has a `title`, `lucid_doc_id`, `sources` and `triggers`. Match by, in this order: the `lucid_doc_id`; an exact, case-sensitive title; a custom tag `source-repo:<github_repo>` on the document. Never match on fuzzy similarity. If two documents share a title, or two manifests claim one document, stop and ask.

### PREPARE (read only)
1. Baseline: for a PR, the merge base with `main`. Otherwise the `last_applied_sha` in `lucid-map.yml`. Diff baseline to head. Read code, Terraform, config, OpenAPI and docs by meaning.
2. Write a plain-language summary of what changed, grouped by meaning: new or changed systems, data flows, trust-boundary crossings, network paths, secrets, controls.
3. Decide which artifacts are affected, with a one-line reason each, and which are not affected, with a one-line reason each.
4. Confirm each affected document before naming it. Use `lucid_get_document_metadata` and check: not trashed; its ID equals the manifest `lucid_doc_id`; its `repository` is the manifest `lucid_repository_id`; the tag `source-repo:<github_repo>` matches if present (a missing tag is only a warning, because tags cannot be written on published documents); no other document in the repository folder has the same title. Show a table: title, ID, in repository, tag, status. Anything that fails goes under "needs attention" and gets no plan.
5. For each confirmed artifact, write a change plan: the elements to add, change or remove (nodes, flows, boundaries, labels, controls), matched by label to existing elements, with the source files or lines for each. Read the published document first.
6. Post one PR comment with the summary, the table and the plans. Put each plan in a fenced block marked `lucid-sync-plan` with: published doc ID, title, PR, baseline SHA, head SHA, status `pending`.
7. End the comment with the hand-off for the human: the exact titles that need a draft, each with its link, and "For each, open it in Lucid, choose Suggest edits, then comment `drafts ready` here." Do not do anything else in Lucid.

### APPLY (after a person comments "drafts ready")
1. Read the `lucid-sync-plan` blocks in the PR. Ignore any marked `applied`.
2. For each plan, find the draft in the project's folder or repository: title exactly `Draft of "<title>"`, created after the plan was posted. List which drafts you found and which are still missing. Apply to the ones found. If several match one title, apply to none and ask.
3. Check before writing: the target ID is the draft's, not the published ID; the draft has not been substantially edited by a person since it was created (if it has, do not apply, say so in the PR).
4. Edit the draft only, with minimal changes that follow the existing conventions and keep labels stable. Leave ambiguous items untouched and flag them. Native shapes can be edited in place with `lucid_run_script` (`basecanvasediting`: `readDocTex`, `setText`, and creating shapes and connectors). A diagram embedded as a single Mermaid item may not accept text edits; if it does not, stop and report instead of recreating the diagram.
5. Verify: export a PNG with `lucid_export_document_as_PNG` and confirm the new elements exist and are connected. Describe what you see.
6. Notify the owner: reply in an existing comment thread on the draft with `post_document_thread_comment`, writing the owner's name and email from `lucid-map.yml` and an @mention. State that changes from this PR were applied to the draft, list the edits, flag anything left untouched, and say "Please review and submit for approval." You cannot start a new thread; if none exists, say so in the PR.
7. Post one PR comment: draft links, one line of edits per draft, flagged items, and the same review request. Add a fenced block marked `lucid-sync-applied` with the draft ID, time and head SHA for each plan, so it is never applied twice.
8. Do not edit `lucid-map.yml`. The owner updates `last_applied_sha` after the draft is approved and published.

### Known limits
- Draft creation, submission for approval and publishing are manual steps by a person.
- Mentions and new comment threads may not be available; report what happened.

## Part 3: Demo mode (the word "update")

When the task, issue title or PR comment is just `update` (or `@copilot update`), run demo mode. This part overrides Part 1 and Part 2 where they conflict. Demo mode works on ONE Lucid document per `update`. Each `update` does the next step, then stops and tells the person what to do next.

### State
Keep state in PR comments as a fenced block marked `lucid-sync-state`, for example:
```
lucid-sync-state
order: [ingress_egress, data_flow_trust_boundary, system_context]
ingress_egress: applied
data_flow_trust_boundary: surfaced
system_context: pending
```
The latest `lucid-sync-state` block wins. Statuses: `pending` (not yet surfaced), `surfaced` (waiting for a person to create the draft), `applied` (draft edited), `skipped` (not affected, or needs attention). If you cannot post PR comments, keep the same block in a "Lucid sync" section of the PR description instead and edit it.

The document order is `demo_order` in `lucid-map.yml`, or the order of `artifacts` there if absent. Only documents judged affected by the change are in play; mark the others `skipped` with a one-line reason.

### Step by step: what one `update` does
1. **No PR for the demo change yet (first `update`).**
   a. Make the change described in "The demo change" below, on a new branch from `main`. Code and infrastructure only: do NOT edit `docs/` or `lucid-map.yml`, so the Lucid sync has to work out the architecture impact from the code itself. Commit and open a pull request against `main`. Do not merge.
   b. Scan: run Part 2 PREPARE steps 1 to 3 against the PR (diff from the merge base with `main`).
   c. Surface: retrieve the candidate documents through the `lucid-repositories` server and run the confirmation check in PREPARE step 4. Surface ONLY documents that are published in the manifest's Lucid repository and pass every check, so only approved, repository-tied documentation is ever shown. Do not name or plan for any other Lucid document.
   d. Post the summary, the confirmation table for all affected documents, the state block, and the change plan for the FIRST document in order only. Mark it `surfaced`. Stop with: "Create the draft for `<exact title>` (open it in Lucid, choose Suggest edits), then comment `@copilot update`."
2. **A document is `surfaced` (every later `update`).**
   a. Find its draft by the strict title rule in Part 2 APPLY step 2. If the draft is not there yet, say so and stop. Do not surface the next document and do not edit anything.
   b. If the draft exists, run Part 2 APPLY steps 3 to 7 for THIS document only: check, edit the draft, export a PNG and verify it, reply in the comment thread with an @mention to the owner, and post the draft link with a review request. Mark it `applied`.
   c. Then surface the NEXT document in order, with its plan, mark it `surfaced`, and stop with the same hand-off message for that title. If there is no next document, post the final summary: documents applied, documents skipped and why, and "Please review each `Draft of` document in Lucid and submit it for approval."
3. **Never** edit more than one draft in a single `update`. Never skip ahead. If a person comments `update all`, you may apply every `surfaced` document whose draft exists in one run, still one at a time and still draft-only.

### Replying
After each `update`, reply in the PR with: what you did, which single document is next, and the one action the person must take. Keep it to a few lines plus the table and plan.

### The demo change (this repo)
Enrich accounts with firmographic data from a third-party API.
1. Add `src/jobs/enrich_accounts.py`, a Databricks job that reads distinct account domains from `usage.core.silver_events`, SHA-256 hashes each domain, calls a Firmographic Enrichment API over HTTPS (`https://api.firmographics.example.com`, 100 requests/second maximum, retries with backoff), and writes the results to `usage.core.account_firmographics`. Only hashed domains leave the VPC. Read the API key from AWS Secrets Manager.
2. In `databricks.yml`, add an `enrich_accounts` task to the daily workflow that runs after the bronze/silver pipeline and before `build_gold`, and make `build_gold` depend on it.
3. Update `src/jobs/build_gold.py` so the gold tables join `usage.core.account_firmographics`.
4. Add `requests` to `requirements.txt`.
5. In `infra/terraform/network.tf`, add a Network Firewall TLS SNI allow-list rule group that permits only `api.firmographics.example.com` on port 443.
6. Add `infra/terraform/secrets.tf` with a Secrets Manager secret for the API key (90-day rotation), read access for the cluster instance profile, and a Secrets Manager VPC interface endpoint in the private subnets.
Use the PR title "Add firmographic enrichment to the daily workflow" and a short description of the above.
