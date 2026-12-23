#!/bin/bash

set -euo pipefail

# Application configuration
APP_NAME="DWdocs"
INSTALL_DIR="/usr/local/bin"
INSTALL_PATH="${INSTALL_DIR}/${APP_NAME}"

echo "Uninstalling ${APP_NAME}..."

# Check operating system
if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: This uninstaller requires macOS."
    exit 1
fi

# Check whether application is installed
if [[ ! -e "$INSTALL_PATH" && ! -L "$INSTALL_PATH" ]]; then
    echo "${APP_NAME} is not installed."
    exit 0
fi

# Remove executable
sudo rm -f "$INSTALL_PATH"

echo ""
echo "${APP_NAME} uninstalled successfully."