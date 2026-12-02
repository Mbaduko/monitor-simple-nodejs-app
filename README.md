# Monitor Simple Node.js App

A small monitoring stack for a Node.js app running on AWS.

- **Prometheus** collects metrics from the app and from its server.
- **Grafana** shows those metrics on a dashboard (requests per second, latency, errors).
- **CloudWatch Logs** keeps the logs of the Prometheus and Grafana containers.
- **Terraform** creates everything on AWS.

## How it works

```
                ┌──────────── Monitoring EC2 (this project) ───────────┐
                │                                                      │
 App EC2  ◀─────┤  Prometheus :9090  ──▶  Grafana :3000  ◀── you        │
 :80/metrics    │       (private)              (your IP only)          │
 :9100/metrics  │                                                      │
                │  Docker logs ──▶ CloudWatch /…-dev/docker            │
                └──────────────────────────────────────────────────────┘
```

1. Terraform creates a VPC, a public subnet and one EC2 instance.
2. When the instance starts, it installs Docker, clones this repo and runs `docker-compose.yml`.
3. Prometheus finds the app servers by themselves: it asks AWS for EC2 instances tagged `Role=pipeline-jenkins` and scrapes:
   - `:80/metrics` for app metrics (job `app`)
   - `:9100/metrics` for server metrics from Node Exporter (job `infrastructure`)
4. Grafana reads from Prometheus and shows the dashboards.
5. Docker sends every container's logs to CloudWatch, one log stream per container.

## Project structure

```
.
├── docker-compose.yml      # Prometheus + Grafana
├── prometheus.yml          # What Prometheus scrapes
├── infra/                  # Terraform
│   ├── remoteback/         # S3 bucket + KMS key for Terraform state (run once)
│   ├── modules/network/    # VPC, subnet, internet gateway
│   └── modules/compute/    # EC2, security group, IAM role, CloudWatch log group
└── screenshots/
```

## Security

- **Grafana (3000)** and **SSH (22)** are only open to your own public IP, which is detected automatically.
- **Prometheus (9090)** is not open to the internet.
- The instance requires IMDSv2.
- The IAM role can only:
  - read EC2 instances and tags, so Prometheus can find its targets
  - write logs to this project's CloudWatch log groups
- Terraform state is stored in S3, encrypted with KMS and locked while in use.

## Deploy

**Requirements:** Terraform 1.5 or newer, plus AWS credentials set up on your machine.

```bash
# 1. Create the state bucket (only once)
cd infra/remoteback
terraform init
terraform apply -var-file=dev.tfvars

# 2. Point the main stack at that bucket
cd ..
cp backend.tf.example backend.tf   # fill in the bucket name and KMS key from step 1

# 3. Deploy
terraform init
terraform apply
```

Terraform prints the Grafana URL, the SSH command and the CloudWatch log group when it finishes:

```bash
terraform output
```

The SSH private key is saved to `~/.ssh/<project>-<env>.pem`.

## Useful commands

```bash
# Check running versions
docker exec prometheus prometheus --version
docker exec grafana grafana server -v

# Follow the container logs in CloudWatch
aws logs tail /monitor-simple-nodejs-app-dev/docker --follow --region eu-west-1
```

## Screenshots

### Grafana dashboard
Requests per second, requests by route, p99 latency and error rate for the app.

![Grafana dashboard](screenshots/metrics-dashboard.png)

### Running versions
Prometheus 3.16.0 and Grafana 13.3.2, checked with `docker exec`.

![Versions](screenshots/versions.png)

### CloudWatch log streams
One log group for Docker, with one stream per container, kept for 7 days.

![CloudWatch log streams](screenshots/coudwatch-streams.png)

### Prometheus logs in CloudWatch
![Prometheus logs](screenshots/cloudwatch-prom-logs.png)

### Grafana logs in CloudWatch
![Grafana logs](screenshots/cloudwatch-graf-logs.png)

### CloudTrail
The trails that record API activity in the account.

![CloudTrail](screenshots/cloudtrail.png)

### GuardDuty
Threat detection for the account. No findings.

![GuardDuty](screenshots/guardduty.png)
