locals {
  default_sg_egress_ports = [443, 3306, 6666]
  sg_egress_ports         = toset(concat(local.default_sg_egress_ports, var.external_security_group_egress_ports))
  sg_ingress_protocol     = ["tcp", "udp"]
  sg_egress_protocol      = ["tcp", "udp"]

  # Key by availability_zone so reordering/removing a subnet doesn't recreate others
  subnets_map = { for s in var.subnets : s.availability_zone => s }

  vpc_id = var.create_vpc ? aws_vpc.this[0].id : var.vpc_id
  igw_id = var.create_vpc ? aws_internet_gateway.this[0].id : data.aws_internet_gateway.default[0].id

  nat_azs = var.single_nat_gateway ? [var.subnets[0].availability_zone] : keys(local.subnets_map)

  all_endpoints = {
    s3 = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = [for _, v in aws_route_table.databricks_main_route_tables : v.id]
      tags = merge(var.default_tags, {
        Name = "${var.resource_prefix}-${var.workspace}-s3-vpc-endpoint"
      })
    }

    kinesis-streams = {
      service             = "kinesis-streams"
      private_dns_enabled = true
      subnet_ids          = [for _, v in aws_subnet.databricks_subnets : v.id]
      tags = merge(var.default_tags, {
        Name = "${var.resource_prefix}-${var.workspace}-kinesis-vpc-endpoint"
      })
    }

    sts = {
      service             = "sts"
      private_dns_enabled = true
      subnet_ids          = [for _, v in aws_subnet.databricks_subnets : v.id]
      tags = merge(var.default_tags, {
        Name = "${var.resource_prefix}-${var.workspace}-sts-vpc-endpoint"
      })
    }
  }
}

# Optional: Create a new VPC and Internet Gateway when create_vpc = true
resource "aws_vpc" "this" {
  count = var.create_vpc ? 1 : 0

  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-vpc"
  })
}

resource "aws_internet_gateway" "this" {
  count = var.create_vpc ? 1 : 0

  vpc_id = aws_vpc.this[0].id

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-igw"
  })
}

data "aws_internet_gateway" "default" {
  count = var.create_vpc ? 0 : 1

  filter {
    name   = "attachment.vpc-id"
    values = [var.vpc_id]
  }
}

# Security group for Databricks compute clusters (self-referencing + required outbound ports)
resource "aws_security_group" "this" {
  name        = "${var.resource_prefix}-${var.workspace}"
  description = "Security group for Databricks"
  vpc_id      = local.vpc_id

  dynamic "ingress" {
    for_each = local.sg_ingress_protocol
    content {
      from_port = 0
      to_port   = 65535
      protocol  = ingress.value
      self      = true
    }
  }

  dynamic "ingress" {
    for_each = var.external_security_groups_to_allow_ingress_from
    content {
      from_port       = 2200
      to_port         = 2200
      protocol        = "tcp"
      security_groups = [ingress.value]
    }
  }

  dynamic "egress" {
    for_each = local.sg_egress_protocol
    content {
      from_port       = 0
      to_port         = 65535
      protocol        = egress.value
      self            = true
      security_groups = var.internal_security_groups_to_allow_egress_to
    }
  }

  dynamic "egress" {
    for_each = local.sg_egress_ports
    content {
      from_port   = egress.value
      to_port     = egress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  tags = var.default_tags
}

# Private subnets where Databricks compute clusters run
resource "aws_subnet" "databricks_subnets" {
  for_each = local.subnets_map

  vpc_id            = local.vpc_id
  cidr_block        = each.value.main_subnet_cidr_block
  availability_zone = each.value.availability_zone

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-main-subnet-${each.value.availability_zone}"
  })
}

# Public subnets hosting NAT Gateways for outbound internet access
resource "aws_subnet" "databricks_nat_subnets" {
  for_each = local.subnets_map

  vpc_id            = local.vpc_id
  cidr_block        = each.value.nat_subnet_cidr_block
  availability_zone = each.value.availability_zone

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-NAT-gateway-subnet-${each.value.availability_zone}"
  })
}

resource "aws_eip" "databricks_nat_gateways_eips" {
  for_each = toset(local.nat_azs)

  domain = "vpc"

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-NAT-gateway-EIP-${each.key}"
  })
}

resource "aws_nat_gateway" "databricks_nat_gateways" {
  for_each = toset(local.nat_azs)

  subnet_id         = aws_subnet.databricks_nat_subnets[each.key].id
  allocation_id     = aws_eip.databricks_nat_gateways_eips[each.key].id
  connectivity_type = "public"

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-NAT-gateway-${each.key}"
  })
}

# Route tables: private subnets -> NAT Gateway; NAT subnets -> Internet Gateway
resource "aws_route_table" "databricks_main_route_tables" {
  for_each = local.subnets_map

  vpc_id = local.vpc_id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = var.single_nat_gateway ? aws_nat_gateway.databricks_nat_gateways[var.subnets[0].availability_zone].id : aws_nat_gateway.databricks_nat_gateways[each.key].id
  }

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-main-route-table-${each.value.availability_zone}"
  })
}

resource "aws_route_table" "databricks_nat_route_tables" {
  for_each = local.subnets_map

  vpc_id = local.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = local.igw_id
  }

  tags = merge(var.default_tags, {
    Name = "${var.resource_prefix}-${var.workspace}-nat-route-table-${each.value.availability_zone}"
  })
}

resource "aws_route_table_association" "databricks_main_route_tables_associations" {
  for_each = local.subnets_map

  subnet_id      = aws_subnet.databricks_subnets[each.key].id
  route_table_id = aws_route_table.databricks_main_route_tables[each.key].id
}

resource "aws_route_table_association" "databricks_nat_route_tables_associations" {
  for_each = local.subnets_map

  subnet_id      = aws_subnet.databricks_nat_subnets[each.key].id
  route_table_id = aws_route_table.databricks_nat_route_tables[each.key].id
}

# Optional VPC endpoints (S3 Gateway, STS, Kinesis) to keep AWS traffic private
module "vpc_endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "~> 5.0"

  vpc_id             = local.vpc_id
  security_group_ids = [aws_security_group.this.id]

  endpoints = { for k, v in local.all_endpoints : k => v if try(var.vpc_endpoints[k], false) }

  tags = var.default_tags
}
