# Frida Troubleshooting Guide

## The Most Important Thing to Know

**`frida-ps -U` is NOT a reliable test for whether frida-server is running!**

`frida-ps` has an ADB fallback mode that uses `adb shell ps` directly, so it will always return process lists even when frida-server isn't running. This is misleading!

## How to Properly Check if Frida Server is Running

### ✅ Correct Methods:

```bash
# Method 1: Check the actual process (most reliable)
adb shell "ps -A | grep frida-server"

# If you see output like this, it's running:
# root      12345     1  1234 56789 do_sys_poll  0 S frida-server

# Method 2: Test spawn capability
frida -U -f com.android.settings

# Method 3: Use frida-manager.sh
./frida-manager.sh check
```

### ❌ Incorrect Methods (DO NOT USE):

```bash
frida-ps -U        # Has ADB fallback - always works
frida-ps -Uai      # Has ADB fallback - always works
```

## Common Issues and Solutions

### Issue 1: "need Gadget to attach on jailed Android"

**Symptoms:**
```
Failed to spawn: need Gadget to attach on jailed Android
```

**Cause:** Frida-server is not running (or not running as root)

**Solution:**
```bash
# Ensure root access
adb root

# Start frida-server
adb shell "/data/local/tmp/frida-server -D &"

# Verify it's running
adb shell "ps -A | grep frida-server"

# Try again
frida -U -f tech.httptoolkit.pinning_demo
```

**Note:** The `frida-manager.sh start` command automatically ensures root access before starting the server.

### Issue 2: Frida Not Running After Reboot

**Symptoms:**
- `adb shell "ps -A | grep frida-server"` returns nothing
- Can't spawn apps
- `frida-ps -U` still works (misleading!)

**Cause:** Auto-start didn't work (common on emulators)

**Solution:**
```bash
# Quick fix (recommended)
./frida-manager.sh start

# Or manually
adb root
adb shell "/data/local/tmp/frida-server -D &"
```

### Issue 3: Version Mismatch

**Symptoms:**
```
Failed to attach: unable to communicate with remote frida-server
```

**Cause:** Frida tools and frida-server versions don't match

**Solution:**
```bash
# Check versions
frida --version
adb shell "/data/local/tmp/frida-server --version"

# Update everything
./frida-setup.sh
```

### Issue 4: Can List Processes but Can't Attach/Spawn

**Symptoms:**
- `frida-ps -U` works
- Can't spawn apps
- Can't attach to running apps

**Cause:** You're seeing ADB fallback, not actual Frida functionality

**Solution:**
```bash
# Check if server is actually running
adb shell "ps -A | grep frida-server"

# If nothing shows, start it
./frida-manager.sh start
```

### Issue 5: "adbd cannot run as root in production builds"

**Symptoms:**
```
adbd cannot run as root in production builds
```

**Cause:** Using Google Play system image (doesn't allow root)

**Solution:** Create new AVD with non-Google Play image:
```bash
# List available images
sdkmanager --list | grep system-images

# Install Google APIs (NOT Play)
sdkmanager "system-images;android-33;google_apis;arm64-v8a"

# Create new AVD
avdmanager create avd -n FridaTest -k "system-images;android-33;google_apis;arm64-v8a"

# Start it
emulator -avd FridaTest
```

## Debug Checklist

When Frida isn't working, check these in order:

1. **Is the emulator rooted?**
   ```bash
   adb root
   # Should NOT say "bootloader" or "production"
   ```

2. **Is frida-server running? (Proper check!)**
   ```bash
   adb shell "ps -A | grep frida-server"
   # Should show a frida-server process
   ```

3. **Can you connect to frida-server?**
   ```bash
   frida -U --version
   # Should show version without errors
   ```

4. **Can you spawn apps?**
   ```bash
   frida -U -f com.android.settings
   # Should connect and give you a Frida prompt
   ```

5. **Do versions match?**
   ```bash
   frida --version
   adb shell "/data/local/tmp/frida-server --version"
   # Should be identical
   ```

## Best Practices

### 1. Never Trust frida-ps for Server Status

```bash
# ✗ BAD - unreliable
if frida-ps -U > /dev/null 2>&1; then
    echo "Frida is running"
fi

# ✓ GOOD - reliable
if adb shell "ps -A | grep frida-server" | grep -q "frida-server"; then
    echo "Frida is running"
fi
```

### 2. Always Verify After Reboot

```bash
# After emulator restart, always check:
adb shell "ps -A | grep frida-server"

# If nothing, start it:
./frida-manager.sh start
```

### 3. Test with Spawn, Not Just List

```bash
# ✗ BAD - doesn't test server
frida-ps -Uai

# ✓ GOOD - tests actual functionality
frida -U -f com.android.settings
```

### 4. Keep Versions in Sync

```bash
# Update everything together
./frida-setup.sh
```

## Quick Reference

### Start Frida
```bash
adb root
adb shell "/data/local/tmp/frida-server -D &"
```

### Stop Frida
```bash
adb shell "pkill -9 frida-server"
```

### Check Status (Proper Way)
```bash
adb shell "ps -A | grep frida-server"
```

### Restart Frida
```bash
./frida-manager.sh restart
```

### Update Frida
```bash
./frida-setup.sh
```

## Still Not Working?

1. Restart emulator completely
2. Run frida-setup.sh again
3. Ensure root: `adb root`
4. Manually start: `adb shell "/data/local/tmp/frida-server -D &"`
5. Verify: `adb shell "ps -A | grep frida-server"`
6. Test spawn: `frida -U -f com.android.settings`

If spawn still fails, check if SELinux is interfering:
```bash
adb shell "getenforce"
# If "Enforcing", try:
adb shell "setenforce 0"
```