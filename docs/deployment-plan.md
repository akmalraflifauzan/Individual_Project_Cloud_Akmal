# Deployment Plan (Track A: Cloud VM)

Target environment: **AWS Academy Lab Project (Cloud Web Application Builder) sandbox**, region **us-east-1**.

## Resources

| Resource | Name / setting |
|---|---|
| VPC | `loan-vpc`, CIDR 10.0.0.0/16, 2 Availability Zones, 2 public + 2 private subnets, no NAT gateway |
| Web security group | `loan-web-sg`: inbound TCP 3000 (API) from 0.0.0.0/0, TCP 22 (SSH) for administration |
| DB security group | `loan-db-sg`: inbound TCP 3306 **only from `loan-web-sg`** |
| DB subnet group | `loan-db-subnet-group`: the 2 private subnets |
| RDS | MySQL 8.0, `loan-db`, db.t3.micro, 20 GB, single-AZ, **Public access: No** |
| EC2 | `loan-api-server`, Amazon Linux 2023, t3.micro (or t2.micro), public subnet, public IP, user data `scripts/setup-ec2.sh` |
| App | Node.js + Express on port 3000, managed by systemd (`deploy/equipment-loan-api.service`) |

## Network and security design

- EC2 sits in a **public subnet** (route to the Internet Gateway) so clients can reach the API.
- RDS sits in **private subnets** (no route to the internet) and is not publicly accessible.
- The database accepts connections only from instances that carry `loan-web-sg` (security-group reference, not an IP range).
- Database credentials live in a `.env` file on the instance (permissions 600) and are never committed. Phase 2 moves them to AWS Secrets Manager.

## Phase 1 (Week 12): Provision and verify connectivity

1. **VPC:** VPC console > Create VPC > *VPC and more*. Name `loan`, 2 AZs, 2 public subnets, 2 private subnets, NAT gateways None, VPC endpoints None.
2. **Security groups:** create `loan-web-sg` and `loan-db-sg` in `loan-vpc` with the rules above.
3. **DB subnet group:** RDS > Subnet groups > Create, select `loan-vpc` and its two private subnets.
4. **RDS:** RDS > Create database > Standard create > MySQL 8.0 > Free tier/Sandbox template, settings as in the table. Disable Enhanced Monitoring and Performance Insights if the lab blocks them. Wait until status is *Available*, then copy the endpoint.
5. **EC2:** Launch instance with the settings above and paste `scripts/setup-ec2.sh` into *User data*.
6. **Deploy the app** (connect with EC2 Instance Connect):
   ```bash
   cat ~/setup-done.txt                      # confirms Node.js and MySQL client installed
   git clone https://github.com/<user>/equipment-loan-api.git && cd equipment-loan-api
   npm install --omit=dev
   cp .env.example .env && nano .env && chmod 600 .env
   mysql -h <RDS_ENDPOINT> -u admin -p < db/schema.sql
   sudo cp deploy/equipment-loan-api.service /etc/systemd/system/
   sudo systemctl daemon-reload && sudo systemctl enable --now equipment-loan-api
   ```
7. **Verify:** `curl http://<EC2_PUBLIC_IP>:3000/health` returns `"database":"connected"`, then run `./scripts/test_api.sh http://<EC2_PUBLIC_IP>:3000`.

## Phase 2 (later weeks)

- Application Load Balancer + Auto Scaling group across both public subnets.
- Credentials in AWS Secrets Manager, read at startup using the instance role.
- Restrict SSH to EC2 Instance Connect or Session Manager only; serve the API on port 80/443 behind the load balancer.
- Automated RDS backups and Multi-AZ for production.

## Cleanup

Terminate the EC2 instance, delete the RDS instance (skip final snapshot for the lab), then delete the DB subnet group, security groups, and VPC.
