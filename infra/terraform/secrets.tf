variable "firmographics_rotation_lambda_arn" {
  description = "ARN of the vendor-aware Lambda that rotates the firmographic API key"
  type        = string
}

resource "aws_secretsmanager_secret" "firmographics_api_key" {
  name                    = "firmographics/api-key"
  description             = "API key for the firmographic enrichment job"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_rotation" "firmographics_api_key" {
  secret_id           = aws_secretsmanager_secret.firmographics_api_key.id
  rotation_lambda_arn = var.firmographics_rotation_lambda_arn

  rotation_rules {
    automatically_after_days = 90
  }
}

resource "aws_iam_role_policy" "firmographics_secret" {
  name = "usage-events-firmographics-secret"
  role = aws_iam_role.databricks_job.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = aws_secretsmanager_secret.firmographics_api_key.arn
    }]
  })
}

resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.data_plane.id
  service_name        = "com.amazonaws.${local.region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private_databricks[*].id
  security_group_ids  = [aws_security_group.privatelink.id]
  private_dns_enabled = true
}
