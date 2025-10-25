#!/bin/bash

#######################################################################
# Clear Actalis credentials from ssl-manager.sh before git commit
#######################################################################

SCRIPT_FILE="ssl-manager.sh"

if [ ! -f "$SCRIPT_FILE" ]; then
    echo "Error: $SCRIPT_FILE not found!"
    exit 1
fi

# Backup original
cp "$SCRIPT_FILE" "$SCRIPT_FILE.backup"

# Clear credentials using sed
sed -i 's/^DEFAULT_ACTALIS_KID=.*/DEFAULT_ACTALIS_KID=""    # Put your KID here, e.g., "abc123kid"/' "$SCRIPT_FILE"
sed -i 's/^DEFAULT_ACTALIS_KEY=.*/DEFAULT_ACTALIS_KEY=""    # Put your KEY here, e.g., "xyz789key"/' "$SCRIPT_FILE"

echo "✓ Credentials cleared from $SCRIPT_FILE"
echo "✓ Backup saved as $SCRIPT_FILE.backup"
echo ""
echo "You can now safely commit to git:"
echo "  git add $SCRIPT_FILE"
echo "  git commit -m 'Update SSL script'"
echo ""
echo "To restore your credentials:"
echo "  mv $SCRIPT_FILE.backup $SCRIPT_FILE"
