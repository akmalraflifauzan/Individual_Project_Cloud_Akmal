# Evidence

## Week 12: VPC, EC2, RDS and connectivity

| File | What it shows |
|---|---|
| 02-vpc-resource-map.jpeg | VPC loan-vpc with 2 public and 2 private subnets, route tables, Internet Gateway |
| 03-sg-web.jpeg | loan-web-sg inbound rules at Week 12 (TCP 3000, SSH 22) |
| 04-sg-db.jpeg | loan-db-sg inbound rule (MySQL 3306 only from loan-web-sg) |
| 05-rds-connectivity.jpeg | RDS loan-db in private subnet group, Publicly accessible: No |
| 06-ec2-instance.jpeg | EC2 loan-api-server running in the public subnet |
| 07-ec2-to-rds-connection.jpeg | mysql client on EC2 connecting to RDS (SELECT VERSION(), NOW()) |
| 08-db-schema.jpeg | Table equipment_loans.loans created from db/schema.sql |
| 09-service-running.jpeg | systemd service active, API listening on port 3000 |
| 10-health-from-internet.jpeg | GET /health from the internet returns database connected |
| 11a to 11d-crud-test.jpeg | scripts/test_api.sh: create 201, read 200, update 200, delete 200, then 404 |
| 12-app-logs.jpeg | Server logs for every CRUD request |

## Week 14: Final deployment (ALB, Auto Scaling, Secrets Manager)

| File | What it shows |
|---|---|
| 13-secrets-manager-secret.jpeg | Secret loan-api/db (RDS credentials) stored in AWS Secrets Manager |
| 14-launch-template.jpeg | Launch template loan-api-lt created (AL2023, t3.micro, LabInstanceProfile, user data) |
| 15-target-group.jpeg | Target group loan-tg, HTTP 3000, health check /health |
| 16-load-balancer.jpeg | Internet-facing ALB loan-alb in us-east-1a and us-east-1b, DNS name |
| 17-asg-instances-two-azs.jpeg | Two loan-api-asg instances launched by the Auto Scaling group, one per AZ |
| 18-target-group-healthy.jpeg | Both targets Healthy in loan-tg |
| 19a, 19b-alb-health-instance.jpeg | GET /health through the ALB answered by different instances (us-east-1a, us-east-1b) |

## Week 14: Testing

| File | Test | Result |
|---|---|---|
| 20a to 20c-api-test.jpeg | Functional: scripts/test_api.ps1 through the ALB | 200, 201, 200, 200, 200, 200; validation 400, 400, 404, 400; delete 200 then 404 |
| 21-persistence-create.jpeg | Persistence, part 1: create a loan before the failure | Loan 1e7d5296-... created |
| 22a-watch-before-failure.jpeg | Load balancing: scripts/watch_health.ps1 | Requests alternate between the two instances |
| 22b-watch-during-failure.jpeg | Failure: instance i-074fa65d1a2f7030b (us-east-1a) terminated at 15:54 | 5 failed requests in about 15 seconds, all other requests served by the us-east-1b instance |
| 23-asg-activity-replacement.jpeg | Recovery: Auto Scaling activity history | New instance i-054d1c2063ca9db86 launched automatically "in response to an unhealthy instance" |
| 24-target-group-recovered.jpeg | Recovery: target group | Two healthy targets again |
| 25-watch-after-recovery.jpeg | Recovery: watch_health.ps1 | New instance serving traffic, about 2 minutes after the failure, no manual action |
| 26-persistence-verify.jpeg | Persistence, part 2: read the same loan after the instance was replaced | Loan still exists (data lives in RDS) |
| 27-rds-not-reachable-from-internet.jpeg | Security: Test-NetConnection to RDS port 3306 from a laptop | Endpoint resolves to private IP 10.0.142.88, TcpTestSucceeded False |
| 28a-direct-ec2-before-hardening.jpeg | Security: direct access to an instance on port 3000 before hardening | Reachable (gap found) |
| 28b-sg-web-hardened.jpeg | Security: loan-web-sg after hardening | TCP 3000 only from loan-alb-sg, SSH only from EC2 Instance Connect range 18.206.107.24/29 |
| 28c-direct-ec2-after-hardening.jpeg | Security: direct access after hardening | ERR_CONNECTION_TIMED_OUT |
| 28d-alb-still-works.jpeg | Security: access through the ALB after hardening | Still 200, database connected |
| 29a-sql-injection-and-secret-scan.jpeg | Security: SQL injection payloads in path and query | 404 and 400, no data leaked (parameterized queries and input validation) |
| 29a, 29b (lower part) | Security: git grep for password/secret in the repository | Only variable names and placeholders, no real credentials |
