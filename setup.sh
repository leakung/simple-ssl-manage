#!/bin/bash

#######################################################################
# First-time setup script
# Run this before starting docker compose for the first time
#######################################################################

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSL_DIR="${SCRIPT_DIR}/ssl"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== SSL Web Server - First Time Setup ===${NC}"
echo ""

# Create directories
echo -e "${GREEN}Creating directories...${NC}"
mkdir -p "${SSL_DIR}"
mkdir -p "${SCRIPT_DIR}/html"
mkdir -p "${SCRIPT_DIR}/acme"

# Generate self-signed certificate if none exists
if [ ! -f "${SSL_DIR}/certificate.crt" ] || [ ! -f "${SSL_DIR}/private.key" ]; then
    echo -e "${GREEN}Generating temporary self-signed SSL certificate...${NC}"
    
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "${SSL_DIR}/private.key" \
        -out "${SSL_DIR}/certificate.crt" \
        -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"
    
    chmod 600 "${SSL_DIR}/private.key"
    chmod 644 "${SSL_DIR}/certificate.crt"
    
    echo -e "${YELLOW}⚠ Self-signed certificate created for initial setup${NC}"
    echo -e "${YELLOW}  Replace with real certificate after starting containers${NC}"
else
    echo -e "${GREEN}SSL certificates already exist${NC}"
fi

# Create default HTML page if none exists
if [ ! -f "${SCRIPT_DIR}/html/index.html" ]; then
    echo -e "${GREEN}Creating default index.html...${NC}"
    cp -n "${SCRIPT_DIR}/html/index.html.example" "${SCRIPT_DIR}/html/index.html" 2>/dev/null || true
fi

echo ""
echo -e "${GREEN}✓ Setup complete!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Start containers: ${BLUE}docker compose up -d${NC}"
echo "2. Issue certificate: ${BLUE}./actalis-ssl.sh issue yourdomain.com admin@yourdomain.com${NC}"
echo ""
echo -e "${YELLOW}For Actalis SSL:${NC}"
echo "   ${BLUE}./actalis-ssl.sh issue yourdomain.com admin@yourdomain.com actalis 'KID' 'KEY'${NC}"
