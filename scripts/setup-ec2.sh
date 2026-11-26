#!/bin/bash
# EC2 user data for Amazon Linux 2023: installs Node.js, Git and the MySQL client.
# Paste this into "Advanced details > User data" when launching the instance.
set -e
dnf update -y
dnf install -y nodejs git mariadb105
echo "Setup finished: node $(node --version), $(mysql --version)" > /home/ec2-user/setup-done.txt
