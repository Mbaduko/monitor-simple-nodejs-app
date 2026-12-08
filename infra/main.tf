data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

locals {
  name                = "${var.project_name}-${var.environment}"
  my_ip_cidr          = "${chomp(data.http.my_ip.response_body)}/32"
  ssh_allowed_cidrs   = coalesce(var.ssh_allowed_cidrs, [local.my_ip_cidr])
  private_key_path    = pathexpand("${var.ssh_key_dir}/${local.name}.pem")
  graf_allowd_cidr    = coalesce(var.grafana_allowed_cidrs, [local.my_ip_cidr])
  prom_allowed_cidr   = coalesce(var.prometheus_allowed_cidrs, [local.my_ip_cidr])
  jaeger_allowed_cidr = coalesce(var.jaeger_allowed_cidrs, [local.my_ip_cidr])
  # App servers + this PC (temporary, for sending test telemetry)
  otel_source_cidrs = distinct(concat(var.otel_source_cidrs, [local.my_ip_cidr]))
}

module "network" {
  source = "./modules/network"

  name               = local.name
  vpc_cidr           = var.vpc_cidr
  public_subnet_cidr = var.public_subnet_cidr
}

module "compute" {
  source = "./modules/compute"

  name                     = local.name
  vpc_id                   = module.network.vpc_id
  subnet_id                = module.network.public_subnet_id
  instance_type            = var.instance_type
  ssh_allowed_cidrs        = local.ssh_allowed_cidrs
  grafana_allowed_cidrs    = local.graf_allowd_cidr
  prometheus_port          = var.prometheus_port
  prometheus_allowed_cidrs = local.prom_allowed_cidr
  jaeger_port              = var.jaeger_port
  jaeger_allowed_cidrs     = local.jaeger_allowed_cidr
  loki_port                = var.loki_port
  otel_source_cidrs        = local.otel_source_cidrs
}

resource "local_sensitive_file" "private_key" {
  content         = module.compute.private_key_openssh
  filename        = local.private_key_path
  file_permission = "0400"
}
