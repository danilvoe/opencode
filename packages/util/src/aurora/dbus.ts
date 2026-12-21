import { createConnection } from "node:net"
import type { Socket } from "node:net"
import path from "node:path"

const DEFAULT_TIMEOUT_MS = 30_000
const MAX_MESSAGE_LENGTH = 128 * 1024 * 1024
const DESTINATION = "ru.omp.RuntimeManager"
const OBJECT_PATH = "/ru/omp/RuntimeManager/Intents1"
const INTERFACE = "ru.omp.RuntimeManager.Intents1"
const METHOD = "InvokeIntent"

export type DbusEndpoint = { kind: "path"; path: string } | { kind: "abstract"; name: string }

/** Разбирает адрес сессионной шины D-Bus (`unix:path=...`, `unix:abstract=...`, несколько через `;`). */
export function parseDbusAddresses(address: string | undefined): DbusEndpoint[] {
  if (!address) return []
  const endpoints: DbusEndpoint[] = []
  for (const entry of address.split(";")) {
    const endpoint = parseUnixEndpoint(entry)
    if (endpoint) endpoints.push(endpoint)
  }
  return endpoints
}

function parseUnixEndpoint(entry: string): DbusEndpoint | undefined {
  if (!entry.startsWith("unix:")) return undefined
  for (const param of entry.slice("unix:".length).split(",")) {
    const eq = param.indexOf("=")
    if (eq === -1) continue
    const key = param.slice(0, eq)
    const value = percentDecode(param.slice(eq + 1))
    if (!value) continue
    if (key === "path") return { kind: "path", path: value }
    if (key === "abstract") return { kind: "abstract", name: value }
  }
  return undefined
}

function percentDecode(value: string): string {
  const bytes: number[] = []
  const chars = Array.from(value)
  for (let index = 0; index < chars.length; index++) {
    const char = chars[index]
    if (char === "%" && index + 2 < chars.length) {
      const hex = `${chars[index + 1]}${chars[index + 2]}`
      if (/^[0-9A-Fa-f]{2}$/.test(hex)) {
        bytes.push(Number.parseInt(hex, 16))
        index += 2
        continue
      }
    }
    for (const byte of Buffer.from(char, "utf8")) bytes.push(byte)
  }
  return Buffer.from(bytes).toString("utf8")
}

function currentUid(): number | undefined {
  return typeof process.getuid === "function" ? process.getuid() : undefined
}

function resolveEndpoints(explicit?: string): DbusEndpoint[] {
  if (explicit !== undefined) return parseDbusAddresses(explicit)
  const fromEnv = parseDbusAddresses(process.env.DBUS_SESSION_BUS_ADDRESS)
  if (fromEnv.length > 0) return fromEnv
  const endpoints: DbusEndpoint[] = []
  const runtimeDir = process.env.XDG_RUNTIME_DIR
  if (runtimeDir) endpoints.push({ kind: "path", path: path.join(runtimeDir, "bus") })
  const uid = currentUid()
  if (uid !== undefined) endpoints.push({ kind: "path", path: `/run/user/${uid}/bus` })
  return endpoints
}

function connectEndpoint(endpoint: DbusEndpoint): Promise<Socket> {
  return new Promise((resolve, reject) => {
    const target = endpoint.kind === "abstract" ? `\0${endpoint.name}` : endpoint.path
    const socket = createConnection({ path: target })
    const onError = (error: Error) => {
      socket.removeListener("connect", onConnect)
      socket.destroy()
      reject(error)
    }
    const onConnect = () => {
      socket.removeListener("error", onError)
      resolve(socket)
    }
    socket.once("error", onError)
    socket.once("connect", onConnect)
  })
}

async function connectBus(endpoints: DbusEndpoint[]): Promise<Socket> {
  if (endpoints.length === 0) throw new Error("No D-Bus session bus address available")
  let lastError: unknown
  for (const endpoint of endpoints) {
    try {
      return await connectEndpoint(endpoint)
    } catch (error) {
      lastError = error
    }
  }
  throw lastError instanceof Error ? lastError : new Error("Failed to connect to D-Bus session bus")
}

class Encoder {
  private parts: Buffer[] = []
  private size = 0

  align(alignment: number) {
    const remainder = this.size % alignment
    if (remainder === 0) return
    this.bytes(Buffer.alloc(alignment - remainder))
  }

  byte(value: number) {
    this.bytes(Buffer.from([value]))
  }

  bytes(data: Buffer) {
    this.parts.push(data)
    this.size += data.length
  }

  u32(value: number) {
    this.align(4)
    const data = Buffer.alloc(4)
    data.writeUInt32LE(value, 0)
    this.bytes(data)
  }

  string(value: string) {
    const data = Buffer.from(value, "utf8")
    this.align(4)
    this.u32(data.length)
    this.bytes(data)
    this.byte(0)
  }

  signature(value: string) {
    const data = Buffer.from(value, "ascii")
    this.byte(data.length)
    this.bytes(data)
    this.byte(0)
  }

  array(elementAlignment: number, writeElements: () => void) {
    this.align(4)
    const length = Buffer.alloc(4)
    this.bytes(length)
    this.align(elementAlignment)
    const dataStart = this.size
    writeElements()
    length.writeUInt32LE(this.size - dataStart, 0)
  }

  toBuffer(): Buffer {
    return Buffer.concat(this.parts, this.size)
  }
}

function writeHeaderField(
  enc: Encoder,
  code: number,
  innerSignature: string,
  innerAlignment: number,
  writeValue: (target: Encoder) => void,
) {
  enc.align(8)
  enc.byte(code)
  enc.signature(innerSignature)
  enc.align(innerAlignment)
  writeValue(enc)
}

export function encodeOpenUriMessage(uri: string): Buffer {
  const body = new Encoder()
  body.string("OpenURI")
  body.array(8, () => {})
  body.array(8, () => {
    body.align(8)
    body.string("uri")
    body.signature("s")
    body.align(4)
    body.string(uri)
  })

  const bodyBytes = body.toBuffer()
  const header = new Encoder()
  header.byte(0x6c)
  header.byte(1)
  header.byte(0)
  header.byte(1)
  header.u32(bodyBytes.length)
  header.u32(1)
  header.array(8, () => {
    writeHeaderField(header, 1, "o", 4, (target) => target.string(OBJECT_PATH))
    writeHeaderField(header, 2, "s", 4, (target) => target.string(INTERFACE))
    writeHeaderField(header, 3, "s", 4, (target) => target.string(METHOD))
    writeHeaderField(header, 6, "s", 4, (target) => target.string(DESTINATION))
    writeHeaderField(header, 8, "g", 1, (target) => target.signature("sa{sv}a{sv}"))
  })
  header.align(8)
  return Buffer.concat([header.toBuffer(), bodyBytes])
}

/** Вызывает аврорский интент `OpenURI` через `ru.omp.RuntimeManager` по D-Bus. */
export function invokeOpenUri(uri: string, options?: { address?: string; timeoutMs?: number }): Promise<void> {
  const timeoutMs = options?.timeoutMs ?? DEFAULT_TIMEOUT_MS
  return new Promise((resolve, reject) => {
    let settled = false
    let socket: Socket | undefined
    let timer: ReturnType<typeof setTimeout> | undefined

    const finish = (error?: Error) => {
      if (settled) return
      settled = true
      if (timer !== undefined) clearTimeout(timer)
      if (socket) {
        socket.removeAllListeners()
        socket.destroy()
      }
      if (error) reject(error)
      else resolve()
    }

    timer = setTimeout(() => {
      finish(new Error(`D-Bus OpenURI call timed out after ${timeoutMs} ms`))
    }, timeoutMs)

    const run = async () => {
      const connection = await connectBus(resolveEndpoints(options?.address))
      if (settled) {
        connection.destroy()
        return
      }
      socket = connection

      let phase: "auth" | "binary" = "auth"
      let authText = ""
      let binaryBuffer: Buffer = Buffer.alloc(0)
      let sentIdentity = false
      const message = encodeOpenUriMessage(uri)

      const processBinary = () => {
        while (binaryBuffer.length >= 16) {
          const endian = binaryBuffer[0]
          const bigEndian = endian === 0x42
          if (endian !== 0x6c && !bigEndian) {
            finish(new Error("Invalid D-Bus endian marker"))
            return
          }
          if (binaryBuffer[3] !== 1) {
            finish(new Error("Unsupported D-Bus protocol version"))
            return
          }
          const bodyLength = bigEndian ? binaryBuffer.readUInt32BE(4) : binaryBuffer.readUInt32LE(4)
          const fieldsLength = bigEndian ? binaryBuffer.readUInt32BE(12) : binaryBuffer.readUInt32LE(12)
          if (fieldsLength > MAX_MESSAGE_LENGTH || bodyLength > MAX_MESSAGE_LENGTH) {
            finish(new Error("D-Bus message too large"))
            return
          }
          const headerLength = Math.ceil((16 + fieldsLength) / 8) * 8
          const totalLength = headerLength + bodyLength
          if (totalLength > MAX_MESSAGE_LENGTH) {
            finish(new Error("D-Bus message too large"))
            return
          }
          if (binaryBuffer.length < totalLength) return
          const type = binaryBuffer[1]
          binaryBuffer = binaryBuffer.subarray(totalLength)
          if (type === 2) {
            finish()
            return
          }
          if (type === 3) {
            finish(new Error("D-Bus InvokeIntent returned ERROR"))
            return
          }
        }
      }

      const handleAuthLine = (line: string) => {
        if (line === "OK" || line.startsWith("OK ")) {
          phase = "binary"
          connection.write("BEGIN\r\n")
          connection.write(message)
          return
        }
        if (line.startsWith("REJECTED") || line.startsWith("ERROR")) {
          if (sentIdentity) {
            sentIdentity = false
            connection.write("AUTH EXTERNAL\r\n")
            return
          }
          finish(new Error(`D-Bus authentication failed: ${line}`))
          return
        }
        if (line.startsWith("DATA")) connection.write("DATA\r\n")
      }

      const processAuth = (chunk: Buffer) => {
        authText += chunk.toString("latin1")
        while (true) {
          const crlf = authText.indexOf("\r\n")
          const lf = authText.indexOf("\n")
          if (crlf === -1 && lf === -1) return
          const useCrlf = crlf !== -1 && (lf === -1 || crlf < lf)
          const lineEnd = useCrlf ? crlf : lf
          const line = authText.slice(0, lineEnd)
          authText = authText.slice(lineEnd + (useCrlf ? 2 : 1))
          handleAuthLine(line)
          if (settled) return
          if (phase === "binary") {
            if (authText.length > 0) {
              binaryBuffer = Buffer.concat([binaryBuffer, Buffer.from(authText, "latin1")])
              authText = ""
            }
            processBinary()
            return
          }
        }
      }

      connection.on("data", (chunk: Buffer) => {
        if (phase === "auth") {
          processAuth(chunk)
          return
        }
        binaryBuffer = binaryBuffer.length === 0 ? chunk : Buffer.concat([binaryBuffer, chunk])
        processBinary()
      })
      connection.on("error", (error: Error) => finish(error))
      connection.on("close", () => finish(new Error("D-Bus connection closed before reply")))

      const uid = currentUid()
      sentIdentity = uid !== undefined
      const auth =
        uid === undefined
          ? "\0AUTH EXTERNAL\r\n"
          : `\0AUTH EXTERNAL ${Buffer.from(String(uid), "ascii").toString("hex")}\r\n`
      connection.write(auth)
    }

    run().catch((error: unknown) => finish(error instanceof Error ? error : new Error(String(error))))
  })
}
