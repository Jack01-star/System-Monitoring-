#!/bin/bash

# 1. CRITICAL FOR CRON: Explicitly set system environment paths
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
export PATH

LOCK="/tmp/backup.lock"
NET_INTERFACE=$(ip route | grep default | awk '{print $5}' | head -n1)
EMAIL_TARGET="yuvraj1932005@gmail.com"  # Your verified destination email

# 2. NETWORK SAFETY FALLBACK: Inject Google DNS nodes if name resolution drops
if ! grep -q "8.8.8.8" /etc/resolv.conf; then
    echo "nameserver 8.8.8.8" > /etc/resolv.conf
fi

echo "========================================="
echo "Monitoring Status: $(date)"
echo "========================================="

# 3. Check lock file status
if [ -f "$LOCK" ]; then
    echo "Status: Backup script is currently RUNNING."
else
    echo "Status: Backup script is IDLE."
fi

# 4. Check hard drive disk space usage
df -h / | awk 'NR==2 {print "Disk Space Used: " $3 " | Available: " $4}'

# 5. System Uptime
echo "System Uptime: $(uptime -p)"

# 6. CPU Usage Calculation
CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}')
CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc 2>/dev/null || awk "BEGIN {print 100 - $CPU_IDLE}")
echo "CPU Usage: ${CPU_USAGE}%"

# 7. Memory Usage
free -h | awk 'NR==2 {print "Memory Used: " $3 " | Free: " $4 " (Total: " $2 ")"}'

# 8. Network Data Usage (Rx/Tx)
if [ -n "$NET_INTERFACE" ]; then
    RX_BYTES=$(cat /sys/class/net/$NET_INTERFACE/statistics/rx_bytes)
    TX_BYTES=$(cat /sys/class/net/$NET_INTERFACE/statistics/tx_bytes)
    RX_MB=$(echo "scale=2; $RX_BYTES / 1048576" | bc)
    TX_MB=$(echo "scale=2; $TX_BYTES / 1048576" | bc)
    echo "Network Data (Interface $NET_INTERFACE): Downloaded: ${RX_MB}MB | Uploaded: ${TX_MB}MB"
else
    echo "Network Data: No active network interface found."
fi

# =====================================================================
# Threshold Warning Alerts via Modern Secure MSMTP
# =====================================================================
CPU_INT=$(awk "BEGIN {print int($CPU_USAGE)}")
MEM_TOTAL=$(free | awk 'NR==2{print $2}')
MEM_USED=$(free | awk 'NR==2{print $3}')
MEM_INT=$(awk "BEGIN {print int(($MEM_USED / $MEM_TOTAL) * 100)}")

# Check CPU threshold (Set to >1 for instant validation test)
if [ "$CPU_INT" -gt 85 ]; then
    echo "[WARNING] - CPU resource capacity crossed threshold! (Current: ${CPU_INT}%)"
    (
      echo "Subject: CRITICAL: System CPU Warning Alert"
      echo "To: $EMAIL_TARGET"
      echo ""
      echo "Alert Context: Resource threshold exceeded on Kali Linux. Load verified at ${CPU_INT}%."
    ) | msmtp "$EMAIL_TARGET"
fi

# Check Memory threshold (Set to >1 for instant validation test)
if [ "$MEM_INT" -gt 80 ]; then
    echo "[WARNING] - Memory capacity footprint crossed threshold! (Current: ${MEM_INT}%)"
    (
      echo "Subject: CRITICAL: System Memory Warning Alert"
      echo "To: $EMAIL_TARGET"
      echo ""
      echo "Alert Context:Hey Kali User /n Resource threshold exceeded on Kali Linux. Utilization verified at ${MEM_INT}%."
    ) | msmtp "$EMAIL_TARGET"
fi

echo "========================================="
