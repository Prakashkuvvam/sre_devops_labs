#!/bin/bash

set -e

# -------- DEFAULT PATHS --------
SYSTEM_DIR="/usr/local/bin"
USER_DIR="$HOME/.local/bin"

# -------- CREATE USER BIN IF NOT EXISTS --------
mkdir -p "$USER_DIR"

# -------- CHECK DEPENDENCIES --------
for cmd in curl unzip; do
  if ! command -v $cmd >/dev/null 2>&1; then
    echo "❌ Missing dependency: $cmd"
    exit 1
  fi
done

# -------- GET VERSION --------
VERSION=$1

if [ -z "$VERSION" ]; then
  echo "Fetching latest Terraform version..."
  VERSION=$(curl -s https://checkpoint-api.hashicorp.com/v1/check/terraform | grep -oP '"current_version":"\K[^"]+')
fi

echo "Installing Terraform version: $VERSION"

# -------- ARCH DETECTION --------
ARCH=$(uname -m)
case "$ARCH" in
  x86_64) ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
  *)
    echo "Unsupported architecture: $ARCH"
    exit 1
    ;;
esac

# -------- OS DETECTION --------
OS=$(uname | tr '[:upper:]' '[:lower:]')

# -------- DOWNLOAD --------
URL="https://releases.hashicorp.com/terraform/${VERSION}/terraform_${VERSION}_${OS}_${ARCH}.zip"

TMP_DIR=$(mktemp -d)
cd "$TMP_DIR"

echo "Downloading from: $URL"
curl -sSLO "$URL"

echo "Unzipping..."
unzip -q terraform_${VERSION}_${OS}_${ARCH}.zip

# -------- INSTALL LOGIC --------
install_binary() {
  DEST=$1
  echo "Installing to $DEST..."
  mv terraform "$DEST/terraform"
  chmod +x "$DEST/terraform"
}

if command -v sudo >/dev/null 2>&1; then
  echo "Trying system-wide install with sudo..."
  if sudo mv terraform "$SYSTEM_DIR/terraform" 2>/dev/null; then
    sudo chmod +x "$SYSTEM_DIR/terraform"
    INSTALL_PATH="$SYSTEM_DIR"
  else
    echo "⚠️ sudo failed. Falling back to user install..."
    install_binary "$USER_DIR"
    INSTALL_PATH="$USER_DIR"
  fi
else
  echo "⚠️ sudo not available. Installing to user directory..."
  install_binary "$USER_DIR"
  INSTALL_PATH="$USER_DIR"
fi

# -------- PATH CHECK --------
if [[ ":$PATH:" != *":$USER_DIR:"* ]]; then
  echo ""
  echo "⚠️ $USER_DIR is not in your PATH."
  echo "Add this line to your ~/.bashrc or ~/.profile:"
  echo "export PATH=\$PATH:$USER_DIR"
fi

# -------- VERIFY --------
echo "Verifying installation..."
"$INSTALL_PATH/terraform" -version

# -------- CLEANUP --------
cd ~
rm -rf "$TMP_DIR"

echo "✅ Terraform installation complete!"
