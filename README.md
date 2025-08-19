# MODEM - Corporate VPN Bypass Solution

## The Problem (На английском для кода, но суть понятна)

This project solves a common corporate nightmare: you have a shitty corporate Mac with VPN that you can't do anything useful on, but you want to develop on your Linux machine while routing traffic through the corporate VPN.

**Scenario:**
- Corporate Mac: Has VPN access but is locked down (can't install much)
- Linux Development Machine: Your actual work environment but no corporate network access
- Goal: Route all Linux traffic through Mac's corporate VPN

## Solution Architecture

This project consists of two parts:

### 1. Mac Proxy Server (`mac-proxy/`)
- Lightweight Node.js SOCKS5 proxy server
- Runs on your corporate Mac (even the shitty one)
- Minimal dependencies that should install on most locked-down systems
- Routes traffic through Mac's network interface (which has VPN)

### 2. Linux Client Configuration (`linux-client/`)
- Scripts to configure your Linux machine to route traffic through Mac
- Automatic proxy configuration
- Easy start/stop scripts

## Quick Start

### Super Simple - Use Master Scripts:
```bash
# Show Mac setup instructions
./start-modem.sh mac

# Start Linux client (after Mac is running)
sudo ./start-modem.sh linux

# Stop everything
sudo ./stop-modem.sh
```

### Manual Setup:

#### On Mac (The Corporate Piece of Shit):
```bash
cd mac-proxy
npm install
npm start
```

#### On Linux (Your Actual Development Machine):
```bash
cd linux-client
# Edit config.sh and set your Mac's IP
sudo ./setup.sh
sudo ./start-proxy.sh
```

## How It Works

1. Mac runs a SOCKS5 proxy server on port 1080
2. Linux configures system to route traffic through Mac's IP:1080
3. All your Linux traffic goes through Mac → Corporate VPN → Internet
4. You can develop on Linux while accessing corporate resources

## Requirements

### Mac:
- Node.js (most corporate Macs have this or can install it)
- Network connectivity to your Linux machine

### Linux:
- Root access (for network configuration)
- `iptables` and basic networking tools

## Why This Works on Corporate Mac

- Uses only Node.js (usually allowed)
- No system-level changes required
- No admin privileges needed
- Just runs a simple network proxy

## Security Note

This routes ALL your Linux traffic through the corporate network. Be mindful of what you're doing - your company can see everything.

---

*Built with rage against corporate IT policies* 🖕

