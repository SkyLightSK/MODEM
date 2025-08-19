#!/usr/bin/env node

const net = require('net');
const dns = require('dns');
const util = require('util');

// Configuration
const CONFIG = {
  port: process.env.PROXY_PORT || 1080,
  host: process.env.PROXY_HOST || '0.0.0.0',
  verbose: process.argv.includes('--verbose') || process.env.VERBOSE === 'true'
};

// SOCKS5 constants
const SOCKS_VERSION = 0x05;
const COMMAND_CONNECT = 0x01;
const ATYP_IPV4 = 0x01;
const ATYP_DOMAINNAME = 0x03;
const ATYP_IPV6 = 0x04;
const REPLY_SUCCESS = 0x00;
const REPLY_GENERAL_FAILURE = 0x01;
const REPLY_CONNECTION_NOT_ALLOWED = 0x02;
const REPLY_NETWORK_UNREACHABLE = 0x03;
const REPLY_HOST_UNREACHABLE = 0x04;
const REPLY_CONNECTION_REFUSED = 0x05;

class SOCKS5Server {
  constructor(options = {}) {
    this.port = options.port || CONFIG.port;
    this.host = options.host || CONFIG.host;
    this.verbose = options.verbose || CONFIG.verbose;
    this.server = null;
    this.connections = new Set();
  }

  log(message, ...args) {
    if (this.verbose) {
      console.log(`[${new Date().toISOString()}] ${message}`, ...args);
    }
  }

  error(message, ...args) {
    console.error(`[${new Date().toISOString()}] ERROR: ${message}`, ...args);
  }

  info(message, ...args) {
    console.log(`[${new Date().toISOString()}] ${message}`, ...args);
  }

  start() {
    return new Promise((resolve, reject) => {
      this.server = net.createServer((clientSocket) => {
        this.handleConnection(clientSocket);
      });

      this.server.on('error', (err) => {
        this.error('Server error:', err.message);
        reject(err);
      });

      this.server.listen(this.port, this.host, () => {
        this.info(`🚀 SOCKS5 Proxy Server running on ${this.host}:${this.port}`);
        this.info(`📡 Ready to route traffic through corporate VPN`);
        this.info(`🔧 Verbose logging: ${this.verbose ? 'ON' : 'OFF'}`);
        resolve();
      });
    });
  }

  stop() {
    return new Promise((resolve) => {
      if (this.server) {
        // Close all active connections
        this.connections.forEach(conn => {
          try {
            conn.destroy();
          } catch (e) {
            // Ignore errors when destroying connections
          }
        });
        this.connections.clear();

        this.server.close(() => {
          this.info('Server stopped');
          resolve();
        });
      } else {
        resolve();
      }
    });
  }

  handleConnection(clientSocket) {
    this.connections.add(clientSocket);
    this.log('New client connection from', clientSocket.remoteAddress);

    let stage = 'auth';
    let targetSocket = null;

    clientSocket.on('data', (data) => {
      try {
        if (stage === 'auth') {
          this.handleAuthentication(clientSocket, data);
          stage = 'request';
        } else if (stage === 'request') {
          this.handleRequest(clientSocket, data);
          stage = 'relay';
        }
      } catch (err) {
        this.error('Error handling client data:', err.message);
        this.closeConnection(clientSocket, targetSocket);
      }
    });

    clientSocket.on('error', (err) => {
      this.log('Client socket error:', err.message);
      this.closeConnection(clientSocket, targetSocket);
    });

    clientSocket.on('close', () => {
      this.log('Client disconnected');
      this.connections.delete(clientSocket);
      if (targetSocket) {
        targetSocket.destroy();
      }
    });
  }

  handleAuthentication(clientSocket, data) {
    if (data.length < 3 || data[0] !== SOCKS_VERSION) {
      throw new Error('Invalid SOCKS version');
    }

    const nmethods = data[1];
    const methods = data.slice(2, 2 + nmethods);

    // We support "no authentication" method (0x00)
    if (methods.includes(0x00)) {
      // Send authentication response: version + chosen method
      const response = Buffer.from([SOCKS_VERSION, 0x00]);
      clientSocket.write(response);
      this.log('Authentication successful (no auth)');
    } else {
      // No acceptable authentication method
      const response = Buffer.from([SOCKS_VERSION, 0xFF]);
      clientSocket.write(response);
      throw new Error('No acceptable authentication method');
    }
  }

  handleRequest(clientSocket, data) {
    if (data.length < 10 || data[0] !== SOCKS_VERSION) {
      throw new Error('Invalid SOCKS request');
    }

    const cmd = data[1];
    const atyp = data[3];

    if (cmd !== COMMAND_CONNECT) {
      this.sendReply(clientSocket, REPLY_GENERAL_FAILURE);
      throw new Error('Only CONNECT command is supported');
    }

    let targetHost, targetPort, addressLength;

    if (atyp === ATYP_IPV4) {
      // IPv4 address
      targetHost = `${data[4]}.${data[5]}.${data[6]}.${data[7]}`;
      targetPort = data.readUInt16BE(8);
      addressLength = 4;
    } else if (atyp === ATYP_DOMAINNAME) {
      // Domain name
      const domainLength = data[4];
      targetHost = data.slice(5, 5 + domainLength).toString();
      targetPort = data.readUInt16BE(5 + domainLength);
      addressLength = 1 + domainLength;
    } else {
      this.sendReply(clientSocket, REPLY_GENERAL_FAILURE);
      throw new Error('Address type not supported');
    }

    this.log(`Connecting to ${targetHost}:${targetPort}`);
    this.connectToTarget(clientSocket, targetHost, targetPort);
  }

  connectToTarget(clientSocket, targetHost, targetPort) {
    const targetSocket = net.createConnection(targetPort, targetHost);

    targetSocket.on('connect', () => {
      this.log(`Connected to ${targetHost}:${targetPort}`);
      
      // Send success reply
      this.sendReply(clientSocket, REPLY_SUCCESS, targetHost, targetPort);
      
      // Start relaying data
      this.startRelay(clientSocket, targetSocket);
    });

    targetSocket.on('error', (err) => {
      this.log(`Connection to ${targetHost}:${targetPort} failed:`, err.message);
      
      let replyCode = REPLY_GENERAL_FAILURE;
      if (err.code === 'ENOTFOUND') {
        replyCode = REPLY_HOST_UNREACHABLE;
      } else if (err.code === 'ECONNREFUSED') {
        replyCode = REPLY_CONNECTION_REFUSED;
      } else if (err.code === 'ENETUNREACH') {
        replyCode = REPLY_NETWORK_UNREACHABLE;
      }
      
      this.sendReply(clientSocket, replyCode);
      this.closeConnection(clientSocket, targetSocket);
    });

    targetSocket.on('close', () => {
      this.log(`Target connection closed`);
      this.closeConnection(clientSocket, targetSocket);
    });
  }

  sendReply(clientSocket, reply, boundHost = '0.0.0.0', boundPort = 0) {
    const response = Buffer.alloc(10);
    response[0] = SOCKS_VERSION;  // SOCKS version
    response[1] = reply;          // Reply code
    response[2] = 0x00;           // Reserved
    response[3] = ATYP_IPV4;      // Address type (IPv4)
    
    // Bound address (IPv4)
    const hostParts = boundHost.split('.');
    if (hostParts.length === 4) {
      response[4] = parseInt(hostParts[0]);
      response[5] = parseInt(hostParts[1]);
      response[6] = parseInt(hostParts[2]);
      response[7] = parseInt(hostParts[3]);
    } else {
      // Default to 0.0.0.0
      response[4] = response[5] = response[6] = response[7] = 0;
    }
    
    // Bound port
    response.writeUInt16BE(boundPort, 8);
    
    clientSocket.write(response);
  }

  startRelay(clientSocket, targetSocket) {
    // Relay data from client to target
    clientSocket.on('data', (data) => {
      if (targetSocket && !targetSocket.destroyed) {
        targetSocket.write(data);
      }
    });

    // Relay data from target to client
    targetSocket.on('data', (data) => {
      if (clientSocket && !clientSocket.destroyed) {
        clientSocket.write(data);
      }
    });

    // Handle connection cleanup
    const cleanup = () => {
      this.closeConnection(clientSocket, targetSocket);
    };

    clientSocket.on('close', cleanup);
    clientSocket.on('error', cleanup);
    targetSocket.on('close', cleanup);
    targetSocket.on('error', cleanup);
  }

  closeConnection(clientSocket, targetSocket) {
    try {
      if (clientSocket && !clientSocket.destroyed) {
        clientSocket.destroy();
      }
    } catch (e) {
      // Ignore errors
    }

    try {
      if (targetSocket && !targetSocket.destroyed) {
        targetSocket.destroy();
      }
    } catch (e) {
      // Ignore errors
    }
  }
}

// Signal handling for graceful shutdown
const server = new SOCKS5Server();

process.on('SIGINT', async () => {
  console.log('\n🛑 Received SIGINT, shutting down gracefully...');
  await server.stop();
  process.exit(0);
});

process.on('SIGTERM', async () => {
  console.log('\n🛑 Received SIGTERM, shutting down gracefully...');
  await server.stop();
  process.exit(0);
});

process.on('uncaughtException', (err) => {
  console.error('Uncaught Exception:', err);
  process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});

// Start the server
server.start().catch((err) => {
  console.error('Failed to start server:', err.message);
  process.exit(1);
});
