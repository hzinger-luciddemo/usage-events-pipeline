# API key for the Firmographic Enrichment API (EG-5). Owner: data-platform
resource "aws_secretsmanager_secret" "firmographic_api_key" {
  name        = "usage-events/firmographic-api-key"
  description = "Firmographic Enrichment API key"
  kms_key_id  = aws_kms_key.lake.arn
}

resource "aws_secretsmanager_secret_rotation" "firmographic_api_key" {
  secret_id           = aws_secretsmanager_secret.firmographic_api_key.id
  rotation_lambda_arn = aws_lambda_function.rotate_api_key.arn

  rotation_rules {
    automatically_after_days = 90
  }
}

# Cluster instance profile may read only this secret
resource "aws_iam_role_policy" "job_read_firmographic_secret" {
  role = aws_iam_role.databricks_job.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = [aws_secretsmanager_secret.firmographic_api_key.arn]
    }]
  })
}

# Secrets Manager is reached through an interface endpoint, not the internet
resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.data_plane.id
  service_name        = "com.amazonaws.${local.region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private_databricks[*].id
  security_group_ids  = [aws_security_group.privatelink.id]
  private_dns_enabled = true
}
