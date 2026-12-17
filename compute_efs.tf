data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "app" {
  name   = "app-sg"
  vpc_id = aws_vpc.main.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "efs" {
  name   = "efs-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
}

resource "aws_efs_file_system" "shared" {
  encrypted = true
  tags      = { Name = "bootcamp-efs", Backup = "daily" }
}

resource "aws_efs_mount_target" "mt" {
  for_each        = aws_subnet.app
  file_system_id  = aws_efs_file_system.shared.id
  subnet_id       = each.value.id
  security_groups = [aws_security_group.efs.id]
}

resource "aws_instance" "app" {
  for_each               = aws_subnet.app
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = "t3.micro"
  subnet_id              = each.value.id
  vpc_security_group_ids = [aws_security_group.app.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  # backup tag on the AZ a volume only
  root_block_device {
    tags = each.key == "a" ? { Backup = "daily" } : {}
  }

  user_data = <<-EOT
    #!/bin/bash
    dnf install -y amazon-efs-utils python3-boto3
    mkdir -p /mnt/shared
    echo "${aws_efs_file_system.shared.id}:/ /mnt/shared efs _netdev,tls 0 0" >> /etc/fstab
    for i in $(seq 1 20); do mount /mnt/shared && break; sleep 15; done
  EOT

  tags       = { Name = "app-${each.key}" }
  depends_on = [aws_efs_mount_target.mt, aws_route_table_association.app, aws_nat_gateway.nat, aws_iam_role_policy_attachment.ssm, aws_iam_role_policy.upload]
}
