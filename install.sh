
#!/bin/bash

set -euo pipefail

# Application configuration
APP_NAME="DWdocs"
INSTALL_DIR="/usr/local/bin"
INSTALL_PATH="${INSTALL_DIR}/${APP_NAME}"
BASE_URL="https://raw.githubusercontent.com/daniel-winter0/dwdocs/main/release"

echo "Installing ${APP_NAME}..."

# Check operating system
if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: This installer requires macOS."
    exit 1
fi

# Detect native CPU architecture
if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" == "1" ]]; then
    ARCH="arm64"
else
    ARCH="$(uname -m)"
fi

# Validate architecture
case "$ARCH" in
    arm64|x86_64)
        ;;
    *)
        echo "Error: Unsupported architecture: ${ARCH}"
        exit 1
        ;;
esac

# Configure download URLs
BINARY_NAME="${APP_NAME}-macOS-${ARCH}"
DOWNLOAD_URL="${BASE_URL}/${BINARY_NAME}"
CHECKSUM_URL="${BASE_URL}/SHA256SUMS"

echo "Architecture: ${ARCH}"

# Create temporary download directory
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

BINARY="${TEMP_DIR}/${BINARY_NAME}"
CHECKSUM_FILE="${TEMP_DIR}/SHA256SUMS"

# Download helper
download() {
    curl --fail \
         --location \
         --silent \
         --show-error \
         --retry 3 \
         --proto '=https' \
         --proto-redir '=https' \
         --output "$2" \
         "$1"
}

# Download executable
echo "Downloading ${APP_NAME}..."

download "$DOWNLOAD_URL" "$BINARY"

# Download checksums
echo "Downloading SHA-256 checksums..."

download "$CHECKSUM_URL" "$CHECKSUM_FILE"

# Verify cryptographic integrity
echo "Verifying SHA-256 checksum..."

EXPECTED_HASH="$(awk -v name="$BINARY_NAME" \
    '$2 == name {print $1}' "$CHECKSUM_FILE")"

if [[ ! "$EXPECTED_HASH" =~ ^[a-f0-9]{64}$ ]]; then
    echo "Error: Missing or invalid SHA-256 checksum."
    exit 1
fi

ACTUAL_HASH="$(shasum -a 256 "$BINARY" | awk '{print $1}')"

if [[ "$EXPECTED_HASH" != "$ACTUAL_HASH" ]]; then
    echo "Error: SHA-256 checksum verification failed."
    echo "Expected: ${EXPECTED_HASH}"
    echo "Actual:   ${ACTUAL_HASH}"
    exit 1
fi

echo "SHA-256 checksum verified successfully."

# Validate downloaded executable
echo "Validating executable..."

BINARY_INFO="$(file -b "$BINARY")"

if [[ "$BINARY_INFO" != *"Mach-O"* ||
      "$BINARY_INFO" != *"executable"* ||
      "$BINARY_INFO" != *"$ARCH"* ]]; then
    echo "Error: Downloaded executable is invalid or incompatible."
    exit 1
fi

# Install executable
echo "Installing to ${INSTALL_PATH}..."

sudo mkdir -p "$INSTALL_DIR"
sudo install -m 755 "$BINARY" "$INSTALL_PATH"

echo ""
echo "${APP_NAME} installed successfully."
echo "Installation path: ${INSTALL_PATH}"
echo "Architecture: ${ARCH}"
echo "SHA-256: ${ACTUAL_HASH}"
echo ""
echo "You can now use ${APP_NAME} from your terminal."

# Check PATH
if ! command -v "$APP_NAME" >/dev/null 2>&1; then
    echo "Warning: ${INSTALL_DIR} may not be in your PATH."
fi
