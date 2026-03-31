terraform {
  required_version = ">=1.0"
  required_providers {
    aws={
        source="hashicorp/aws"
        version="~>5.0"
    }
  }
}
provider "aws" {
  region = "ap-south-1"
}
resource "aws_vpc" "linix_vpc" {
  cidr_block = "10.0.0.0/16"
  tags = {
    name="linix_vpc"
  }
}
resource "aws_subnet" "linix_subnet" {
    vpc_id =aws_vpc.linix_vpc.id
    cidr_block="10.0.1.0/24"
    availability_zone="ap-south-1a"
    map_public_ip_on_launch=true
    tags={
        name="linix_subnet"

    }
}

resource "aws_internet_gateway" "linix_internet_gate_way" {
  vpc_id =aws_vpc.linix_vpc.id

}
resource "aws_route_table" "linix_route_table" {
  vpc_id =aws_vpc.linix_vpc.id

}

resource "aws_route_table_association" "linix_ass" {
  subnet_id      = aws_subnet.linix_subnet.id
  route_table_id = aws_route_table.linix_route_table.id
}

resource "aws_route" "linix_route" {
route_table_id = aws_route_table.linix_route_table.id

destination_cidr_block = "0.0.0.0/0"
gateway_id = aws_internet_gateway.linix_internet_gate_way.id

}

resource "aws_security_group" "linix_security_group" {
  name = "linix_security_group"
description = "allow rdp"
vpc_id = aws_vpc.linix_vpc.id
ingress {
  from_port = 3389
  to_port = 3389
  protocol = "tcp"
  cidr_blocks = ["0.0.0.0/0"]
  #restrict in production
}
egress {
  from_port=0
  to_port=0
  protocol="-1"
  cidr_blocks=["0.0.0.0/0"]
}
}

resource "aws_instance" "windows_vm" {
  ami="ami-08251ad549dc5db38"
  instance_type = "t3.micro"
  subnet_id = aws_subnet.linix_subnet.id
  vpc_security_group_ids = [aws_security_group.linix_security_group.id]

  associate_public_ip_address = true
 
  key_name = "windows_vm"
 
  # ---------------- USER DATA (Set Username & Password) ----------------
  user_data = <<-EOF
<powershell>
  net user AdminUser P@ssw0rd123! /add
  net localgroup administrators AdminUser /add
</powershell>
  EOF
   # Attach additional 127 GB EBS volume
  ebs_block_device {
    device_name = "/dev/sdh"   # Windows will map this differently, but AWS requires a Linux-style name
    volume_size = 127
    volume_type = "gp3"        # General Purpose SSD
    delete_on_termination = true
  }


  tags = {
    Name = "linix-VM"
  }
}
