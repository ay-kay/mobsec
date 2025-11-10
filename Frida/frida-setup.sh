#!/bin/bash

# Frida Auto-Setup Script for Android Emulator
# This script installs/updates Frida server on the emulator and sets up auto-start

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Frida Android Emulator Auto-Setup ===${NC}\n"

# Check if emulator is running
echo "Checking if emulator is running..."
if ! adb devices | grep -q "emulator"; then
    echo -e "${RED}Error: No emulator detected. Please start your emulator first.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Emulator detected${NC}\n"

# Get emulator architecture
echo "Detecting emulator architecture..."
ARCH=$(adb shell getprop ro.product.cpu.abi | tr -d '\r')
echo -e "Architecture: ${GREEN}$ARCH${NC}\n"

# Map architecture to Frida naming
case $ARCH in
    x86_64)
        FRIDA_ARCH="x86_64"
        ;;
    x86)
        FRIDA_ARCH="x86"
        ;;
    arm64-v8a)
        FRIDA_ARCH="arm64"
        ;;
    armeabi-v7a)
        FRIDA_ARCH="arm"
        ;;
    *)
        echo -e "${RED}Unsupported architecture: $ARCH${NC}"
        exit 1
        ;;
esac

# Get latest Frida version from PyPI
echo "Fetching latest Frida version..."
FRIDA_VERSION=$(pip index versions frida 2>/dev/null | grep -o 'frida ([0-9.]*' | head -1 | grep -o '[0-9.]*')
if [ -z "$FRIDA_VERSION" ]; then
    # Alternative: try GitHub API
    FRIDA_VERSION=$(curl -s https://api.github.com/repos/frida/frida/releases/latest | grep '"tag_name"' | sed -E 's/.*"([0-9.]+)".*/\1/')
fi
if [ -z "$FRIDA_VERSION" ]; then
    echo -e "${YELLOW}Warning: Could not fetch version, using default${NC}"
    FRIDA_VERSION="17.5.1"
fi
echo -e "Latest Frida version: ${GREEN}$FRIDA_VERSION${NC}\n"

# Download Frida server
FRIDA_SERVER="frida-server-$FRIDA_VERSION-android-$FRIDA_ARCH"
DOWNLOAD_URL="https://github.com/frida/frida/releases/download/$FRIDA_VERSION/$FRIDA_SERVER.xz"

echo "Downloading Frida server..."
if [ -f "$FRIDA_SERVER" ]; then
    echo -e "${YELLOW}Frida server already exists, skipping download${NC}"
else
    wget -q --show-progress "$DOWNLOAD_URL" -O "$FRIDA_SERVER.xz"
    unxz "$FRIDA_SERVER.xz"
    echo -e "${GREEN}✓ Download complete${NC}\n"
fi

# Enable root access
echo "Enabling root access..."
ROOT_OUTPUT=$(adb root 2>&1)

if echo "$ROOT_OUTPUT" | grep -q "already running as root"; then
    echo -e "${GREEN}✓ Already running as root!${NC}"
elif echo "$ROOT_OUTPUT" | grep -q "restarting adbd as root"; then
    echo -e "${GREEN}✓ Restarting adb as root...${NC}"
    sleep 2
fi

sleep 2
adb remount 2>/dev/null || true
echo -e "${GREEN}✓ Root access enabled${NC}\n"

# Push Frida server to emulator
echo "Pushing Frida server to emulator..."
adb push "$FRIDA_SERVER" /data/local/tmp/frida-server
adb shell "chmod 755 /data/local/tmp/frida-server"
echo -e "${GREEN}✓ Frida server installed${NC}\n"

# Start Frida server now
echo "Starting Frida server..."
adb shell "pkill -9 frida-server 2>/dev/null || true"
sleep 1
adb shell "/data/local/tmp/frida-server -D &"
sleep 2
echo -e "${GREEN}✓ Frida server started${NC}\n"

# Install Python packages
echo "Installing/Updating Python packages..."
pip install --upgrade frida==$FRIDA_VERSION frida-tools
echo -e "${GREEN}✓ Python packages installed${NC}\n"

# Verify installation
echo "Verifying installation..."

# Check if frida-server process is actually running
if adb shell "ps -A | grep frida-server" | grep -q "frida-server"; then
    echo -e "${GREEN}✓ Frida server process is running${NC}"

    # Test basic connection
    if frida -U --version > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Frida connection working!${NC}\n"
        echo -e "${GREEN}=== Setup Complete ===${NC}\n"
        echo "Test with:"
        echo -e "  ${GREEN}frida -U -f com.android.settings${NC}"
        echo ""
        echo -e "${YELLOW}⚠ Important: Frida does NOT auto-start after emulator reboot${NC}"
        echo -e "${YELLOW}After each reboot, you must restart Frida:${NC}"
        echo -e "  ./frida-manager.sh start"
        echo ""
        echo -e "To verify Frida is running:"
        echo -e "  ${GREEN}adb shell \"ps -A | grep frida-server\"${NC}"
    else
        echo -e "${YELLOW}⚠ Server running but connection test failed${NC}"
        echo -e "${YELLOW}This might be temporary. Try manually:${NC}"
        echo -e "  frida -U -f com.android.settings"
    fi
else
    echo -e "${RED}✗ Frida server is not running!${NC}"
    echo -e "${YELLOW}Try starting manually:${NC}"
    echo -e "  adb shell '/data/local/tmp/frida-server -D &'"
    exit 1
fi