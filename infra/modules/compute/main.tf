data "aws_ssm_parameter" "ami" {
  name = var.ami_ssm_parameter
}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

resource "aws_cloudwatch_log_group" "docker" {
  name              = "/${var.name}/docker"
  retention_in_days = var.log_retention_days
}

locals {
  docker_daemon_config = jsonencode({
    "log-driver" = "awslogs"
    "log-opts" = {
      "awslogs-region" = data.aws_region.current.region
      "awslogs-group"  = aws_cloudwatch_log_group.docker.name
      "tag"            = "{{.Name}}"
      "mode"           = "non-blocking"
    }
  })
}

resource "tls_private_key" "this" {
  algorithm = "ED25519"
}

resource "aws_key_pair" "this" {
  key_name   = "${var.name}-key"
  public_key = tls_private_key.this.public_key_openssh
}

resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name} instance"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.ssh_allowed_cidrs
  }

  ingress {
    description = "Grafana UI"
    from_port   = var.grafana_port
    to_port     = var.grafana_port
    protocol    = "tcp"
    cidr_blocks = var.grafana_allowed_cidrs
  }

  ingress {
    description = "Prometheus UI"
    from_port   = var.prometheus_port
    to_port     = var.prometheus_port
    protocol    = "tcp"
    cidr_blocks = var.prometheus_allowed_cidrs
  }

  ingress {
    description = "Jaeger UI"
    from_port   = var.jaeger_port
    to_port     = var.jaeger_port
    protocol    = "tcp"
    cidr_blocks = var.jaeger_allowed_cidrs
  }

  ingress {
    description = "Jaeger OTLP traces (gRPC 4317, HTTP 4318) from app"
    from_port   = 4317
    to_port     = 4318
    protocol    = "tcp"
    cidr_blocks = var.otel_source_cidrs
  }

  ingress {
    description = "Loki OTLP logs from app"
    from_port   = var.loki_port
    to_port     = var.loki_port
    protocol    = "tcp"
    cidr_blocks = var.otel_source_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name}-sg"
  }
}
resource "aws_instance" "this" {
  ami                    = data.aws_ssm_parameter.ami.insecure_value
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.this.id]
  key_name               = aws_key_pair.this.key_name
  iam_instance_profile   = aws_iam_instance_profile.this.name

  # Require IMDSv2 (session tokens) for the instance metadata service
  metadata_options {
    http_tokens = "required"
  }

  user_data_replace_on_change = true

  user_data = <<-EOF
    #!/bin/bash
    set -e
    sudo dnf update -y
    sudo dnf install -y docker git

    # Send container logs to CloudWatch (must exist before docker starts)
    mkdir -p /etc/docker
    cat > /etc/docker/daemon.json <<'DOCKERCONFIG'
    ${local.docker_daemon_config}
    DOCKERCONFIG

    sudo systemctl enable docker
    sudo systemctl start docker
    sudo usermod -aG docker ec2-user

    mkdir -p /usr/local/lib/docker/cli-plugins

    ARCH=$(uname -m)

    case "$ARCH" in
      x86_64)
        COMPOSE_ARCH="x86_64"
        ;;
      aarch64)
        COMPOSE_ARCH="aarch64"
        ;;
      *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
    esac

    curl -fSL \
      "https://github.com/docker/compose/releases/download/v5.6.0/docker-compose-linux-$COMPOSE_ARCH" \
      -o /usr/local/lib/docker/cli-plugins/docker-compose

    chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

    docker compose version
    su - ec2-user -c '
      mkdir -p /home/ec2-user/monitor
      cd /home/ec2-user/monitor &&
      git clone https://github.com/Mbaduko/monitor-simple-nodejs-app.git &&
      cd monitor-simple-nodejs-app &&
      git switch feat/loki-jaeger
      docker-compose up -d
    '
  EOF

  tags = {
    Name = "${var.name}-ec2"
  }

  # Logs permission must be in place before docker starts shipping logs
  depends_on = [aws_iam_role_policy_attachment.this]

  # Don't replace the running instance (and its docker volumes) on user_data or new AMI releases
  lifecycle {
    ignore_changes = [user_data, ami]
  }
}

data "aws_iam_policy_document" "this" {
  statement {
    actions   = ["ec2:DescribeInstances", "ec2:DescribeTags"]
    effect    = "Allow"
    resources = ["*"]
  }

  statement {
    sid       = "CloudWatchLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
    effect    = "Allow"
    resources = ["arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:/${var.name}/*"]
  }
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    effect  = "Allow"
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "this" {
  name   = "${var.name}-policy"
  policy = data.aws_iam_policy_document.this.json
}

resource "aws_iam_role" "this" {
  name               = "${var.name}-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy_attachment" "this" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.this.arn
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.name}-instance-profile"
  role = aws_iam_role.this.name
}

resource "aws_eip" "this" {
  instance = aws_instance.this.id
  domain   = "vpc"

  tags = {
    Name = "${var.name}-eip"
  }
}
