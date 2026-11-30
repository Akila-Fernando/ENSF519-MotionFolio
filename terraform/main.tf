
terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "local" {}
}

provider "aws" {
  region = var.aws_region
}

resource "aws_security_group" "app" {
  name_prefix = "ensf519-final-app-"
  description = "ENSF519 final application server"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SSH from Jenkins"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.jenkins_sg_id]
  }

  ingress {
    description     = "Docker access from Jenkins"
    from_port       = 8090
    to_port         = 8090
    protocol        = "tcp"
    security_groups = [var.jenkins_sg_id]
  }

  ingress {
    description     = "Kubernetes access from Jenkins"
    from_port       = 30080
    to_port         = 30080
    protocol        = "tcp"
    security_groups = [var.jenkins_sg_id]
  }

  ingress {
    description = "Docker demonstration access"
    from_port   = 8090
    to_port     = 8090
    protocol    = "tcp"
    cidr_blocks = [var.demo_cidr]
  }

  ingress {
    description = "Kubernetes demonstration access"
    from_port   = 30080
    to_port     = 30080
    protocol    = "tcp"
    cidr_blocks = [var.demo_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "ensf519-final-app-sg"
    Project = "ENSF519-Final"
  }
}

resource "aws_instance" "app" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  associate_public_ip_address = true

  key_name = var.key_name

  vpc_security_group_ids = [
    aws_security_group.app.id
  ]

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name    = "ensf519-final-app"
    Project = "ENSF519-Final"
  }
}
