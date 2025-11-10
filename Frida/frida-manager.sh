#!/bin/bash

# Frida Server Manager - Check, start, stop, restart Frida

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

check_frida() {
    echo "Checking Frida server status..."

    # Check if frida-server process exists
    if adb shell "ps -A | grep frida-server" | grep -q "frida-server"; then
        echo -e "${GREEN}✓ Frida server is running${NC}"
        PID=$(adb shell "ps -A | grep frida-server" | grep "frida-server" | awk '{print $2}' | head -1)
        echo "PID: $PID"

        # Test basic connection
        if frida -U --version > /dev/null 2>&1; then
            echo -e "${GREEN}✓ Frida connection working${NC}"
            return 0
        else
            echo -e "${YELLOW}⚠ Server running but connection failed${NC}"
            return 1
        fi
    else
        echo -e "${RED}✗ Frida server is not running${NC}"
        return 1
    fi
}

start_frida() {
    echo "Starting Frida server..."
    # Ensure adbd is running as root
    adb root >/dev/null 2>&1
    sleep 1
    adb shell "/data/local/tmp/frida-server -D &"
    sleep 2
    check_frida
}

stop_frida() {
    echo "Stopping Frida server..."
    adb shell "pkill -9 frida-server"
    sleep 1
    echo -e "${GREEN}✓ Frida server stopped${NC}"
}

restart_frida() {
    echo "Restarting Frida server..."
    stop_frida
    start_frida
}

case "$1" in
    start)
        start_frida
        ;;
    stop)
        stop_frida
        ;;
    restart)
        restart_frida
        ;;
    check|status)
        check_frida
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|check}"
        echo ""
        echo "Commands:"
        echo "  start   - Start Frida server"
        echo "  stop    - Stop Frida server"
        echo "  restart - Restart Frida server"
        echo "  check   - Check Frida server status"
        exit 1
        ;;
esac
