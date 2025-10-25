# Actalis SSL - Quick Start Guide

## Setup Credentials (One Time)

Edit ssl-manager.sh and set your credentials at lines 80-81:

nano ssl-manager.sh

Change:
  DEFAULT_ACTALIS_KID=""
  DEFAULT_ACTALIS_KEY=""

To:
  DEFAULT_ACTALIS_KID="your-kid-from-actalis"
  DEFAULT_ACTALIS_KEY="your-key-from-actalis"

Save and exit (Ctrl+X, Y, Enter)

## Get Credentials

1. Go to https://www.actalis.com/
2. Sign in to Customer Area
3. Click "Manage with ACME"
4. Copy your KID and KEY

## Use the Script

After setting defaults, just run:

bash ssl-manager.sh issue example.com admin@example.com actalis

No need to type credentials every time!

## Before Git Commit

IMPORTANT: Never commit real credentials to git!

Option 1 - Use clear script (recommended):
  bash clear-credentials.sh
  git add .
  git commit -m "Update SSL configuration"

Option 2 - Manual cleanup:
  nano ssl-manager.sh
  # Change back to empty strings
  git add ssl-manager.sh
  git commit -m "Update SSL configuration"

## Complete Workflow

1. Set credentials once:
   nano ssl-manager.sh  # Edit lines 80-81

2. Use multiple times:
   bash ssl-manager.sh issue domain1.com admin@domain1.com actalis
   bash ssl-manager.sh issue domain2.com admin@domain2.com actalis

3. Before git commit:
   bash clear-credentials.sh

4. Commit safely:
   git add .
   git commit -m "Update configurations"
   git push

5. Restore after commit:
   mv ssl-manager.sh.backup ssl-manager.sh

## Credential Priority

The script checks in this order:

1. Command line (highest):
   bash ssl-manager.sh issue domain.com email actalis 'KID' 'KEY'

2. Environment variables:
   export ACTALIS_KID='kid' ACTALIS_KEY='key'
   bash ssl-manager.sh issue domain.com email actalis

3. Script defaults (most convenient):
   bash ssl-manager.sh issue domain.com email actalis

## All Commands

bash ssl-manager.sh issue <domain> [email] actalis  - Issue new certificate
bash ssl-manager.sh renew <domain>                  - Renew specific domain
bash ssl-manager.sh renew                           - Renew all certificates
bash ssl-manager.sh list                            - List all certificates
bash ssl-manager.sh info <domain>                   - Show certificate info
bash ssl-manager.sh reload                          - Reload nginx

## Free Alternatives

If you don't need Actalis, use these free CAs (no credentials required):

bash ssl-manager.sh issue example.com admin@example.com letsencrypt
bash ssl-manager.sh issue example.com admin@example.com zerossl
bash ssl-manager.sh issue example.com admin@example.com google

Note: Buypass discontinued SSL certificates in 2024

## Advantages

- Type credentials once, use forever
- No command history exposure
- Git-safe with clear script
- Fast and convenient
- Flexible (supports CLI, env vars, defaults)

## Security Features

- Credentials auto-cleanup after use
- .gitignore protects sensitive files
- clear-credentials.sh for git safety
- Backup created before clearing
- Three-tier priority system

## Resources

- Main README: README.md
- Clear Script: clear-credentials.sh
- Actalis ACME Guide: https://guide.actalis.com/ssl/activation/acme
- Actalis Customer Area: https://www.actalis.com/
