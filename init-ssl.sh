#!/bin/bash

# Generate self-signed SSL certificate if none exists
# This is used as a fallback until real certificate is obtained

SSL_DIR="/etc/nginx/ssl"
CERT_FILE="${SSL_DIR}/certificate.crt"
KEY_FILE="${SSL_DIR}/private.key"

# Check if certificates already exist
if [ -f "${CERT_FILE}" ] && [ -f "${KEY_FILE}" ]; then
    echo "SSL certificates already exist, skipping generation"
    exit 0
fi

echo "Generating self-signed SSL certificate..."

# Create SSL directory
mkdir -p "${SSL_DIR}"

# Generate self-signed certificate
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout "${KEY_FILE}" \
    -out "${CERT_FILE}" \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"

# Set permissions
chmod 600 "${KEY_FILE}"
chmod 644 "${CERT_FILE}"

echo "Self-signed certificate generated successfully"
echo "Replace with real certificate using: ./actalis-ssl.sh issue yourdomain.com"
