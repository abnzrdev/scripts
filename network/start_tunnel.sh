#!/bin/bash
# WHAT THIS DOES:
# 1. Starts a proxy server on YOUR laptop (port 1080)
# 2. Digs an SSH tunnel: DGX port 1080 → your laptop port 1080
# 3. Auto-reconnects if the tunnel drops

DGX_HOST="${1:?Usage: ./start_tunnel.sh <dgx-ip>}"
DGX_PORT="${2:-2203}"
DGX_USER="ubuntu"
PROXY_PORT=1080

# Install proxy.py if missing
if ! python3 -c "import proxy" &>/dev/null; then
    echo "Installing proxy.py..."
    pip3 install proxy.py -q
fi

# Start proxy on laptop
echo "[1/2] Starting internet proxy on this machine (port $PROXY_PORT)..."
python3 -m proxy --port $PROXY_PORT --log-level ERROR &
PROXY_PID=$!
sleep 2

echo "[2/2] Opening tunnel to DGX... (Ctrl+C to stop)"

# Clean up proxy when you press Ctrl+C
cleanup() {
    echo "Closing tunnel and proxy..."
    kill $PROXY_PID 2>/dev/null
    exit 0
}
trap cleanup INT TERM

# Keep tunnel alive, auto-reconnect if it drops
while true; do
    ssh -R ${PROXY_PORT}:127.0.0.1:${PROXY_PORT} \
        -p $DGX_PORT \
        -N \
        -o ExitOnForwardFailure=yes \
        -o ServerAliveInterval=20 \
        -o ServerAliveCountMax=3 \
        -o ConnectTimeout=15 \
        ${DGX_USER}@${DGX_HOST}
    echo "⚠️  Tunnel dropped. Reconnecting in 5s..."
    sleep 5
done

