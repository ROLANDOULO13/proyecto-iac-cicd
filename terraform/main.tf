terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

locals {
  nombre_workspace = terraform.workspace
  nombre_key       = "ParaAnsible"
  usuario_ssh      = "ubuntu"
}

provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source               = "terraform-aws-modules/vpc/aws"
  version              = "6.6.0"
  name                 = "flask-vpc"
  cidr                 = "10.0.0.0/16"
  azs                  = ["us-east-1a", "us-east-1b"]
  public_subnets       = ["10.0.101.0/24", "10.0.102.0/24"]
  enable_vpn_gateway   = true
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Terraform   = "true"
    Environment = "dev"
  }
}

module "flask-sg" {
  source              = "terraform-aws-modules/security-group/aws"
  version             = "5.3.1"
  name                = "flask-sg"
  description         = "Security Group para Flask API"
  vpc_id              = module.vpc.vpc_id
  ingress_cidr_blocks = ["0.0.0.0/0"]
  ingress_rules       = ["https-443-tcp", "ssh-tcp", "http-80-tcp"]
  egress_cidr_blocks  = ["0.0.0.0/0"]
  egress_rules        = ["all-all"]
}

resource "aws_instance" "flask_server" {
  count                       = terraform.workspace == "produccion" ? 2 : 1
  ami                         = "ami-0ec10929233384c7f"
  instance_type               = "t3.micro"
  subnet_id                   = module.vpc.public_subnets[0]
  vpc_security_group_ids      = [module.flask-sg.security_group_id]
  associate_public_ip_address = true
  key_name                    = local.nombre_key

  tags = {
    Name        = format("%s-flask-%s", local.nombre_workspace, count.index)
    Environment = local.nombre_workspace
    Owner       = "flask-api"
  }

  provisioner "remote-exec" {
    inline = [
      "echo 'Esperando conexión SSH en ${self.public_ip}'"
    ]

    connection {
      type        = "ssh"
      user        = local.usuario_ssh
      private_key = file(var.ruta_private_key)
      host        = self.public_ip
      timeout     = "5m"
    }
  }

  provisioner "local-exec" {
    command = "ansible-playbook -i ${self.public_ip}, --private-key ${var.ruta_private_key} ../ansible/playbook.yml"
  }
}

resource "aws_cloudwatch_log_group" "flask_logs" {
  name = "/flask-api/${local.nombre_workspace}"

  tags = {
    Environment = local.nombre_workspace
    Servicio    = "flask-api"
  }

  lifecycle {
    create_before_destroy = true
  }
}

output "ip_flask_server" {
  value = [for i in aws_instance.flask_server : i.public_ip]
}
