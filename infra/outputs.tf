output "vpc_id" {
  description = "ID of the VPC"
  value       = module.network.vpc_id
}

output "instance_id" {
  description = "ID of the EC2 instance"
  value       = module.compute.instance_id
}

output "instance_public_ip" {
  description = "Elastic IP of the EC2 instance"
  value       = module.compute.public_ip
}

output "grafana_url" {
  description = "URL of the Grafana UI"
  value       = "http://${module.compute.public_ip}:${var.grafana_port}"
}

output "prometheus_url" {
  description = "URL of the Prometheus UI"
  value       = "http://${module.compute.public_ip}:${var.prometheus_port}"
}

output "jaeger_url" {
  description = "URL of the Jaeger UI"
  value       = "http://${module.compute.public_ip}:${var.jaeger_port}"
}

output "otlp_traces_endpoint" {
  description = "OTLP endpoint the app sends traces to (HTTP; gRPC is on 4317)"
  value       = "http://${module.compute.public_ip}:4318"
}

output "loki_otlp_endpoint" {
  description = "OTLP endpoint the app sends logs to"
  value       = "http://${module.compute.public_ip}:${var.loki_port}/otlp"
}

output "ssh_command" {
  description = "Command to SSH into the instance"
  value       = "ssh -i ${local.private_key_path} ec2-user@${module.compute.public_ip}"
}

output "docker_log_group_name" {
  description = "CloudWatch log group receiving container logs"
  value       = module.compute.docker_log_group_name
}
