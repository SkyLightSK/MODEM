#!/bin/bash

# MODEM - Master start script
# This script helps you start both Mac proxy and Linux client

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

# Functions
error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
info() { echo -e "${BLUE}[INFO]${NC} $1"; }
header() { echo -e "${BOLD}${BLUE}$1${NC}"; }

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

header "🚀 MODEM - Corporate VPN Bypass"
echo "=================================="
echo

# Check which part to start
show_usage() {
    echo "Usage: $0 [mac|linux|check]"
    echo
    echo "Commands:"
    echo "  mac     - Instructions for starting Mac proxy server"
    echo "  linux   - Start Linux client (requires sudo)"
    echo "  check   - Check system status"
    echo "  help    - Show this help"
    echo
    echo "Examples:"
    echo "  $0 mac      # Show Mac setup instructions"
    echo "  $0 linux    # Start Linux client routing"
    echo "  $0 check    # Check if everything is working"
}

start_mac_instructions() {
    header "📱 MAC PROXY SERVER SETUP"
    echo
    info "Run these commands on your Mac (the corporate one with VPN):"
    echo
    echo -e "${YELLOW}cd mac-proxy${NC}"
    echo -e "${YELLOW}npm install${NC}"
    echo -e "${YELLOW}npm start${NC}"
    echo
    success "Keep the Mac proxy running while using MODEM!"
    echo
    info "The Mac proxy will show:"
    echo "🚀 SOCKS5 Proxy Server running on 0.0.0.0:1080"
    echo "📡 Ready to route traffic through corporate VPN"
    echo
    warning "⚠️  Make sure to:"
    warning "1. Connect Mac to corporate VPN first"
    warning "2. Note Mac's IP address for Linux configuration"
    warning "3. Keep Mac proxy running during development"
}

start_linux_client() {
    header "🐧 LINUX CLIENT SETUP"
    echo
    
    # Check if we're on Linux
    if [[ "$OSTYPE" != "linux-gnu"* ]]; then
        error "Linux client can only be started on Linux systems"
        echo
        info "If you're on Mac, use: $0 mac"
        exit 1
    fi
    
    # Check if running as root
    if [[ $EUID -ne 0 ]]; then
        error "Linux client must be run with sudo"
        echo
        info "Try: sudo $0 linux"
        exit 1
    fi
    
    # Check if setup was run
    if [[ ! -f "$SCRIPT_DIR/linux-client/start-proxy.sh" ]]; then
        warning "Linux client not set up yet"
        echo
        info "Running setup first..."
        if [[ -f "$SCRIPT_DIR/linux-client/setup.sh" ]]; then
            cd "$SCRIPT_DIR/linux-client"
            ./setup.sh
        else
            error "Setup script not found. Make sure you have the complete MODEM project."
            exit 1
        fi
    fi
    
    # Start Linux client
    info "Starting Linux client..."
    cd "$SCRIPT_DIR/linux-client"
    
    if [[ -f "start-proxy.sh" ]]; then
        ./start-proxy.sh
    else
        error "start-proxy.sh not found. Run setup first."
        exit 1
    fi
}

check_status() {
    header "🔍 MODEM STATUS CHECK"
    echo
    
    # Check if on Linux
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        info "Checking Linux client status..."
        
        # Check if config exists and has MAC_IP set
        if [[ -f "$SCRIPT_DIR/linux-client/config.sh" ]]; then
            source "$SCRIPT_DIR/linux-client/config.sh" 2>/dev/null || true
            
            if [[ -n "$MAC_IP" ]]; then
                success "✅ Configuration found - Mac IP: $MAC_IP"
                
                # Test connectivity to Mac
                if timeout 3 nc -z "$MAC_IP" "${MAC_PORT:-1080}" 2>/dev/null; then
                    success "✅ Mac proxy is reachable at ${MAC_IP}:${MAC_PORT:-1080}"
                    
                    # Test proxy functionality
                    if timeout 10 curl -s --socks5 "${MAC_IP}:${MAC_PORT:-1080}" https://httpbin.org/ip >/dev/null 2>&1; then
                        success "✅ Proxy is working correctly"
                        
                        # Get external IP
                        EXTERNAL_IP=$(timeout 10 curl -s --socks5 "${MAC_IP}:${MAC_PORT:-1080}" https://httpbin.org/ip 2>/dev/null | grep -o '"origin": "[^"]*"' | cut -d'"' -f4 || echo "unknown")
                        info "🌐 External IP via proxy: $EXTERNAL_IP"
                    else
                        warning "⚠️ Mac proxy reachable but not functioning properly"
                    fi
                else
                    error "❌ Cannot reach Mac proxy at ${MAC_IP}:${MAC_PORT:-1080}"
                    warning "Make sure Mac proxy server is running"
                fi
            else
                warning "⚠️ MAC_IP not configured in config.sh"
            fi
        else
            warning "⚠️ Linux client not configured yet"
            info "Run: sudo $0 linux"
        fi
        
        # Check if proxy is currently active
        if env | grep -q "proxy.*$MAC_IP" 2>/dev/null; then
            success "✅ Proxy environment variables are set"
        else
            info "ℹ️ Proxy not currently active"
        fi
        
    else
        info "Run this on Linux to check client status"
    fi
    
    echo
    info "💡 Complete workflow:"
    info "1. Start Mac proxy: $0 mac"
    info "2. Start Linux client: sudo $0 linux"
    info "3. Check status: $0 check"
}

# Main logic
case "${1:-help}" in
    "mac")
        start_mac_instructions
        ;;
    "linux")
        start_linux_client
        ;;
    "check")
        check_status
        ;;
    "help"|*)
        show_usage
        ;;
esac

echo
