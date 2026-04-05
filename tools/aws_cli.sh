#!/bin/bash

set -e

# Function to print usage
usage() {
  echo "Usage: $0 [version]"
  echo "Example:"
  echo "  $0           # इंस्टॉल latest version"
  echo "  $0 2.15.0    # specific version install"
  exit 1
}

# Check for optional version argument
VERSION=$1

# सिस्टम architecture detect
ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
  ARCH="x86_64"
elif [[ "$ARCH" == "aarch64" ]]; then
  ARCH="aarch64"
else
  echo "Unsupported architecture: $ARCH"
  exit 1
fi

# Base URL
BASE_URL="https://awscli.amazonaws.com"

# Download URL decide
if [[ -z "$VERSION" ]]; then
  echo "Installing latest AWS CLI v2..."
  DOWNLOAD_URL="$BASE_URL/awscli-exe-linux-$ARCH.zip"
else
  echo "Installing AWS CLI version $VERSION..."
  DOWNLOAD_URL="$BASE_URL/awscli-exe-linux-$ARCH-$VERSION.zip"
fi

# Temp directory
TMP_DIR=$(mktemp -d)
cd "$TMP_DIR"

echo "Downloading from: $DOWNLOAD_URL"
curl -sSL "$DOWNLOAD_URL" -o awscliv2.zip

echo "Unzipping..."
unzip -q awscliv2.zip

echo "Installing..."
sudo ./aws/install --update

# Verify installation
echo "Verifying installation..."
aws --version

# Cleanup
cd ~
rm -rf "$TMP_DIR"

echo "✅ AWS CLI installation complete!"

echo "type aws --version [ to check the version of the installed aws cli ]"
