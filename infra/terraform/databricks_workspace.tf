# Databricks workspace on AWS: customer-managed VPC, back-end PrivateLink, customer-managed keys.
# Provider: databricks.mws (account level)

resource "databricks_mws_credentials" "this" {
  provider         = databricks.mws
  account_id       = var.databricks_account_id
  credentials_name = "acme-usage-cross-account"
  role_arn         = aws_iam_role.databricks_cross_account.arn
}

resource "databricks_mws_storage_configurations" "root" {
  provider                   = databricks.mws
  account_id                 = var.databricks_account_id
  storage_configuration_name = "acme-usage-root"
  bucket_name                = aws_s3_bucket.workspace_root.bucket
}

resource "databricks_mws_vpc_endpoint" "rest" {
  provider            = databricks.mws
  account_id          = var.databricks_account_id
  aws_vpc_endpoint_id = aws_vpc_endpoint.databricks_rest.id
  vpc_endpoint_name   = "usage-rest"
  region              = local.region
}

resource "databricks_mws_vpc_endpoint" "relay" {
  provider            = databricks.mws
  account_id          = var.databricks_account_id
  aws_vpc_endpoint_id = aws_vpc_endpoint.databricks_relay.id
  vpc_endpoint_name   = "usage-relay"
  region              = local.region
}

resource "databricks_mws_networks" "this" {
  provider           = databricks.mws
  account_id         = var.databricks_account_id
  network_name       = "acme-usage-network"
  vpc_id             = aws_vpc.data_plane.id
  subnet_ids         = aws_subnet.private_databricks[*].id
  security_group_ids = [aws_security_group.databricks_workers.id]
  vpc_endpoints {
    dataplane_relay = [databricks_mws_vpc_endpoint.relay.vpc_endpoint_id]
    rest_api        = [databricks_mws_vpc_endpoint.rest.vpc_endpoint_id]
  }
}

resource "databricks_mws_private_access_settings" "this" {
  provider                     = databricks.mws
  account_id                   = var.databricks_account_id
  private_access_settings_name = "usage-private-access"
  region                       = local.region
  public_access_enabled        = false # workspace UI and API reachable only through approved networks
}

resource "databricks_mws_workspaces" "prod" {
  provider                   = databricks.mws
  account_id                 = var.databricks_account_id
  workspace_name             = "acme-prod"
  aws_region                 = local.region
  credentials_id             = databricks_mws_credentials.this.credentials_id
  storage_configuration_id   = databricks_mws_storage_configurations.root.storage_configuration_id
  network_id                 = databricks_mws_networks.this.network_id
  private_access_settings_id = databricks_mws_private_access_settings.this.private_access_settings_id
  pricing_tier               = "ENTERPRISE"
}
