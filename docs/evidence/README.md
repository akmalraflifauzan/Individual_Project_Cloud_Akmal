# AWS Evidence (Week 12)

| File                          | What it shows                                                                    |
| ----------------------------- | -------------------------------------------------------------------------------- |
| 02-vpc-resource-map.jpeg      | VPC loan-vpc with 2 public and 2 private subnets, route tables, Internet Gateway |
| 03-sg-web.jpeg                | loan-web-sg inbound rules (TCP 3000, SSH 22)                                     |
| 04-sg-db.jpeg                 | loan-db-sg inbound rule (MySQL 3306 only from loan-web-sg)                       |
| 05-rds-connectivity.jpeg      | RDS loan-db in private subnet group, Publicly accessible: No                     |
| 06-ec2-instance.jpeg          | EC2 loan-api-server running in the public subnet                                 |
| 07-ec2-to-rds-connection.jpeg | mysql client on EC2 connecting to RDS (SELECT VERSION(), NOW())                  |
| 08-db-schema.jpeg             | Table equipment_loans.loans created from db/schema.sql                           |
| 09-service-running.jpeg       | systemd service active, API listening on port 3000                               |
| 10-health-from-internet.jpeg  | GET /health from the internet returns database connected                         |
| 11a to 11d-crud-test.jpeg     | scripts/test_api.sh: create 201, read 200, update 200, delete 200, then 404      |
| 12-app-logs.jpeg              | Server logs for every CRUD request                                               |
