#!/bin/bash
# ProtonVPN NAT-PMP Port Forwarding for Docker Compose
# Adapted from: https://github.com/the-ephus/p2p-port-forward

# CONFIGURATION
VPN_CONTAINER="vpn"
QBIT_CONTAINER="qbittorrent"
VPN_GATEWAY="10.2.0.1"
QBIT_LISTEN_PORT="6881"
LOGFILE="/tmp/natpmp_forward.log"
INTERVAL=45

echo "$(date): NAT-PMP port forwarding script started" | tee -a "$LOGFILE"

# Wait for containers to initialize
sleep 60

# Install natpmpc in VPN container if not present
if ! docker exec "$VPN_CONTAINER" which natpmpc &>/dev/null; then
    echo "$(date): Installing natpmpc in VPN container..." | tee -a "$LOGFILE"
    docker exec "$VPN_CONTAINER" apk add --no-cache libnatpmp natpmpc
fi

# Main loop
while true; do
    echo "===== $(date) =====" | tee -a "$LOGFILE"
    
    # Check if containers are running
    if ! docker inspect -f '{{.State.Running}}' "$VPN_CONTAINER" 2>/dev/null | grep -q true; then
        echo "VPN container not running, waiting..." | tee -a "$LOGFILE"
        sleep "$INTERVAL"
        continue
    fi
    
    # Query NAT-PMP for forwarded port
    NATPMP_OUTPUT=$(docker exec "$VPN_CONTAINER" natpmpc -g "$VPN_GATEWAY" -a 0 0 udp 60 2>&1)
    
    if echo "$NATPMP_OUTPUT" | grep -q "Mapped public port"; then
        VPN_PORT=$(echo "$NATPMP_OUTPUT" | grep "Mapped public port" | awk '{print $4}')
        echo "$(date): ProtonVPN forwarded port: $VPN_PORT" | tee -a "$LOGFILE"
        echo "$(date): Port mapping: $VPN_PORT (VPN) -> $QBIT_LISTEN_PORT (qBittorrent)" | tee -a "$LOGFILE"
    else
        echo "$(date): NAT-PMP query failed: $NATPMP_OUTPUT" | tee -a "$LOGFILE"
    fi
    
    sleep "$INTERVAL"
done
