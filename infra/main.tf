
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-demo-vffbs30i"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-demo-vffbs30i"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "random_string" "suffix" {
  length  = 16
  special = false
  upper   = false
}

locals {
  name_suffix = random_string.suffix.result

  bucket_names = {
    scripts = "demo-scripts-${local.name_suffix}"
    temp    = "demo-temp-${local.name_suffix}"
    output  = "demo-output-${local.name_suffix}"
  }

  db_identifier = "demo-rds-${local.name_suffix}"
  vpc_cidr      = "10.20.0.0/16"
  public_cidr   = "10.20.0.0/24"
  private_cidr  = "10.20.1.0/24"
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "demo" {
  cidr_block           = local.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "demo-vpc-${local.name_suffix}"
  }
}

resource "aws_internet_gateway" "demo" {
  vpc_id = aws_vpc.demo.id

  tags = {
    Name = "demo-igw-${local.name_suffix}"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.demo.id
  cidr_block              = local.public_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "demo-public-subnet-${local.name_suffix}"
  }
}

resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.demo.id
  cidr_block        = local.private_cidr
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "demo-private-subnet-${local.name_suffix}"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.demo.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.demo.id
  }

  tags = {
    Name = "demo-public-rt-${local.name_suffix}"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "rds" {
  name        = "demo-rds-sg-${local.name_suffix}"
  description = "Allow controlled access to RDS from approved AWS resources"
  vpc_id      = aws_vpc.demo.id

  ingress {
    description = "PostgreSQL from within VPC"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.demo.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "demo-rds-sg-${local.name_suffix}"
  }
}

resource "aws_db_subnet_group" "demo" {
  name       = "demo-db-subnet-group-${local.name_suffix}"
  subnet_ids = [aws_subnet.public.id, aws_subnet.private.id]

  tags = {
    Name = "demo-db-subnet-group-${local.name_suffix}"
  }
}

resource "aws_s3_bucket" "scripts" {
  bucket = local.bucket_names.scripts
}

resource "aws_s3_bucket" "temp" {
  bucket = local.bucket_names.temp
}

resource "aws_s3_bucket" "output" {
  bucket = local.bucket_names.output
}

resource "aws_iam_role" "pipeline" {
  name = "demo-pipeline-role-${local.name_suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "pipeline_s3_access" {
  name = "demo-pipeline-s3-policy-${local.name_suffix}"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ScriptsBucketAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.scripts.arn,
          "${aws_s3_bucket.scripts.arn}/*"
        ]
      },
      {
        Sid    = "TempBucketAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "s3:DeleteObject"
        ]
        Resource = [
          aws_s3_bucket.temp.arn,
          "${aws_s3_bucket.temp.arn}/*"
        ]
      },
      {
        Sid    = "OutputBucketAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.output.arn,
          "${aws_s3_bucket.output.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "pipeline_s3_access" {
  role       = aws_iam_role.pipeline.name
  policy_arn = aws_iam_policy.pipeline_s3_access.arn
}

resource "aws_iam_role" "rds_monitoring" {
  name = "demo-rds-monitoring-role-${local.name_suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "rds_s3_read" {
  name = "demo-rds-s3-read-policy-${local.name_suffix}"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadScriptsBucket"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.scripts.arn,
          "${aws_s3_bucket.scripts.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "rds_s3_read" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = aws_iam_policy.rds_s3_read.arn
}

resource "aws_db_instance" "demo" {
  identifier                 = local.db_identifier
  allocated_storage          = 20
  instance_class             = "db.t3.micro"
  engine                     = "postgres"
  engine_version             = "16.3"
  username                   = var.db_username
  password                   = var.db_password
  db_name                    = var.db_name
  parameter_group_name       = "default.postgres16"
  db_subnet_group_name       = aws_db_subnet_group.demo.name
  vpc_security_group_ids     = [aws_security_group.rds.id]
  publicly_accessible        = false
  storage_encrypted          = true
  skip_final_snapshot        = true
  apply_immediately          = true
  auto_minor_version_upgrade = true
  backup_retention_period    = 0
  deletion_protection        = false
  multi_az                   = false
  monitoring_interval        = 0
}
