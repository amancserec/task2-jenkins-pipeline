#!/bin/bash
# ============================================================================
# Jenkins Setup Script
# Run this on a fresh Ubuntu/Debian server to install Jenkins + Docker
# ============================================================================

set -e

echo "═══════════════════════════════════════════════════════"
echo "  Jenkins CI/CD Pipeline Setup"
echo "═══════════════════════════════════════════════════════"

# 1. Install Java (required for Jenkins)
echo "[1/6] Installing Java 17..."
sudo apt-get update -qq
sudo apt-get install -y -qq openjdk-17-jre-headless

# 2. Install Jenkins
echo "[2/6] Installing Jenkins..."
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | \
    sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] \
    https://pkg.jenkins.io/debian-stable binary/" | \
    sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt-get update -qq
sudo apt-get install -y -qq jenkins

sudo systemctl enable jenkins
sudo systemctl start jenkins

# 3. Install Docker
echo "[3/6] Installing Docker..."
sudo apt-get install -y -qq ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | \
    sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) \
    signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/debian \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -qq
sudo apt-get install -y -qq docker-ce docker-ce-cli containerd.io

# Add jenkins user to docker group
sudo usermod -aG docker jenkins

# 4. Install Node.js
echo "[4/6] Installing Node.js 20..."
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y -qq nodejs

# 5. Install Jenkins plugins
echo "[5/6] Installing Jenkins plugins..."
JENKINS_CLI="java -jar /usr/share/jenkins/jenkins-cli.jar -s http://localhost:8080"

# Wait for Jenkins to start
echo "Waiting for Jenkins to start..."
until curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/login | grep -q "200\|403"; do
    sleep 5
done

# Get initial admin password
ADMIN_PASSWORD=$(sudo cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null || echo "")

if [ -n "$ADMIN_PASSWORD" ]; then
    echo "Initial admin password: $ADMIN_PASSWORD"
    echo "Complete Jenkins setup at: http://localhost:8080"
fi

# 6. Configure credentials (manual step)
echo "[6/6] Setup complete!"
echo ""
echo "═══════════════════════════════════════════════════════"
echo "  MANUAL STEPS REQUIRED:"
echo "═══════════════════════════════════════════════════════"
echo "  1. Open Jenkins: http://localhost:8080"
echo "  2. Enter initial admin password (shown above)"
echo "  3. Install suggested plugins"
echo "  4. Create admin user"
echo "  5. Add credentials:"
echo "     - GitHub: username/password or PAT (ID: github-creds)"
echo "     - DockerHub: username/password (ID: dockerhub-creds)"
echo "  6. Create new pipeline job pointing to this repo"
echo "  7. Configure webhook for automatic trigger on push"
echo "═══════════════════════════════════════════════════════"
