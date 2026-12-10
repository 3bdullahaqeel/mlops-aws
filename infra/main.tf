terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

variable "my_ip" {
  type = string
}

# Latest official Ubuntu 24.04 image from Canonical
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Upload your public key to AWS
resource "aws_key_pair" "lab" {
  key_name   = "mlops-lab-key"
  public_key = file(pathexpand("~/.ssh/mlops-lab.pub"))
}

# Firewall: SSH only from your IP
resource "aws_security_group" "ssh" {
  name = "mlops-lab-ssh"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# The server
resource "aws_instance" "lab" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  key_name               = aws_key_pair.lab.key_name
  vpc_security_group_ids = [aws_security_group.ssh.id]

  credit_specification {
    cpu_credits = "standard"
  }

  tags = {
    Name    = "mlops-lab"
    Project = "mlops"
  }
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/mlops-lab ubuntu@${aws_instance.lab.public_ip}"
}
