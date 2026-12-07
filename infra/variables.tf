variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-west-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "monitor-simple-nodejs-app"
}

variable "environment" {
  description = "Deployment environment (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to SSH into the instance (defaults to this PC's public IP)"
  type        = list(string)
  default     = null
}

variable "ssh_key_dir" {
  description = "Local directory where the generated private key is saved"
  type        = string
  default     = "~/.ssh"
}

variable "grafana_port" {
  description = "PORT the Grafana UI listens on"
  type        = number
  default     = 3000
}

variable "grafana_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Grafana UI"
  type        = list(string)
  default     = null
}

variable "prometheus_port" {
  description = "PORT the Prometheus UI listens on"
  type        = number
  default     = 9090
}

variable "prometheus_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Prometheus UI"
  type        = list(string)
  default     = null
}

variable "jaeger_port" {
  description = "PORT the Jaeger UI listens on"
  type        = number
  default     = 16686
}

variable "jaeger_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Jaeger UI"
  type        = list(string)
  default     = null
}

variable "loki_port" {
  description = "PORT Loki listens on (API + OTLP logs)"
  type        = number
  default     = 3100
}

variable "otel_source_cidrs" {
  description = "CIDR blocks of the instrumented app servers allowed to push OTLP traces and logs"
  type        = list(string)
  default     = ["54.74.144.197/32"]
}
