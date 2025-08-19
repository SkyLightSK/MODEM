#!/bin/bash

# MODEM - Master stop script
# This script helps you stop MODEM routing and restore normal networking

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

header "🛑 MODEM - Stop Proxy Routing"
echo "================================"
echo

# Check if we're on Linux
if [[ "$OSTYPE" != "linux-gnu"* ]]; then
    info "This script stops Linux client routing."
    info "To stop Mac proxy server, press Ctrl+C in the Mac terminal."
    echo
    warning "If you're on Mac:"
    warning "1. Go to the terminal running 'npm start'"
    warning "2. Press Ctrl+C to stop the proxy server"
    exit 0
fi

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    error "This script must be run with sudo to modify network settings"
    echo
    info "Try: sudo $0"
    exit 1
fi

# Check if Linux client exists
if [[ ! -f "$SCRIPT_DIR/linux-client/stop-proxy.sh" ]]; then
    warning "Linux client stop script not found"
    echo
    info "Either:"
    info "1. MODEM was never set up"
    info "2. Proxy routing is not currently active"
    echo
    exit 0
fi

# Stop Linux client
info "Stopping Linux proxy routing..."
cd "$SCRIPT_DIR/linux-client"

if [[ -f "stop-proxy.sh" ]]; then
    ./stop-proxy.sh
    echo
    success "🎉 MODEM proxy routing stopped successfully!"
    echo
    info "💡 Your network configuration has been restored"
    info "💡 Applications should now use direct internet connection"
    echo
    warning "⚠️  You may need to restart some applications for changes to take effect"
    echo
    info "🔄 To restart MODEM later:"
    info "   Mac: npm start (in mac-proxy directory)"
    info "   Linux: sudo ./start-modem.sh linux"
else
    error "Stop script not found"
    exit 1
fi
