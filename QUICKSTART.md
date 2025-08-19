# MODEM - Quick Start Guide

Get your Linux machine routing through Mac's corporate VPN in 5 minutes.

## Prerequisites

### Mac (Corporate Machine):
- Node.js installed (usually available even on locked-down Macs)
- Connected to corporate VPN
- On same network as your Linux machine

### Linux (Development Machine):
- Root access (sudo)
- Basic networking tools (usually pre-installed)
- On same network as Mac

## Step 1: Setup Mac Proxy Server

On your **Mac**:

```bash
# Clone/download the project
cd mac-proxy

# Install (uses only Node.js built-ins, should work on most corporate Macs)
npm install

# Start the proxy server
npm start
```

You should see:
```
🚀 SOCKS5 Proxy Server running on 0.0.0.0:1080
📡 Ready to route traffic through corporate VPN
```

**Keep this running!** This is your proxy server.

## Step 2: Find Mac's IP Address

On your **Mac**, find its IP address:
```bash
# macOS
ifconfig | grep "inet " | grep -v 127.0.0.1

# Should show something like: inet 192.168.1.100
```

## Step 3: Configure Linux Client

On your **Linux** machine:

```bash
cd linux-client

# Edit configuration file
nano config.sh
```

Set your Mac's IP address:
```bash
MAC_IP="192.168.1.100"  # Replace with your Mac's actual IP
```

## Step 4: Setup Linux Client

```bash
# Run setup (only needed once)
sudo ./setup.sh
```

This will:
- Check prerequisites
- Test connection to Mac
- Create start/stop scripts

## Step 5: Start Proxy Routing

```bash
# Start routing all traffic through Mac
sudo ./start-proxy.sh
```

You should see:
```
✅ MODEM proxy is now active!
🌐 All traffic will be routed through Mac (192.168.1.100)
🎉 Proxy test successful! External IP: YOUR_CORPORATE_VPN_IP
```

## Step 6: Test It Works

```bash
# Check your external IP - should show corporate VPN IP
curl https://httpbin.org/ip

# Test specific proxy connection
curl --socks5 192.168.1.100:1080 https://httpbin.org/ip
```

Both should return your corporate VPN's external IP address.

## Stop Proxy Routing

When you're done:
```bash
sudo ./stop-proxy.sh
```

This restores your original network configuration.

## Daily Usage

1. **Start Mac proxy**: `npm start` (in mac-proxy directory)
2. **Start Linux routing**: `sudo ./start-proxy.sh` (in linux-client directory)
3. **Work normally on Linux** - all traffic goes through Mac → Corporate VPN
4. **Stop when done**: `sudo ./stop-proxy.sh`

## Troubleshooting

### "Cannot connect to Mac proxy"
- Mac proxy server not running → start with `npm start`
- Wrong IP address → check Mac's IP with `ifconfig`
- Network connectivity → ping Mac from Linux

### "Permission denied"
- All Linux scripts need `sudo`
- Run: `chmod +x setup.sh start-proxy.sh stop-proxy.sh`

### "Some apps still use direct connection"
- Restart applications after starting proxy
- Some apps need manual proxy configuration

## What's Happening

```
Linux Apps → SOCKS5 Proxy → Mac → Corporate VPN → Internet
```

- Your Linux applications think they're connecting directly
- Traffic gets intercepted and sent to Mac
- Mac forwards everything through its corporate VPN connection
- Corporate network sees traffic coming from Mac (VPN connected)

Perfect for developing on Linux while accessing corporate resources! 🎉
