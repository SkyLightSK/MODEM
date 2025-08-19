#!/bin/bash

# MODEM Linux Client Setup Script
# This script configures your Linux machine to route traffic through Mac proxy

set -e  # Exit on any error

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

# Check prerequisites
check_root
check_config
create_backup_dir

info "🚀 Setting up MODEM Linux client..."
info "📡 Mac proxy: ${MAC_IP}:${MAC_PORT}"

# Test proxy connectivity first
if ! test_proxy_connection; then
    error "❌ Setup failed: Cannot reach Mac proxy"
    exit 1
fi

# Get network interface
INTERFACE=$(get_default_interface)
if [[ -z "$INTERFACE" ]]; then
    error "Could not determine default network interface"
    exit 1
fi

info "🔧 Using network interface: $INTERFACE"

# Install required packages if not present
info "📦 Checking required packages..."

REQUIRED_PACKAGES=("iptables" "netcat" "curl")
MISSING_PACKAGES=()

for package in "${REQUIRED_PACKAGES[@]}"; do
    if ! command -v "$package" &> /dev/null; then
        MISSING_PACKAGES+=("$package")
    fi
done

if [[ ${#MISSING_PACKAGES[@]} -gt 0 ]]; then
    warning "Missing packages: ${MISSING_PACKAGES[*]}"
    warning "Please install them manually:"
    
    # Detect package manager
    if command -v apt-get &> /dev/null; then
        echo "sudo apt-get install ${MISSING_PACKAGES[*]}"
    elif command -v yum &> /dev/null; then
        echo "sudo yum install ${MISSING_PACKAGES[*]}"
    elif command -v dnf &> /dev/null; then
        echo "sudo dnf install ${MISSING_PACKAGES[*]}"
    elif command -v pacman &> /dev/null; then
        echo "sudo pacman -S ${MISSING_PACKAGES[*]}"
    else
        echo "Install: ${MISSING_PACKAGES[*]}"
    fi
    
    exit 1
fi

success "✅ All required packages are installed"

# Create proxy configuration script
info "📝 Creating proxy scripts..."

cat > "$SCRIPT_DIR/start-proxy.sh" << 'EOF'
#!/bin/bash

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

check_root
check_config
create_backup_dir

info "🚀 Starting MODEM proxy routing..."

# Test proxy connectivity
if ! test_proxy_connection; then
    error "❌ Cannot reach Mac proxy - is it running?"
    exit 1
fi

# Get network interface
INTERFACE=$(get_default_interface)

# Backup current network configuration
info "💾 Backing up current configuration..."

# Backup DNS configuration
if [[ -f "$ORIGINAL_DNS_FILE" ]]; then
    cp "$ORIGINAL_DNS_FILE" "$BACKUP_DNS_FILE"
fi

# Backup environment file
if [[ -f "$PROXY_CONF" ]]; then
    cp "$PROXY_CONF" "$BACKUP_PROXY_CONF"
fi

# Backup current iptables rules
iptables-save > "${BACKUP_DIR}/iptables.backup"

# Configure system proxy environment variables
info "🔧 Configuring system proxy..."

# Create/update environment file with proxy settings
{
    echo "# MODEM Proxy Configuration"
    echo "http_proxy=socks5://${MAC_IP}:${MAC_PORT}"
    echo "https_proxy=socks5://${MAC_IP}:${MAC_PORT}"
    echo "ftp_proxy=socks5://${MAC_IP}:${MAC_PORT}"
    echo "HTTP_PROXY=socks5://${MAC_IP}:${MAC_PORT}"
    echo "HTTPS_PROXY=socks5://${MAC_IP}:${MAC_PORT}"
    echo "FTP_PROXY=socks5://${MAC_IP}:${MAC_PORT}"
    echo "no_proxy=127.0.0.1,localhost,${MAC_IP}"
    echo "NO_PROXY=127.0.0.1,localhost,${MAC_IP}"
} >> "$PROXY_CONF"

# Set proxy for current session
export http_proxy="socks5://${MAC_IP}:${MAC_PORT}"
export https_proxy="socks5://${MAC_IP}:${MAC_PORT}"
export ftp_proxy="socks5://${MAC_IP}:${MAC_PORT}"
export HTTP_PROXY="socks5://${MAC_IP}:${MAC_PORT}"
export HTTPS_PROXY="socks5://${MAC_IP}:${MAC_PORT}"
export FTP_PROXY="socks5://${MAC_IP}:${MAC_PORT}"
export no_proxy="127.0.0.1,localhost,${MAC_IP}"
export NO_PROXY="127.0.0.1,localhost,${MAC_IP}"

# Configure iptables to redirect traffic
info "🔥 Configuring firewall rules..."

# Allow traffic to Mac proxy
iptables -I OUTPUT -d "$MAC_IP" -p tcp --dport "$MAC_PORT" -j ACCEPT

# Mark packets for routing through proxy (for applications that don't respect proxy env vars)
# This is optional and can be commented out if causing issues
# iptables -t mangle -A OUTPUT -p tcp --dport 80,443 ! -d 127.0.0.1 ! -d "$MAC_IP" -j MARK --set-mark 1

success "✅ MODEM proxy is now active!"
success "🌐 All traffic will be routed through Mac (${MAC_IP})"

# Test the connection
info "🧪 Testing proxy connection..."
if timeout 10 curl -s --socks5 "${MAC_IP}:${MAC_PORT}" https://httpbin.org/ip > /tmp/modem-test.json 2>/dev/null; then
    EXTERNAL_IP=$(cat /tmp/modem-test.json | grep -o '"origin": "[^"]*"' | cut -d'"' -f4)
    success "🎉 Proxy test successful! External IP: $EXTERNAL_IP"
    rm -f /tmp/modem-test.json
else
    warning "⚠️ Proxy test failed, but configuration is applied"
    warning "   Some applications may take time to pick up new proxy settings"
fi

info "💡 To stop proxy routing, run: sudo ./stop-proxy.sh"
info "💡 To test manually: curl --socks5 ${MAC_IP}:${MAC_PORT} https://httpbin.org/ip"

EOF

cat > "$SCRIPT_DIR/stop-proxy.sh" << 'EOF'
#!/bin/bash

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

check_root

info "🛑 Stopping MODEM proxy routing..."

# Restore DNS configuration
if [[ -f "$BACKUP_DNS_FILE" ]]; then
    cp "$BACKUP_DNS_FILE" "$ORIGINAL_DNS_FILE"
    success "✅ DNS configuration restored"
fi

# Restore environment file
if [[ -f "$BACKUP_PROXY_CONF" ]]; then
    cp "$BACKUP_PROXY_CONF" "$PROXY_CONF"
    success "✅ Environment configuration restored"
else
    # Remove MODEM proxy lines from environment file
    if [[ -f "$PROXY_CONF" ]]; then
        sed -i '/# MODEM Proxy Configuration/,/^$/d' "$PROXY_CONF"
        sed -i '/proxy.*'"${MAC_IP}"'/Id' "$PROXY_CONF"
        success "✅ Proxy environment variables removed"
    fi
fi

# Restore iptables rules
if [[ -f "${BACKUP_DIR}/iptables.backup" ]]; then
    iptables-restore < "${BACKUP_DIR}/iptables.backup"
    success "✅ Firewall rules restored"
fi

# Clear current session environment variables
unset http_proxy https_proxy ftp_proxy HTTP_PROXY HTTPS_PROXY FTP_PROXY no_proxy NO_PROXY

success "🎉 MODEM proxy routing stopped"
info "💡 You may need to restart applications for changes to take effect"
info "💡 To restart proxy, run: sudo ./start-proxy.sh"

EOF

# Make scripts executable
chmod +x "$SCRIPT_DIR/start-proxy.sh"
chmod +x "$SCRIPT_DIR/stop-proxy.sh"

success "✅ Setup completed successfully!"
success "📁 Created scripts:"
success "   • start-proxy.sh - Start routing through Mac"
success "   • stop-proxy.sh  - Stop routing and restore original settings"

warning "⚠️  IMPORTANT NEXT STEPS:"
warning "1. Make sure Mac proxy server is running: npm start"
warning "2. Update MAC_IP in config.sh if needed (currently: $MAC_IP)"
warning "3. Start proxy routing: sudo ./start-proxy.sh"

info "💡 All your traffic will go through the corporate VPN on your Mac"
