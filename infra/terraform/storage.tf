resource "aws_kms_key" "lake" {
  description         = "Usage events lakehouse CMK"
  enable_key_rotation = true
}

locals {
  buckets = ["landing", "uc-root", "workspace-root"]
}

resource "aws_s3_bucket" "landing" {
  bucket = "acme-usage-landing"
}

resource "aws_s3_bucket" "uc_root" {
  bucket = "acme-usage-uc-root"
}

resource "aws_s3_bucket" "workspace_root" {
  bucket = "acme-usage-workspace-root"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "all" {
  for_each = {
    landing        = aws_s3_bucket.landing.id
    uc_root        = aws_s3_bucket.uc_root.id
    workspace_root = aws_s3_bucket.workspace_root.id
  }
  bucket = each.value
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.lake.arn
    }
  }
}

# Cluster instance profile: Unity Catalog governs table access, this role only needs the S3 paths
resource "aws_iam_role" "databricks_job" {
  name               = "usage-events-job"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

resource "aws_iam_role_policy" "job_s3" {
  role = aws_iam_role.databricks_job.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject", "s3:PutObject", "s3:ListBucket"]
      Resource = [aws_s3_bucket.landing.arn, "${aws_s3_bucket.landing.arn}/*", aws_s3_bucket.uc_root.arn, "${aws_s3_bucket.uc_root.arn}/*"]
    }]
  })
}
