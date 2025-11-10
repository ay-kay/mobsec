# Frida Setup - Quick Reference

## One-Time Setup

```bash
chmod +x frida-setup.sh frida-manager.sh
./frida-setup.sh
```

## After Every Emulator Reboot

```bash
./frida-manager.sh start
```

Or manually:
```bash
adb root  # Ensure root access
adb shell "/data/local/tmp/frida-server -D &"
```

## Check if Running

```bash
adb shell "ps -A | grep frida-server"
```

**Don't use `frida-ps -U`** - it has ADB fallback and always works even when server isn't running.

## Test It

```bash
# Test spawning an app
frida -U -f com.android.settings

# Or attach to a running app
frida -U tech.httptoolkit.pinning_demo
```

## Update Frida

```bash
./frida-setup.sh
```

## Troubleshooting

**Can't spawn apps?**
```bash
adb shell "ps -A | grep frida-server"  # Check if running
./frida-manager.sh start               # Start if not running
```

**Version mismatch?**
```bash
./frida-setup.sh  # Updates everything
```

## Useful Commands

```bash
# Check
./frida-manager.sh check

# Start
./frida-manager.sh start

# Stop
./frida-manager.sh stop

# Restart
./frida-manager.sh restart
```

That's it! Remember: **Frida doesn't auto-start, run `./frida-manager.sh start` after each reboot.**