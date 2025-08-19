# Linux Client Configuration

Scripts to configure your Linux machine to route traffic through your Mac's corporate VPN.

## Quick Setup

1. **Edit configuration:**
   ```bash
   nano config.sh
   # Set your Mac's IP address in MAC_IP variable
   ```

2. **Run setup:**
   ```bash
   sudo ./setup.sh
   ```

3. **Start proxy routing:**
   ```bash
   sudo ./start-proxy.sh
   ```

## Configuration

Edit `config.sh` and set:
- `MAC_IP`: Your Mac's IP address (e.g., "192.168.1.100")
- `MAC_PORT`: Proxy port (default: 1080)

## Scripts

### `setup.sh`
- One-time setup script
- Checks prerequisites
- Creates start/stop scripts
- Validates Mac proxy connectivity

### `start-proxy.sh` (created by setup)
- Configures system to route traffic through Mac
- Sets proxy environment variables
- Configures firewall rules
- Tests connection

### `stop-proxy.sh` (created by setup)
- Restores original network configuration
- Removes proxy settings
- Restores firewall rules

## How it works

1. **System Proxy**: Sets environment variables so applications use SOCKS5 proxy
2. **Firewall Rules**: Ensures Mac proxy traffic is allowed
3. **Backup & Restore**: Safely backs up and restores original settings

## Testing

After starting proxy:
```bash
# Test with curl
curl --socks5 MAC_IP:1080 https://httpbin.org/ip

# Check your external IP
curl https://httpbin.org/ip
```

Both should show your corporate VPN's IP address.

## Troubleshooting

### "Cannot connect to Mac proxy"
- Check Mac proxy server is running: `npm start`
- Verify Mac IP address in config.sh
- Test basic connectivity: `nc -z MAC_IP 1080`

### "Permission denied"
- All scripts must be run with `sudo`
- Scripts need root access to modify network configuration

### "Some apps still use direct connection"
- Some applications ignore system proxy settings
- Restart the application after starting proxy
- Check application-specific proxy settings

## Network Requirements

- Both machines on same network (Wi-Fi/Ethernet)
- Mac proxy port (1080) accessible from Linux
- Root access on Linux machine

## Security Notes

- All traffic goes through corporate network
- Company can monitor all your activity
- Use responsibly and follow company policies
