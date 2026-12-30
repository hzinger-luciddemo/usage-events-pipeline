locals {
  region = "us-east-1"
}

resource "aws_vpc" "data_plane" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "acme-usage-events" }
}

resource "aws_subnet" "public" {
  count             = 2
  vpc_id            = aws_vpc.data_plane.id
  cidr_block        = cidrsubnet(aws_vpc.data_plane.cidr_block, 8, count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]
}

resource "aws_subnet" "private_ingest" {
  count             = 2
  vpc_id            = aws_vpc.data_plane.id
  cidr_block        = cidrsubnet(aws_vpc.data_plane.cidr_block, 8, 10 + count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]
}

resource "aws_subnet" "private_databricks" {
  count             = 2
  vpc_id            = aws_vpc.data_plane.id
  cidr_block        = cidrsubnet(aws_vpc.data_plane.cidr_block, 8, 20 + count.index)
  availability_zone = data.aws_availability_zones.available.names[count.index]
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.data_plane.id
}

resource "aws_nat_gateway" "egress" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id
}

# EG-2: S3 never leaves the AWS network (gateway endpoint)
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.data_plane.id
  service_name      = "com.amazonaws.${local.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]
}

# EG-1: Databricks back-end PrivateLink (REST API and secure cluster connectivity relay)
resource "aws_vpc_endpoint" "databricks_rest" {
  vpc_id              = aws_vpc.data_plane.id
  service_name        = var.databricks_rest_endpoint_service
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private_databricks[*].id
  security_group_ids  = [aws_security_group.privatelink.id]
  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "databricks_relay" {
  vpc_id              = aws_vpc.data_plane.id
  service_name        = var.databricks_relay_endpoint_service
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private_databricks[*].id
  security_group_ids  = [aws_security_group.privatelink.id]
  private_dns_enabled = true
}

# EG-3: Kinesis interface endpoint for the ingestion service
resource "aws_vpc_endpoint" "kinesis" {
  vpc_id              = aws_vpc.data_plane.id
  service_name        = "com.amazonaws.${local.region}.kinesis-streams"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private_ingest[*].id
  security_group_ids  = [aws_security_group.ingestion.id]
  private_dns_enabled = true
}

resource "aws_networkfirewall_rule_group" "firmographics_egress" {
  name     = "firmographics-egress"
  capacity = 100
  type     = "STATEFUL"

  rule_group {
    rules_source {
      rules_string = <<-EOT
        pass tls $HOME_NET any -> $EXTERNAL_NET 443 (tls.sni; content:"api.firmographics.example.com"; endswith; sid:100001; rev:1;)
      EOT
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }
}

resource "aws_networkfirewall_firewall_policy" "firmographics_egress" {
  name = "firmographics-egress"

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_stateful_engine"]
    stateless_fragment_default_actions = ["aws:forward_to_stateful_engine"]
    stateful_default_actions           = ["aws:drop_strict"]

    stateful_engine_options {
      rule_order = "STRICT_ORDER"
    }

    stateful_rule_group_reference {
      resource_arn = aws_networkfirewall_rule_group.firmographics_egress.arn
      priority     = 100
    }
  }
}

resource "aws_security_group" "privatelink" {
  name   = "databricks-privatelink"
  vpc_id = aws_vpc.data_plane.id

  ingress {
    description     = "Databricks workers to PrivateLink endpoints"
    from_port       = 443
    to_port         = 6666
    protocol        = "tcp"
    security_groups = [aws_security_group.databricks_workers.id]
  }
}

resource "aws_security_group" "databricks_workers" {
  name   = "databricks-workers"
  vpc_id = aws_vpc.data_plane.id

  # Workers talk to each other
  ingress {
    from_port = 0
    to_port   = 65535
    protocol  = "tcp"
    self      = true
  }

  # EG-1: control plane over PrivateLink. Owner: data-platform
  egress {
    description     = "Databricks PrivateLink endpoints"
    from_port       = 443
    to_port         = 6666
    protocol        = "tcp"
    security_groups = [aws_security_group.privatelink.id]
  }

  # EG-4: package mirrors and Databricks artifact repos via NAT, allow-listed hosts. Owner: data-platform
  egress {
    description = "HTTPS via NAT, restricted by host allow-list"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
