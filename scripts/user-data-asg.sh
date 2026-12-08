#!/bin/bash
# EC2 user data for the Auto Scaling launch template (Amazon Linux 2023).
# Every new instance the Auto Scaling group starts runs this script, so it
# installs, configures and starts the API with no manual steps.
#
# HOW TO USE
#   Paste this script into the launch template (Advanced details > User data)
#   and replace the REPLACE_... values IN THE CONSOLE ONLY.
#   Never commit real values: this file in Git must keep the placeholders.
#
# CREDENTIALS
#   Used in the final deployment: AWS Secrets Manager. Set DB_SECRET_ID=loan-api/db
#   and leave DB_PASSWORD empty; the app reads the secret at startup through the
#   instance profile (LabInstanceProfile), so no password is stored on the instance.
#   Fallback (for lab accounts that deny Secrets Manager): pass DB_PASSWORD here; it
#   is written only to /home/ec2-user/<app>/.env with permission 600.
set -euxo pipefail
exec > >(tee /var/log/user-data.log) 2>&1

DB_HOST="REPLACE_WITH_RDS_ENDPOINT"
DB_USER="admin"
DB_PASSWORD=""                            # fallback only; keep empty when DB_SECRET_ID is set
DB_SECRET_ID="loan-api/db"                # Secrets Manager secret name
REPO_URL="https://github.com/akmalraflifauzan/Individual_Project_Cloud_Akmal.git"
APP_DIR="/home/ec2-user/Individual_Project_Cloud_Akmal"

dnf install -y nodejs git mariadb105

sudo -u ec2-user git clone "$REPO_URL" "$APP_DIR"
cd "$APP_DIR"
sudo -u ec2-user npm ci --omit=dev

# Create the database and table if they do not exist yet (safe to run on every instance).
if [ -n "$DB_PASSWORD" ]; then
  mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASSWORD" < db/schema.sql
fi

# App settings. File is readable only by ec2-user (chmod 600).
cat > "$APP_DIR/.env" <<EOF
PORT=3000
DB_HOST=$DB_HOST
DB_PORT=3306
DB_NAME=equipment_loans
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASSWORD
DB_SECRET_ID=$DB_SECRET_ID
AWS_REGION=us-east-1
EOF
chown ec2-user:ec2-user "$APP_DIR/.env"
chmod 600 "$APP_DIR/.env"

cp "$APP_DIR/deploy/equipment-loan-api.service" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now equipment-loan-api
