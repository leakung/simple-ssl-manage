#!/bin/bash

#######################################################################
# SSL Certificate Management Script using acme.sh in Docker
# This script manages SSL certificates using acme.sh running in Docker
# 
# Usage:
#   bash ssl-manager.sh issue <domain> [email]   - Issue a new certificate
#   bash ssl-manager.sh renew [domain]           - Renew certificate(s)
#   bash ssl-manager.sh list                     - List all certificates
#   bash ssl-manager.sh info <domain>            - Show certificate info
#   bash ssl-manager.sh reload                   - Reload nginx
#######################################################################

set -e

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSL_DIR="${SCRIPT_DIR}/ssl"
PROJECT_DIR="${SCRIPT_DIR}"
ACME_DIR="${SCRIPT_DIR}/acme"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Show usage if no arguments
if [ $# -eq 0 ]; then
    echo -e "${BLUE}SSL Certificate Management with acme.sh (Docker)${NC}"
    echo ""
    echo -e "${YELLOW}Usage:${NC}"
    echo "  $0 issue <domain> [email] [ca] [kid] [key]   - Issue a new certificate"
    echo "  $0 renew [domain]                            - Renew certificate(s)"
    echo "  $0 list                                      - List all certificates"
    echo "  $0 info <domain>                             - Show certificate info"
    echo "  $0 reload                                    - Reload nginx"
    echo ""
    echo -e "${YELLOW}Examples (Free CAs):${NC}"
    echo "  $0 issue example.com admin@example.com"
    echo "  $0 issue example.com admin@example.com letsencrypt"
    echo "  $0 issue example.com admin@example.com zerossl"
    echo "  $0 issue example.com admin@example.com google"
    echo ""
    echo -e "${YELLOW}Example (Actalis - requires subscription):${NC}"
    echo "  # Method 1: Pass credentials as parameters (recommended)"
    echo "  $0 issue example.com admin@example.com actalis 'YOUR_KID' 'YOUR_KEY'"
    echo ""
    echo "  # Method 2: Use environment variables"
    echo "  export ACTALIS_KID='your-kid'"
    echo "  export ACTALIS_KEY='your-key'"
    echo "  $0 issue example.com admin@example.com actalis"
    echo ""
    echo -e "${YELLOW}Other commands:${NC}"
    echo "  $0 renew example.com"
    echo "  $0 renew                                  # Renew all"
    echo "  $0 list"
    echo ""
    echo -e "${YELLOW}Supported CAs:${NC}"
    echo "  letsencrypt  - Let's Encrypt (default, free, 90 days)"
    echo "  zerossl      - ZeroSSL (free, 90 days)"
    echo "  google       - Google Trust Services (free, 90 days)"
    echo "  actalis      - Actalis (requires paid subscription + EAB credentials)"
    echo ""
    echo -e "${YELLOW}Note:${NC} Buypass discontinued SSL certificates as of 2024"
    echo ""
    echo -e "${YELLOW}For Actalis:${NC}"
    echo "  1. Subscribe at https://www.actalis.com/ssl-certificates"
    echo "  2. Get KID and KEY from Customer Area > Manage with ACME"
    echo "  3. Run: $0 issue yourdomain.com email@domain.com actalis 'KID' 'KEY'"
    exit 1
fi

COMMAND=$1
DOMAIN=$2
EMAIL="${3:-admin@${DOMAIN}}"
CA_SERVER="${4:-letsencrypt}"

# ============================================================================
# ACTALIS CREDENTIALS - You can set default values here
# ============================================================================
# For convenience, you can set your Actalis credentials here:
# Remember to replace with empty strings before committing to git!
#
DEFAULT_ACTALIS_KID=""    # Put your KID here, e.g., "abc123kid"
DEFAULT_ACTALIS_KEY=""    # Put your KEY here, e.g., "xyz789key"
#
# Before git commit, reset to:
# DEFAULT_ACTALIS_KID=""
# DEFAULT_ACTALIS_KEY=""
# ============================================================================

# Actalis credentials - Priority order:
# 1. Command line parameters (5th and 6th arguments)
# 2. Environment variables (ACTALIS_KID, ACTALIS_KEY)
# 3. Default values set above in this script
ACTALIS_KID="${5:-${ACTALIS_KID:-${DEFAULT_ACTALIS_KID}}}"
ACTALIS_KEY="${6:-${ACTALIS_KEY:-${DEFAULT_ACTALIS_KEY}}}"

# Cleanup function to unset credentials after execution
cleanup_credentials() {
    if [ -n "${ACTALIS_KID}" ] || [ -n "${ACTALIS_KEY}" ]; then
        echo -e "${BLUE}Cleaning up credentials from memory...${NC}"
        unset ACTALIS_KID
        unset ACTALIS_KEY
    fi
}

# Set trap to cleanup on exit
trap cleanup_credentials EXIT

#######################################################################
# Function: Run acme.sh command in Docker
#######################################################################
acme_docker() {
    cd "${PROJECT_DIR}"
    docker compose exec -T acme acme.sh "$@"
}

#######################################################################
# Function: Ensure acme.sh container is running
#######################################################################
ensure_acme_running() {
    cd "${PROJECT_DIR}"
    if ! docker compose ps acme | grep -q "Up"; then
        echo -e "${YELLOW}Starting acme.sh container...${NC}"
        docker compose up -d acme
        sleep 2
    fi
}

#######################################################################
# Function: List certificates
#######################################################################
list_certificates() {
    ensure_acme_running
    echo -e "${GREEN}=== Installed Certificates ===${NC}"
    acme_docker --list
}

#######################################################################
# Function: Show certificate info
#######################################################################
show_info() {
    if [ -z "$DOMAIN" ]; then
        echo -e "${RED}Error: Domain is required${NC}"
        echo "Usage: $0 info <domain>"
        exit 1
    fi
    
    ensure_acme_running
    echo -e "${GREEN}=== Certificate Info for ${DOMAIN} ===${NC}"
    acme_docker --info -d "${DOMAIN}"
    
    # Also show local certificate if exists
    if [ -f "${SSL_DIR}/certificate.crt" ]; then
        echo ""
        echo -e "${GREEN}=== Local Certificate Details ===${NC}"
        openssl x509 -in "${SSL_DIR}/certificate.crt" -noout -subject -issuer -dates
    fi
}

#######################################################################
# Function: Issue certificate with acme.sh
#######################################################################
issue_certificate() {
    if [ -z "$DOMAIN" ]; then
        echo -e "${RED}Error: Domain is required${NC}"
        echo "Usage: $0 issue <domain> [email]"
        exit 1
    fi
    
    echo -e "${GREEN}=== Issuing SSL Certificate for ${DOMAIN} ===${NC}"
    echo -e "${YELLOW}Email: ${EMAIL}${NC}"
    echo -e "${YELLOW}Using acme.sh in Docker with webroot validation${NC}"
    echo ""
    
    # Create directories
    mkdir -p "${SSL_DIR}"
    mkdir -p "${ACME_DIR}"
    mkdir -p "${SCRIPT_DIR}/html/.well-known/acme-challenge"
    
    # Ensure containers are running
    cd "${PROJECT_DIR}"
    echo -e "${BLUE}Starting services...${NC}"
    docker compose up -d
    sleep 3
    
    # Handle Actalis with EAB (External Account Binding)
    if [ "${CA_SERVER}" == "actalis" ]; then
        if [ -z "${ACTALIS_KID}" ] || [ -z "${ACTALIS_KEY}" ]; then
            echo -e "${RED}✗ ERROR: Actalis requires EAB credentials${NC}"
            echo ""
            echo -e "${YELLOW}Method 1 - Pass as parameters (recommended):${NC}"
            echo "  $0 issue ${DOMAIN} ${EMAIL} actalis 'YOUR_KID' 'YOUR_KEY'"
            echo ""
            echo -e "${YELLOW}Method 2 - Set environment variables:${NC}"
            echo "  export ACTALIS_KID='your-kid-from-actalis-customer-area'"
            echo "  export ACTALIS_KEY='your-key-from-actalis-customer-area'"
            echo "  $0 issue ${DOMAIN} ${EMAIL} actalis"
            echo ""
            echo -e "${YELLOW}To get credentials:${NC}"
            echo "  1. Go to https://www.actalis.com/"
            echo "  2. Sign in to Customer Area"
            echo "  3. Select 'Manage with ACME'"
            echo "  4. Copy KID and KEY from 'ACME Credentials' section"
            exit 1
        fi
        
        echo -e "${BLUE}Using Actalis CA with EAB credentials${NC}"
        echo -e "${YELLOW}KID: ${ACTALIS_KID:0:20}...${NC}"  # Show only first 20 chars for security
        
        # Register account with Actalis using EAB
        echo -e "${BLUE}Registering account with Actalis...${NC}"
        acme_docker --register-account \
            -m "${EMAIL}" \
            --server "https://acme-api.actalis.com/acme/directory" \
            --eab-kid "${ACTALIS_KID}" \
            --eab-hmac-key "${ACTALIS_KEY}" || true
        
        # Issue certificate using Actalis
        echo ""
        echo -e "${BLUE}Requesting SSL certificate from Actalis...${NC}"
        echo -e "${YELLOW}This requires your domain to point to this server${NC}"
        
        acme_docker --issue \
            -d "${DOMAIN}" \
            -w /webroot \
            --keylength ec-256 \
            --server "https://acme-api.actalis.com/acme/directory"
    else
        # Register account for other CAs
        echo -e "${BLUE}Registering account...${NC}"
        acme_docker --register-account -m "${EMAIL}" || true
        
        # Issue certificate using webroot mode
        echo ""
        echo -e "${BLUE}Requesting free SSL certificate from ${CA_SERVER}...${NC}"
        echo -e "${YELLOW}This requires your domain to point to this server${NC}"
        
        acme_docker --issue \
            -d "${DOMAIN}" \
            -w /webroot \
            --keylength ec-256 \
            --server "${CA_SERVER}"
    fi
    
    # Install certificate to SSL directory
    echo ""
    echo -e "${BLUE}Installing certificate to ${SSL_DIR}...${NC}"
    acme_docker --install-cert \
        -d "${DOMAIN}" \
        --ecc \
        --key-file "/ssl/private.key" \
        --fullchain-file "/ssl/certificate.crt"
    
    # Set permissions
    chmod 600 "${SSL_DIR}/private.key" 2>/dev/null || true
    chmod 644 "${SSL_DIR}/certificate.crt" 2>/dev/null || true
    
    # Reload nginx
    echo ""
    echo -e "${BLUE}Reloading nginx...${NC}"
    cd "${PROJECT_DIR}"
    docker compose exec nginx nginx -s reload 2>/dev/null || docker compose restart nginx
    sleep 2
    
    echo ""
    echo -e "${GREEN}✓ Certificate issued successfully${NC}"
    echo ""
    echo -e "${YELLOW}Certificate files:${NC}"
    echo "  Private Key: ${SSL_DIR}/private.key"
    echo "  Certificate: ${SSL_DIR}/certificate.crt"
    echo ""
    echo -e "${YELLOW}Certificate will auto-renew via acme.sh daemon${NC}"
    echo -e "${GREEN}Your site should now be accessible at: https://${DOMAIN}${NC}"
}

#######################################################################
# Function: Renew certificate
#######################################################################
renew_certificate() {
    ensure_acme_running
    
    if [ -z "$DOMAIN" ]; then
        echo -e "${GREEN}=== Renewing All Certificates ===${NC}"
        acme_docker --renew-all
    else
        echo -e "${GREEN}=== Renewing Certificate for ${DOMAIN} ===${NC}"
        acme_docker --renew -d "${DOMAIN}" --ecc --force
        
        # Reinstall to SSL directory
        acme_docker --install-cert \
            -d "${DOMAIN}" \
            --ecc \
            --key-file "/ssl/private.key" \
            --fullchain-file "/ssl/certificate.crt"
    fi
    
    # Reload nginx
    echo ""
    echo -e "${BLUE}Reloading nginx...${NC}"
    cd "${PROJECT_DIR}"
    docker compose exec nginx nginx -s reload 2>/dev/null || docker compose restart nginx
    sleep 2
    
    echo ""
    echo -e "${GREEN}✓ Certificate renewal completed${NC}"
}

#######################################################################
# Function: Reload nginx
#######################################################################
reload_nginx() {
    echo -e "${GREEN}=== Reloading Nginx ===${NC}"
    
    # Verify certificate exists
    if [ ! -f "${SSL_DIR}/certificate.crt" ] || [ ! -f "${SSL_DIR}/private.key" ]; then
        echo -e "${RED}✗ ERROR: Certificate or key file not found${NC}"
        echo "Run: $0 issue <domain> to get a certificate first"
        exit 1
    fi
    
    # Verify certificate and key match
    echo "Verifying certificate and key..."
    CERT_MODULUS=$(openssl x509 -noout -modulus -in "${SSL_DIR}/certificate.crt" | openssl md5)
    KEY_MODULUS=$(openssl rsa -noout -modulus -in "${SSL_DIR}/private.key" 2>/dev/null | openssl md5)
    
    if [ "${CERT_MODULUS}" == "${KEY_MODULUS}" ]; then
        echo -e "${GREEN}✓ Certificate and key match${NC}"
        
        # Reload nginx
        echo ""
        echo -e "${BLUE}Reloading nginx...${NC}"
        cd "${PROJECT_DIR}"
        docker compose exec nginx nginx -s reload 2>/dev/null || docker compose restart nginx
        sleep 2
        
        echo -e "${GREEN}✓ Nginx reloaded successfully${NC}"
        
        # Show certificate details
        echo ""
        echo -e "${YELLOW}Certificate details:${NC}"
        openssl x509 -in "${SSL_DIR}/certificate.crt" -noout -subject -issuer -dates
    else
        echo -e "${RED}✗ ERROR: Certificate and key do not match!${NC}"
        exit 1
    fi
}

#######################################################################
# Command dispatcher
#######################################################################
case "$COMMAND" in
    issue)
        issue_certificate
        ;;
    renew)
        renew_certificate
        ;;
    reload)
        reload_nginx
        ;;
    list)
        list_certificates
        ;;
    info)
        show_info
        ;;
    *)
        echo -e "${RED}Unknown command: $COMMAND${NC}"
        echo "Use: issue, renew, reload, list, or info"
        echo ""
        echo "Run '$0' without arguments to see full usage"
        exit 1
        ;;
esac
