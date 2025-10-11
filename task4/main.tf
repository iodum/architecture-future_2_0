provider "aws" {
  region = var.region
}

data "aws_ami" "ubuntu_20_04" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ami" "windows_2019" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2019-English-Full-Base-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "analytics_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "future20-analytics-vpc"
  }
}

resource "aws_subnet" "analytics_subnet_1" {
  vpc_id            = aws_vpc.analytics_vpc.id
  cidr_block        = "10.100.10.0/24"
  availability_zone = "${var.region}a"

  tags = {
    Name = "future20-analytics-subnet-1"
  }
}

resource "aws_subnet" "analytics_subnet_2" {
  vpc_id            = aws_vpc.analytics_vpc.id
  cidr_block        = "10.100.20.0/24"
  availability_zone = "${var.region}b"

  tags = {
    Name = "future20-analytics-subnet-2"
  }
}

resource "aws_internet_gateway" "analytics_igw" {
  vpc_id = aws_vpc.analytics_vpc.id

  tags = {
    Name = "future20-analytics-igw"
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.analytics_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.analytics_igw.id
  }

  tags = {
    Name = "future20-public-rt"
  }
}

resource "aws_route_table_association" "public_rta_1" {
  subnet_id      = aws_subnet.analytics_subnet_1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "public_rta_2" {
  subnet_id      = aws_subnet.analytics_subnet_2.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_security_group" "internal_sg" {
  name        = "future20-internal-sg"
  description = "Security group for internal resources"
  vpc_id      = aws_vpc.analytics_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "future20-internal-sg"
  }
}

resource "aws_security_group" "portal_sg" {
  name        = "future20-portal-sg"
  description = "Security group for self-service portal"
  vpc_id      = aws_vpc.analytics_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "future20-portal-sg"
  }
}

resource "aws_instance" "dwh_server" {
  ami                    = data.aws_ami.windows_2019.id
  instance_type          = var.dwh_vm_size
  subnet_id              = aws_subnet.analytics_subnet_1.id
  vpc_security_group_ids = [aws_security_group.internal_sg.id]

  root_block_device {
    volume_size = var.dwh_disk_size
    volume_type = "gp3"
  }

  tags = {
    Name        = "dwh-migration-server"
    workload-type = "data-warehouse"
  }
}

resource "aws_instance" "etl_server" {
  ami                    = data.aws_ami.ubuntu_20_04.id
  instance_type          = var.etl_vm_size
  subnet_id              = aws_subnet.analytics_subnet_1.id
  vpc_security_group_ids = [aws_security_group.internal_sg.id]

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y python3-pip nginx
              echo "<h1>ETL Server Ready</h1>" > /var/www/html/index.html
              systemctl start nginx
              EOF

  tags = {
    Name = "etl-orchestration-server"
  }
}

resource "aws_instance" "portal_server" {
  ami                    = data.aws_ami.ubuntu_20_04.id
  instance_type          = var.portal_vm_size
  subnet_id              = aws_subnet.analytics_subnet_1.id
  vpc_security_group_ids = [aws_security_group.portal_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y nginx
              echo "<h1>Future20 Analytics Portal</h1><p>Welcome to the self-service portal</p>" > /var/www/html/index.html
              systemctl start nginx
              EOF

  tags = {
    Name = "self-service-portal"
  }
}

resource "aws_db_subnet_group" "analytics" {
  name       = "future20-analytics-db-subnet-group"
  subnet_ids = [aws_subnet.analytics_subnet_1.id, aws_subnet.analytics_subnet_2.id]

  tags = {
    Name = "future20-analytics-db-subnet-group"
  }
}

resource "aws_db_instance" "analytics_db" {
  identifier              = "future20-analytics-db"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  storage_type            = "gp2"
  engine                  = "postgres"
  engine_version          = "13.20"
  username                = var.db_username
  password                = var.db_password
  db_subnet_group_name    = aws_db_subnet_group.analytics.name
  vpc_security_group_ids  = [aws_security_group.internal_sg.id]
  skip_final_snapshot     = true
  backup_retention_period = 0
  storage_encrypted       = false

  tags = {
    Name = "future20-analytics-db"
  }
}

resource "aws_s3_bucket" "data_lake" {
  bucket = "${var.project_id}-data-lake-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "future20-data-lake"
  }
}

resource "aws_s3_bucket_versioning" "data_lake_versioning" {
  bucket = aws_s3_bucket.data_lake.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_lb" "portal_lb" {
  name               = "future20-portal-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.portal_sg.id]
  subnets            = [aws_subnet.analytics_subnet_1.id, aws_subnet.analytics_subnet_2.id]

  tags = {
    Name = "future20-portal-lb"
  }
}

resource "aws_lb_target_group" "portal_tg" {
  name     = "future20-portal-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.analytics_vpc.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    timeout             = 5
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_target_group_attachment" "portal_tg_attachment" {
  target_group_arn = aws_lb_target_group.portal_tg.arn
  target_id        = aws_instance.portal_server.id
  port             = 80
}

resource "aws_lb_listener" "portal_listener" {
  load_balancer_arn = aws_lb.portal_lb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.portal_tg.arn
  }
}

resource "random_id" "bucket_suffix" {
  byte_length = 8
}
