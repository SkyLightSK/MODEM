# Mac Proxy Server

SOCKS5 proxy server that runs on your corporate Mac to share VPN access.

## Installation

```bash
npm install
```

## Usage

### Basic start:
```bash
npm start
```

### With verbose logging:
```bash
npm run dev
```

### Custom port/host:
```bash
PROXY_PORT=8080 PROXY_HOST=192.168.1.100 npm start
```

## Configuration

Environment variables:
- `PROXY_PORT`: Port to listen on (default: 1080)
- `PROXY_HOST`: Host to bind to (default: 0.0.0.0)
- `VERBOSE`: Enable verbose logging (default: false)

## What it does

1. Creates a SOCKS5 proxy server on your Mac
2. Accepts connections from your Linux machine
3. Routes all traffic through Mac's network interface (which has corporate VPN)
4. Returns responses back to Linux

## Corporate Mac Compatibility

- Uses only Node.js built-in modules (no external dependencies that might be blocked)
- No system modifications required
- No admin privileges needed
- Minimal resource usage

## Testing

From your Linux machine:
```bash
curl --socks5 MAC_IP:1080 https://httpbin.org/ip
```

This should show your corporate VPN's IP address.
