#!/bin/bash

# Configuration file for MODEM Linux client
# Edit these values according to your setup

# Mac proxy server settings
MAC_IP=""  # IP address of your Mac (e.g., "192.168.1.100")
MAC_PORT="1080"  # Port where proxy server is running

# Backup files location
BACKUP_DIR="/tmp/modem-backup"

# Network interface (usually auto-detected)
DEFAULT_INTERFACE=""  # Leave empty for auto-detection

# DNS settings
ORIGINAL_DNS_FILE="/etc/resolv.conf"
BACKUP_DNS_FILE="${BACKUP_DIR}/resolv.conf.backup"

# Proxy settings files
PROXY_CONF="/etc/environment"
BACKUP_PROXY_CONF="${BACKUP_DIR}/environment.backup"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions for colored output
error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)"
        exit 1
    fi
}

# Validate MAC_IP is set
check_config() {
    if [[ -z "$MAC_IP" ]]; then
        error "MAC_IP is not set in config.sh"
        error "Please edit config.sh and set your Mac's IP address"
        exit 1
    fi
    
    # Validate IP format
    if ! [[ $MAC_IP =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        error "Invalid IP address format: $MAC_IP"
        exit 1
    fi
}

# Create backup directory
create_backup_dir() {
    mkdir -p "$BACKUP_DIR"
    chmod 700 "$BACKUP_DIR"
}

# Get default network interface
get_default_interface() {
    if [[ -n "$DEFAULT_INTERFACE" ]]; then
        echo "$DEFAULT_INTERFACE"
    else
        # Auto-detect default interface
        ip route | grep default | head -1 | awk '{print $5}'
    fi
}

# Test connectivity to Mac proxy
test_proxy_connection() {
    info "Testing connection to Mac proxy at ${MAC_IP}:${MAC_PORT}..."
    
    # Test basic connectivity
    if ! timeout 5 nc -z "$MAC_IP" "$MAC_PORT" 2>/dev/null; then
        error "Cannot connect to Mac proxy at ${MAC_IP}:${MAC_PORT}"
        error "Make sure:"
        error "1. Mac proxy server is running"
        error "2. Mac IP address is correct: $MAC_IP"
        error "3. Port $MAC_PORT is open"
        error "4. Both machines are on the same network"
        return 1
    fi
    
    success "Mac proxy is reachable"
    return 0
}
