data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "aws_db_subnet_group" "app" {
  name       = "tasukumanejimento-db-subnet-group"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "tasukumanejimento-db-subnet-group"
  }
}

resource "aws_security_group" "rds" {
  name        = "tasukumanejimento-rds-sg"
  description = "Tasukumanejimento RDS - PostgreSQL from EC2 only"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "PostgreSQL from EC2 only"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name = "tasukumanejimento-rds-sg"
  }
}

resource "aws_db_instance" "app" {
  identifier     = "tasukumanejimento-db"
  engine         = "postgres"
  engine_version = "15"
  instance_class = "db.t3.micro"

  allocated_storage = 20
  storage_type      = "gp2"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.app.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  skip_final_snapshot     = true
  backup_retention_period = 1

  tags = {
    Name = "tasukumanejimento-db"
  }
}
