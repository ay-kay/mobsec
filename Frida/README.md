# Frida Auto-Setup for Android Emulator

Automated scripts to install and manage Frida on Android emulators.

## Quick Start

### 1. Initial Setup (Run Once)

```bash
# Make scripts executable
chmod +x frida-setup.sh frida-manager.sh

# Run the main setup script
./frida-setup.sh
```

This script will:
- ✓ Detect your emulator architecture
- ✓ Download the correct Frida server version
- ✓ Install Frida server on the emulator
- ✓ Install/update frida-tools
- ✓ Start Frida server

### 2. After Every Emulator Reboot

**⚠️ Frida does NOT auto-start on emulator boot.**

After each time you restart your emulator, run:
```bash
./frida-manager.sh start
```

Or manually:
```bash
adb root
adb shell "/data/local/tmp/frida-server -D &"
```

## Daily Usage

### Every time you start your emulator:

```bash
# 1. Start your emulator
emulator -avd YOUR_AVD_NAME &

# 2. Wait for it to boot
adb wait-for-device

# 3. Start Frida
./frida-manager.sh start
```

### Managing Frida Server

```bash
# Check if Frida is running
./frida-manager.sh check

# Start Frida
./frida-manager.sh start

# Stop Frida
./frida-manager.sh stop

# Restart Frida
./frida-manager.sh restart
```

## Testing Your Setup

**Check if Frida is running:**
```bash
# Check the process (most reliable)
adb shell "ps -A | grep frida-server"

# Test connection
frida -U --version

# Test with an app
frida -U -f com.android.settings
```

**Note:** Don't use `frida-ps -U` to check if the server is running - it has ADB fallback and will work even when frida-server isn't running.

## Updating Frida

To update to the latest version:

```bash
./frida-setup.sh
```

It will download the latest Frida server and update Python packages.

## Troubleshooting

### Frida server not running after reboot
```bash
./frida-manager.sh start
```

### "Failed to spawn: unable to access process"
```bash
adb root
./frida-manager.sh restart
```

### Version mismatch errors
```bash
./frida-setup.sh
```

## File Locations

**On your computer:**
- `frida-setup.sh` - Main setup script
- `frida-manager.sh` - Management script

**On the emulator:**
- `/data/local/tmp/frida-server` - Frida server binary

## Advanced: Manual Commands

```bash
# Manually start Frida server
adb shell "/data/local/tmp/frida-server -D &"

# Kill Frida server
adb shell "pkill -9 frida-server"

# Check if running
adb shell "ps -A | grep frida"

# Forward port (usually automatic)
adb forward tcp:27042 tcp:27042
```

## Tips

1. **Always use non-Google Play system images** - They come pre-rooted
2. **Recommended Android versions**: API 30-33 (Android 11-13)
3. **Architecture**: Use arm64-v8a for Apple Silicon, x86_64 for Intel Macs/PCs
4. **Keep versions in sync**: Frida tools and server should match
5. **Remember to start Frida** after every emulator reboot with `./frida-manager.sh start`

## Quick Aliases

Add to your `.bashrc` or `.zshrc`:

```bash
alias frida-start='adb root && adb shell "/data/local/tmp/frida-server -D &"'
alias frida-stop='adb shell "pkill -9 frida-server"'
alias frida-check='adb shell "ps -A | grep frida-server"'
```

Then use:
```bash
frida-start
frida-check
frida-stop
```

## Need Help?

- Check Frida logs: `adb shell cat /data/local/tmp/frida.log`
- Verify emulator is rooted: `adb shell su`
- Check ADB connection: `adb devices`
- Frida documentation: https://frida.re/docs/