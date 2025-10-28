#!/bin/bash

# MERN Social DevOps Setup Script
# This script sets up the complete DevOps environment

set -e

echo "=========================================="
echo "MERN Social DevOps Setup"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}→ $1${NC}"
}

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
    print_error "Please do not run this script as root"
    exit 1
fi

# Step 1: Check prerequisites
print_info "Checking prerequisites..."

if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Installing..."
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    sudo usermod -aG docker $USER
    print_success "Docker installed"
else
    print_success "Docker is installed"
fi

if ! command -v docker-compose &> /dev/null; then
    print_error "Docker Compose is not installed. Installing..."
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    print_success "Docker Compose installed"
else
    print_success "Docker Compose is installed"
fi

# Step 2: Stop local MongoDB if running
print_info "Checking for local MongoDB..."
if systemctl is-active --quiet mongod; then
    print_info "Stopping local MongoDB to avoid port conflicts..."
    sudo systemctl stop mongod
    print_success "Local MongoDB stopped"
fi

# Step 3: Clean up old containers
print_info "Cleaning up old containers..."
docker-compose down -v 2>/dev/null || true
docker system prune -f
print_success "Cleanup complete"

# Step 4: Create necessary directories
print_info "Creating directory structure..."
mkdir -p ansible
mkdir -p .github/workflows
mkdir -p scripts
print_success "Directories created"

# Step 5: Create environment file
print_info "Creating .env file..."
cat > .env << EOF
NODE_ENV=development
MONGODB_URI=mongodb://mongo:27017/mern-social
PORT=3000
JWT_SECRET=your-secret-key-change-this
EOF
print_success ".env file created"

# Step 6: Build and start containers
print_info "Building Docker images..."
docker-compose build

print_info "Starting containers..."
docker-compose up -d app-dev mongo

# Step 7: Wait for services to be ready
print_info "Waiting for services to start..."
sleep 10

# Check if MongoDB is running
if docker ps | grep -q mern-social-mongo; then
    print_success "MongoDB is running"
else
    print_error "MongoDB failed to start"
    docker logs mern-social-mongo
    exit 1
fi

# Check if App is running
if docker ps | grep -q mern-social-app-dev; then
    print_success "Application is running"
else
    print_error "Application failed to start"
    docker logs mern-social-app-dev
    exit 1
fi

# Step 8: Display status
echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Services running:"
echo "  - Application: http://localhost:3000"
echo "  - MongoDB: localhost:27018"
echo ""
echo "Useful commands:"
echo "  - View logs: docker-compose logs -f"
echo "  - Stop services: docker-compose down"
echo "  - Restart services: docker-compose restart"
echo "  - View running containers: docker ps"
echo ""
echo "Next steps:"
echo "  1. Configure GitHub Actions secrets"
echo "  2. Set up Azure resources"
echo "  3. Configure Ansible inventory"
echo "  4. Deploy with: ansible-playbook ansible/deploy-playbook.yml -i ansible/inventory.ini"
echo ""
print_success "Happy coding!"