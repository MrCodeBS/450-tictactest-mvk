# Nachbau der Console-Launch-Wizard-Befehle (Security Group + EC2-Instanz) mit OpenTofu.
# Eigener State, unabhaengig von staging/prod.
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Die VPC-ID aus dem Wizard (vpc-0727e57567f9ada4e) existiert nach dem Lab-Reset nicht mehr -> Default-VPC
data "aws_vpc" "default" {
  default = true
}

data "aws_ami" "selected" {
  owners = ["amazon", "self", "099720109477"]
  filter {
    name   = "image-id"
    values = ["ami-0c30b7300f5fb34cd"]
  }
}

data "aws_key_pair" "selected" {
  key_name = "vockey" # tictactest-key existiert nach dem Lab-Reset nicht mehr
}

resource "aws_security_group" "web" {
  name        = "tictactest-web-sg"
  description = "TicTacTest web"
  vpc_id      = data.aws_vpc.default.id

  dynamic "ingress" {
    for_each = [22, 80, 443]
    content {
      protocol    = "tcp"
      from_port   = ingress.value
      to_port     = ingress.value
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web" {
  ami                         = data.aws_ami.selected.id
  instance_type               = "t3.micro"
  key_name                    = data.aws_key_pair.selected.key_name
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    iops                  = 3000
    throughput            = 125
    delete_on_termination = true
  }

  credit_specification {
    cpu_credits = "unlimited"
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  private_dns_name_options {
    hostname_type                     = "ip-name"
    enable_resource_name_dns_a_record = true
  }

  tags = {
    Name = "tictactest-web-console"
  }
}

output "instance_id" { value = aws_instance.web.id }
output "public_ip" { value = aws_instance.web.public_ip }
output "security_group_id" { value = aws_security_group.web.id }
