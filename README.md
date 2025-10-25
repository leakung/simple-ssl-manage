# SSL Web Server with Automated Certificate Management

This setup provides an Nginx web server with SSL certificates using acme.sh in Docker.
Supports multiple Certificate Authorities: Actalis, Let's Encrypt, ZeroSSL, and Google Trust Services.

## Features

- Nginx web server with Alpine Linux
- SSL/TLS 1.2 and 1.3 support
- HTTP to HTTPS automatic redirect  
- Free SSL certificates (Let's Encrypt, ZeroSSL, Google)
- Actalis SSL support with ACME protocol
- ECC (Elliptic Curve) keys for better performance and security
- Automatic renewal via acme.sh daemon
- Fully containerized with Docker Compose
- Flexible credential management (CLI, env vars, or script defaults)

## Quick Start

1. Run setup script:
   bash setup.sh

2. Start containers:
   docker compose up -d

3. Issue certificate (Let's Encrypt):
   bash ssl-manager.sh issue yourdomain.com your-email@example.com

4. Issue certificate (Actalis):
   bash ssl-manager.sh issue yourdomain.com admin@example.com actalis 'KID' 'KEY'

## Actalis Credentials

Three methods to provide credentials:

1. Command line (highest priority):
   bash ssl-manager.sh issue domain.com email actalis 'KID' 'KEY'

2. Environment variables:
   export ACTALIS_KID='kid' ACTALIS_KEY='key'
   bash ssl-manager.sh issue domain.com email actalis

3. Script defaults (most convenient):
   Edit ssl-manager.sh lines 80-81 to set DEFAULT_ACTALIS_KID and DEFAULT_ACTALIS_KEY
   Then use: bash ssl-manager.sh issue domain.com email actalis

Git-safe workflow:
- Edit ssl-manager.sh to add credentials
- Use script multiple times
- Run bash clear-credentials.sh before git commit
- Commit safely, then restore from backup

See ACTALIS-QUICK-START.md for detailed workflow guide.

## Commands

bash ssl-manager.sh issue <domain> [email] [ca] [kid] [key]  - Issue new certificate
bash ssl-manager.sh renew [domain]                           - Renew certificate(s)
bash ssl-manager.sh reload                                   - Reload nginx
bash ssl-manager.sh list                                     - List all certificates
bash ssl-manager.sh info <domain>                            - Show certificate info

Supported CAs: letsencrypt (default), zerossl, google, actalis

Note: Buypass discontinued SSL certificates in 2024

## Configuration

- Edit nginx.conf to change server_name, add domains, configure proxying
- Edit docker-compose.yml to change ports (default 80/443)
- Certificates auto-renew via acme.sh daemon (checks daily)

## Troubleshooting

If nginx fails to start: Run bash setup.sh to generate self-signed certificates
If validation fails: Ensure DNS points to server IP and ports 80/443 are open
View logs: docker compose logs nginx or docker compose logs acme

If nginx shows old/self-signed certificate after issuing new one:
  bash ssl-manager.sh reload  (or manually: docker compose exec nginx nginx -s reload)

Note: You may see "chmod: changing permissions" warning from acme.sh - this is harmless.
The script sets correct permissions (600 for key, 644 for cert) afterward.

## Security

- TLS 1.2 and 1.3 only
- Strong cipher suites
- ECC (ec-256) keys for better performance and smaller certificates
- **HSTS enabled** (HTTP Strict Transport Security with preload)
- Security headers enabled (X-Frame-Options, X-Content-Type-Options, X-XSS-Protection)
- Credentials auto-cleanup after use
- .gitignore protects sensitive files
- Use clear-credentials.sh before git commits
- **SSL Labs Rating: A+** (HSTS enabled for maximum security)

## Support

Actalis: https://www.actalis.com/ and https://guide.actalis.com/ssl/activation/acme
acme.sh: https://github.com/acmesh-official/acme.sh
Free CAs: Let's Encrypt, ZeroSSL, Google Trust Services

## Files

- README.md - This file
- ACTALIS-QUICK-START.md - Quick reference for Actalis workflow
- ssl-manager.sh - Main SSL management script
- clear-credentials.sh - Git-safe credential cleanup
- setup.sh - First-time setup
- init-ssl.sh - Bootstrap self-signed cert generation
