# Ingestion path: ALB + WAF -> ECS Fargate -> Kinesis -> Firehose -> S3 landing

resource "aws_lb" "ingest" {
  name               = "usage-events-ingest"
  load_balancer_type = "application"
  subnets            = aws_subnet.public[*].id
  security_groups    = [aws_security_group.alb.id]
}

resource "aws_wafv2_web_acl_association" "ingest" {
  resource_arn = aws_lb.ingest.arn
  web_acl_arn  = aws_wafv2_web_acl.ingest.arn
}

resource "aws_security_group" "alb" {
  name   = "usage-events-alb"
  vpc_id = aws_vpc.data_plane.id

  # IN-1: partner applications over the internet
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "ingestion" {
  name   = "usage-events-ingestion"
  vpc_id = aws_vpc.data_plane.id

  # IN-3: only the ALB can reach the tasks
  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
}

resource "aws_ecs_service" "ingestion" {
  name            = "usage-events-ingestion"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.ingestion.arn
  desired_count   = 3
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = aws_subnet.private_ingest[*].id
    security_groups = [aws_security_group.ingestion.id]
  }
}

resource "aws_kinesis_stream" "events" {
  name             = "usage-events"
  shard_count      = 4
  retention_period = 48
  encryption_type  = "KMS"
  kms_key_id       = aws_kms_key.lake.arn
}

resource "aws_kinesis_firehose_delivery_stream" "landing" {
  name        = "usage-events-to-landing"
  destination = "extended_s3"

  kinesis_source_configuration {
    kinesis_stream_arn = aws_kinesis_stream.events.arn
    role_arn           = aws_iam_role.firehose.arn
  }

  extended_s3_configuration {
    role_arn           = aws_iam_role.firehose.arn
    bucket_arn         = aws_s3_bucket.landing.arn
    prefix             = "events/"
    kms_key_arn        = aws_kms_key.lake.arn
    buffering_size     = 64
    buffering_interval = 120
  }
}
