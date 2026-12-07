variable "name" {
  description = "Prefix used to name compute resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC for the security group"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet to launch the instance in"
  type        = string
}

variable "ami_ssm_parameter" {
  description = "SSM public parameter holding the AMI ID"
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to SSH into the instance"
  type        = list(string)
}
variable "grafana_port" {
  description = "PORT the Grafana UI listens on"
  type        = number
  default     = 3000
}

variable "grafana_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Grafana UI"
  type        = list(string)
}

variable "prometheus_port" {
  description = "PORT the Prometheus UI listens on"
  type        = number
  default     = 9090
}

variable "prometheus_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Prometheus UI"
  type        = list(string)
}

variable "jaeger_port" {
  description = "PORT the Jaeger UI listens on"
  type        = number
  default     = 16686
}

variable "jaeger_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Jaeger UI"
  type        = list(string)
}

variable "loki_port" {
  description = "PORT Loki listens on (API + OTLP logs)"
  type        = number
  default     = 3100
}

variable "otel_source_cidrs" {
  description = "CIDR blocks of the instrumented app servers allowed to push OTLP traces and logs"
  type        = list(string)
}

variable "log_retention_days" {
  description = "Days to keep container logs in CloudWatch"
  type        = number
  default     = 7
}
