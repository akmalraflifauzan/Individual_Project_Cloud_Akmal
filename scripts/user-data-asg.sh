#!/bin/bash
# EC2 user data for the Auto Scaling launch template (Amazon Linux 2023).
# Every new instance the Auto Scaling group starts runs this script, so it must
# install and start the API with no manual steps.
#
# Before pasting into the launch template, replace the two values below:
#   DB_HOST       the RDS endpoint
#   DB_SECRET_ID  the name of the Secrets Manager secret holding username/password
# The instance must use an IAM instance profile that may read that secret
# (in AWS Academy labs: LabInstanceProfile / LabRole).
set -euxo pipefail
exec > >(tee /var/log/user-data.log) 2>&1

DB_HOST="REPLACE_WITH_RDS_ENDPOINT"
DB_SECRET_ID="REPLACE_WITH_SECRET_NAME"
REPO_URL="https://github.com/akmalraflifauzan/Individual_Project_Cloud_Akmal.git"
APP_DIR="/home/ec2-user/Individual_Project_Cloud_Akmal"

dnf install -y nodejs git mariadb105

sudo -u ec2-user git clone "$REPO_URL" "$APP_DIR"
cd "$APP_DIR"
sudo -u ec2-user npm ci --omit=dev

# Non-secret settings only. The password is fetched from Secrets Manager at startup.
cat > "$APP_DIR/.env" <<EOF
PORT=3000
DB_HOST=$DB_HOST
DB_PORT=3306
DB_NAME=equipment_loans
DB_SECRET_ID=$DB_SECRET_ID
AWS_REGION=us-east-1
EOF
chown ec2-user:ec2-user "$APP_DIR/.env"
chmod 600 "$APP_DIR/.env"

cp "$APP_DIR/deploy/equipment-loan-api.service" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now equipment-loan-api
