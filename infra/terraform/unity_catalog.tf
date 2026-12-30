# Unity Catalog: one metastore, one catalog `usage` with schemas core and gold.

resource "databricks_metastore" "this" {
  provider      = databricks.mws
  name          = "acme-usage-metastore"
  region        = local.region
  storage_root  = "s3://${aws_s3_bucket.uc_root.bucket}/metastore"
  force_destroy = false
}

resource "databricks_metastore_assignment" "prod" {
  provider     = databricks.mws
  metastore_id = databricks_metastore.this.id
  workspace_id = databricks_mws_workspaces.prod.workspace_id
}

resource "databricks_storage_credential" "uc" {
  name = "usage-uc-credential"
  aws_iam_role {
    role_arn = aws_iam_role.unity_catalog.arn
  }
}

resource "databricks_external_location" "landing" {
  name            = "usage-landing"
  url             = "s3://${aws_s3_bucket.landing.bucket}/events/"
  credential_name = databricks_storage_credential.uc.id
  read_only       = true
}

resource "databricks_catalog" "usage" {
  name    = "usage"
  comment = "Usage events lakehouse"
}

resource "databricks_schema" "core" {
  catalog_name = databricks_catalog.usage.name
  name         = "core"
  comment      = "Bronze and silver tables (Delta Live Tables)"
}

resource "databricks_schema" "gold" {
  catalog_name = databricks_catalog.usage.name
  name         = "gold"
  comment      = "Curated tables for analysts"
}

# Analysts get read-only access to gold only
resource "databricks_grants" "gold_analysts" {
  schema = databricks_schema.gold.id
  grant {
    principal  = "analysts"
    privileges = ["USE_SCHEMA", "SELECT"]
  }
}
