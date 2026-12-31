provider "aws" {
  region = "ap-south-1"
}

variable "admin_cidr" {
  description = "Trusted IP range allowed to SSH, e.g. 203.0.113.10/32"
  type        = string
}

resource "aws_s3_bucket" "data" {
  # checkov:skip=CKV_AWS_18:Demo has no separate log bucket
  # checkov:skip=CKV_AWS_144:Cross-region replication not needed for a demo
  # checkov:skip=CKV2_AWS_61:No retention requirement in this demo
  # checkov:skip=CKV2_AWS_62:No event consumers in this demo
  bucket = "example-secure-bucket"
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket                  = aws_s3_bucket.data.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "data" {
  bucket = aws_s3_bucket.data.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

resource "aws_security_group" "web" {
  # checkov:skip=CKV2_AWS_5:No compute resource is deployed in this demo
  name        = "secure-sg"
  description = "SSH from a trusted range only"
  ingress {
    description = "Admin SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }
}
