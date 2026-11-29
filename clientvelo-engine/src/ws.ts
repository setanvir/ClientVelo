import crypto from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import type { Server as HttpServer } from 'node:http';
import type { Duplex } from 'node:stream';

export interface RealtimeEventPayload {
  type:
    | 'connected'
    | 'lead_replied'
    | 'job_started'
    | 'job_completed'
    | 'job_failed'
    | 'campaign_created'
    | 'lead_discovered';
  title: string;
  message: string;
  data?: Record<string, unknown>;
  timestamp: string;
}

const WS_MAGIC_GUID = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11';
const clients = new Set<Duplex>();

/**
 * Encodes a UTF-8 string into a standard RFC 6455 WebSocket text frame.
 */
export function encodeWsTextFrame(payload: string): Buffer {
  const data = Buffer.from(payload, 'utf8');
  const len = data.length;

  if (len < 126) {
    const frame = Buffer.allocUnsafe(2 + len);
    frame[0] = 0x81; // FIN + text opcode
    frame[1] = len;
    data.copy(frame, 2);
    return frame;
  }

  if (len < 65536) {
    const frame = Buffer.allocUnsafe(4 + len);
    frame[0] = 0x81;
    frame[1] = 126;
    frame.writeUInt16BE(len, 2);
    data.copy(frame, 4);
    return frame;
  }

  const frame = Buffer.allocUnsafe(10 + len);
  frame[0] = 0x81;
  frame[1] = 127;
  frame.writeBigUInt64BE(BigInt(len), 2);
  data.copy(frame, 10);
  return frame;
}

/**
 * Broadcasts a structured JSON event to all connected WebSocket clients.
 */
export function broadcastEvent(
  event: Omit<RealtimeEventPayload, 'timestamp'>,
): void {
  const fullEvent: RealtimeEventPayload = {
    ...event,
    timestamp: new Date().toISOString(),
  };
  const frame = encodeWsTextFrame(JSON.stringify(fullEvent));

  for (const socket of clients) {
    if (socket.destroyed || !socket.writable) {
      clients.delete(socket);
      continue;
    }
    try {
      socket.write(frame);
    } catch {
      clients.delete(socket);
    }
  }
}

export function getConnectedWsClientCount(): number {
  return clients.size;
}

/**
 * Attaches an RFC 6455 WebSocket server to an existing Node HTTP server on `/ws`.
 */
export function attachWebSocketServer(
  server: HttpServer,
  sessionToken: string,
): void {
  server.on('upgrade', (req: IncomingMessage, socket: Duplex) => {
    try {
      const url = new URL(req.url || '/', `http://${req.headers.host || '127.0.0.1'}`);
      if (url.pathname !== '/ws') {
        socket.write('HTTP/1.1 404 Not Found\r\n\r\n');
        socket.destroy();
        return;
      }

      const headerToken = req.headers['x-cv-token'];
      const queryToken = url.searchParams.get('token');
      const providedToken =
        (typeof headerToken === 'string' ? headerToken : undefined) ?? queryToken;

      if (!providedToken || providedToken !== sessionToken) {
        socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n');
        socket.destroy();
        return;
      }

      const key = req.headers['sec-websocket-key'];
      if (!key || typeof key !== 'string') {
        socket.write('HTTP/1.1 400 Bad Request\r\n\r\n');
        socket.destroy();
        return;
      }

      const accept = crypto
        .createHash('sha1')
        .update(key + WS_MAGIC_GUID)
        .digest('base64');

      const responseHeaders = [
        'HTTP/1.1 101 Switching Protocols',
        'Upgrade: websocket',
        'Connection: Upgrade',
        `Sec-WebSocket-Accept: ${accept}`,
        '\r\n',
      ].join('\r\n');

      socket.write(responseHeaders);
      clients.add(socket);

      // Send initial handshake event
      const welcome: RealtimeEventPayload = {
        type: 'connected',
        title: 'ClientVelo Live Stream',
        message: 'Connected to ClientVelo real-time event server.',
        timestamp: new Date().toISOString(),
      };
      socket.write(encodeWsTextFrame(JSON.stringify(welcome)));

      // Handle client control frames (ping / close)
      socket.on('data', (chunk: Buffer) => {
        if (chunk.length < 2) return;
        const opcode = chunk[0]! & 0x0f;
        if (opcode === 0x08) {
          // Close frame
          clients.delete(socket);
          socket.end();
        } else if (opcode === 0x09) {
          // Ping -> send Pong (0x8a)
          socket.write(Buffer.from([0x8a, 0x00]));
        }
      });

      socket.on('close', () => clients.delete(socket));
      socket.on('error', () => clients.delete(socket));
    } catch {
      socket.destroy();
    }
  });
}
