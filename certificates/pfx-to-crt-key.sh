#!/bin/bash
#
# pfx-to-crt-key.sh
# Converts PFX (PKCS#12) file to certificate (.crt) and private key (.key)
#
# Usage: ./pfx-to-crt-key.sh <file.pfx> [--decrypt-key]
#
# Author: Marivaldo Cavalheiro
# Date: 2026-01-29
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if openssl is installed
if ! command -v openssl &> /dev/null; then
    echo -e "${RED}Error: openssl is not installed.${NC}"
    exit 1
fi

# Check arguments
if [ -z "$1" ]; then
    echo -e "${YELLOW}Usage: $0 <file.pfx> [--decrypt-key]${NC}"
    echo ""
    echo "Options:"
    echo "  --decrypt-key    Remove encryption from private key"
    echo ""
    echo "Example:"
    echo "  $0 ~/certificate.pfx"
    echo "  $0 ~/certificate.pfx --decrypt-key"
    exit 1
fi

PFX_FILE="$1"
DECRYPT_KEY=false

# Check --decrypt-key option
if [ "$2" == "--decrypt-key" ]; then
    DECRYPT_KEY=true
fi

# Expand ~ if needed
PFX_FILE="${PFX_FILE/#\~/$HOME}"

# Check if file exists
if [ ! -f "$PFX_FILE" ]; then
    echo -e "${RED}Error: File '$PFX_FILE' not found.${NC}"
    exit 1
fi

# Define output file names
BASENAME="${PFX_FILE%.pfx}"
CRT_FILE="${BASENAME}.crt"
KEY_FILE="${BASENAME}.key"
KEY_DECRYPTED_FILE="${BASENAME}_decrypted.key"

echo -e "${GREEN}=== PFX to CRT + KEY Conversion ===${NC}"
echo ""
echo "PFX file:    $PFX_FILE"
echo "Certificate: $CRT_FILE"
echo "Key:         $KEY_FILE"
echo ""

# Extract certificate
echo -e "${YELLOW}[1/2] Extracting certificate...${NC}"
openssl pkcs12 -in "$PFX_FILE" -clcerts -nokeys -out "$CRT_FILE"
echo -e "${GREEN}Certificate saved to: $CRT_FILE${NC}"
echo ""

# Extract private key
echo -e "${YELLOW}[2/2] Extracting private key...${NC}"
openssl pkcs12 -in "$PFX_FILE" -nocerts -out "$KEY_FILE"
echo -e "${GREEN}Private key saved to: $KEY_FILE${NC}"
echo ""

# Decrypt key if requested
if [ "$DECRYPT_KEY" = true ]; then
    echo -e "${YELLOW}[Extra] Removing encryption from key...${NC}"
    openssl rsa -in "$KEY_FILE" -out "$KEY_DECRYPTED_FILE"
    echo -e "${GREEN}Decrypted key saved to: $KEY_DECRYPTED_FILE${NC}"
    echo ""
fi

echo -e "${GREEN}=== Conversion completed successfully ===${NC}"
echo ""
echo "Generated files:"
echo "  - $CRT_FILE (certificate)"
echo "  - $KEY_FILE (encrypted private key)"
if [ "$DECRYPT_KEY" = true ]; then
    echo "  - $KEY_DECRYPTED_FILE (decrypted private key)"
fi
echo ""
echo -e "${YELLOW}Note: Private key is encrypted. Use --decrypt-key to generate an unencrypted version.${NC}"
