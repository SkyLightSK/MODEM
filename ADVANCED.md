# Advanced Configuration & Troubleshooting

## Custom Configuration

### Mac Proxy Server

Environment variables for `mac-proxy/server.js`:

```bash
# Custom port
PROXY_PORT=8080 npm start

# Bind to specific interface
PROXY_HOST=192.168.1.100 npm start

# Enable verbose logging
VERBOSE=true npm start

# All together
PROXY_PORT=8080 PROXY_HOST=192.168.1.100 VERBOSE=true npm start
```

### Linux Client

Edit `linux-client/config.sh`:

```bash
# Custom Mac settings
MAC_IP="10.0.1.50"
MAC_PORT="8080"

# Custom backup location
BACKUP_DIR="/home/user/.modem-backup"

# Specific network interface
DEFAULT_INTERFACE="eth0"
```

## Multiple Mac Machines

If you have multiple Macs with VPN access:

```bash
# config.sh
MAC_IP="192.168.1.100"  # Primary Mac
MAC_IP_BACKUP="192.168.1.101"  # Backup Mac

# Use in scripts:
./start-proxy.sh --mac-ip 192.168.1.101
```

## Application-Specific Configuration

### Git
```bash
git config --global http.proxy socks5://192.168.1.100:1080
git config --global https.proxy socks5://192.168.1.100:1080
```

### npm
```bash
npm config set proxy socks5://192.168.1.100:1080
npm config set https-proxy socks5://192.168.1.100:1080
```

### Docker
```bash
# ~/.docker/config.json
{
  "proxies": {
    "default": {
      "httpProxy": "socks5://192.168.1.100:1080",
      "httpsProxy": "socks5://192.168.1.100:1080"
    }
  }
}
```

### wget
```bash
# ~/.wgetrc
use_proxy=yes
http_proxy=socks5://192.168.1.100:1080
https_proxy=socks5://192.168.1.100:1080
```

## Security Considerations

### Corporate Policy Compliance
- **Always follow your company's IT policies**
- This solution routes ALL traffic through corporate network
- Company can monitor everything you do
- Use only for legitimate business purposes

### Network Security
```bash
# Limit proxy to specific networks only
iptables -I INPUT -s 192.168.1.0/24 -p tcp --dport 1080 -j ACCEPT
iptables -I INPUT -p tcp --dport 1080 -j DROP
```

### Authentication (Optional)
To add basic auth to Mac proxy, edit `server.js`:

```javascript
// In handleAuthentication function
const methods = data.slice(2, 2 + nmethods);

// Support username/password auth (0x02)
if (methods.includes(0x02)) {
    const response = Buffer.from([SOCKS_VERSION, 0x02]);
    clientSocket.write(response);
    // Add username/password verification logic
}
```

## Performance Optimization

### Mac Proxy
```bash
# Increase ulimit for more connections
ulimit -n 4096

# Use specific Node.js options
NODE_OPTIONS="--max-old-space-size=512" npm start
```

### Linux Client
```bash
# Increase connection limits
echo "net.core.somaxconn = 1024" >> /etc/sysctl.conf
echo "net.ipv4.ip_local_port_range = 1024 65535" >> /etc/sysctl.conf
sysctl -p
```

## Monitoring & Logging

### Mac Proxy Monitoring
```bash
# Enable verbose logging
VERBOSE=true npm start

# Log to file
npm start 2>&1 | tee proxy.log

# Monitor connections
netstat -an | grep :1080
```

### Linux Traffic Monitoring
```bash
# Monitor proxy usage
ss -tuln | grep :1080

# Check iptables hits
iptables -L -v -n

# Monitor bandwidth
iftop -i <interface>
```

## Automation Scripts

### Auto-start on Mac Login
Create `~/Library/LaunchAgents/com.modem.proxy.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.modem.proxy</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/local/bin/node</string>
        <string>/path/to/mac-proxy/server.js</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
</dict>
</plist>
```

```bash
launchctl load ~/Library/LaunchAgents/com.modem.proxy.plist
```

### Linux Systemd Service
Create `/etc/systemd/system/modem-client.service`:

```ini
[Unit]
Description=MODEM Proxy Client
After=network.target

[Service]
Type=oneshot
ExecStart=/path/to/linux-client/start-proxy.sh
ExecStop=/path/to/linux-client/stop-proxy.sh
RemainAfterExit=true

[Install]
WantedBy=multi-user.target
```

```bash
systemctl enable modem-client
systemctl start modem-client
```

## Troubleshooting

### Connection Issues

1. **Test basic connectivity:**
   ```bash
   # From Linux to Mac
   ping 192.168.1.100
   nc -z 192.168.1.100 1080
   ```

2. **Check Mac firewall:**
   ```bash
   # macOS - allow port 1080
   sudo pfctl -f /etc/pf.conf
   ```

3. **Verify proxy functionality:**
   ```bash
   curl -v --socks5 192.168.1.100:1080 https://httpbin.org/ip
   ```

### DNS Issues
```bash
# Force DNS through proxy
echo "nameserver 8.8.8.8" > /etc/resolv.conf

# Or use system DNS
unset DNS_OVERRIDE
```

### Application Not Using Proxy
```bash
# Force application through proxychains
apt install proxychains4

# Edit /etc/proxychains4.conf
socks5 192.168.1.100 1080

# Run application
proxychains4 your-application
```

### Mac Proxy Crashes
```bash
# Check Node.js logs
tail -f /var/log/system.log | grep node

# Restart with error handling
while true; do npm start; sleep 5; done
```

## Network Topology Examples

### Home Network
```
Internet ← Router ← [Mac VPN] ← [Linux Dev]
                     ↑
               Corporate VPN
```

### Office Network
```
Internet ← Corporate Firewall ← Office Switch ← [Mac VPN] ← [Linux Dev]
                                                  ↑
                                           Corporate VPN
```

### Complex Setup
```
Internet ← Corporate Network
    ↑
  VPN Server
    ↑
[Mac] ← WiFi ← Router ← Ethernet ← [Linux]
```

## Backup Strategies

### Configuration Backup
```bash
# Backup all configs
tar -czf modem-backup.tar.gz linux-client/ mac-proxy/

# Restore
tar -xzf modem-backup.tar.gz
```

### Network State Backup
```bash
# Before setup
iptables-save > iptables.original
cp /etc/resolv.conf resolv.conf.original
cp /etc/environment environment.original
```

This should cover most advanced use cases and troubleshooting scenarios! 🔧
