import { describe, expect, test } from "bun:test"
import { mkdtemp, rm } from "node:fs/promises"
import { createServer } from "node:net"
import type { Server, Socket } from "node:net"
import os from "node:os"
import path from "node:path"
import { invokeOpenUri, parseDbusAddresses } from "./dbus.js"

// Аврора использует Unix-сокет сессионной шины D-Bus; на Windows такого сокета нет.
const unixTest = test.skipIf(process.platform === "win32")

function align(value: number, alignment: number): number {
  const remainder = value % alignment
  return remainder === 0 ? value : value + alignment - remainder
}

function readSignature(buffer: Buffer, offset: number): { value: string; next: number } {
  const length = buffer.readUInt8(offset)
  const value = buffer.subarray(offset + 1, offset + 1 + length).toString("ascii")
  return { value, next: offset + 1 + length + 1 }
}

function readString(buffer: Buffer, offset: number): { value: string; next: number } {
  const start = align(offset, 4)
  const length = buffer.readUInt32LE(start)
  const value = buffer.subarray(start + 4, start + 4 + length).toString("utf8")
  return { value, next: start + 4 + length + 1 }
}

function parseStringDict(buffer: Buffer, offset: number): { entries: Record<string, string>; next: number } {
  const start = align(offset, 4)
  const length = buffer.readUInt32LE(start)
  const dataStart = align(start + 4, 8)
  const end = dataStart + length
  const entries: Record<string, string> = {}
  let cursor = dataStart
  while (cursor < end) {
    cursor = align(cursor, 8)
    const key = readString(buffer, cursor)
    cursor = key.next
    const signature = readSignature(buffer, cursor)
    cursor = signature.next
    if (signature.value !== "s") throw new Error(`Unexpected dict value signature ${signature.value}`)
    const value = readString(buffer, cursor)
    cursor = value.next
    entries[key.value] = value.value
  }
  if (cursor !== end) throw new Error("Dict array overran its declared length")
  return { entries, next: end }
}

function parseHeaderFields(frame: Buffer): {
  fields: Record<number, string>
  bodyStart: number
  bodyLength: number
} {
  const bodyLength = frame.readUInt32LE(4)
  const fieldsLength = frame.readUInt32LE(12)
  const fieldsEnd = 16 + fieldsLength
  const bodyStart = align(fieldsEnd, 8)
  const fields: Record<number, string> = {}
  let offset = 16
  while (offset < fieldsEnd) {
    offset = align(offset, 8)
    if (offset >= fieldsEnd) break
    const code = frame.readUInt8(offset)
    offset += 1
    const signature = readSignature(frame, offset)
    offset = signature.next
    if (signature.value === "o" || signature.value === "s") {
      const value = readString(frame, offset)
      fields[code] = value.value
      offset = value.next
      continue
    }
    if (signature.value === "g") {
      const value = readSignature(frame, offset)
      fields[code] = value.value
      offset = value.next
      continue
    }
    if (signature.value === "u") {
      offset = align(offset, 4)
      fields[code] = String(frame.readUInt32LE(offset))
      offset += 4
      continue
    }
    throw new Error(`Unsupported header field signature ${signature.value}`)
  }
  return { fields, bodyStart, bodyLength }
}

function parseOpenUriBody(body: Buffer): { intent: string; hints: Record<string, string>; request: Record<string, string> } {
  const intent = readString(body, 0)
  const hints = parseStringDict(body, intent.next)
  const request = parseStringDict(body, hints.next)
  if (request.next !== body.length) throw new Error("Unexpected trailing bytes in OpenURI body")
  return { intent: intent.value, hints: hints.entries, request: request.entries }
}

function buildReplyFrame(kind: "return" | "error"): Buffer {
  const header = Buffer.alloc(16)
  header.writeUInt8(0x6c, 0)
  header.writeUInt8(kind === "return" ? 2 : 3, 1)
  header.writeUInt8(0, 2)
  header.writeUInt8(1, 3)
  header.writeUInt32LE(0, 4)
  header.writeUInt32LE(2, 8)

  let field: Buffer
  if (kind === "return") {
    field = Buffer.alloc(8)
    field.writeUInt8(5, 0)
    field.writeUInt8(1, 1)
    field.write("u", 2, "ascii")
    field.writeUInt8(0, 3)
    field.writeUInt32LE(1, 4)
  } else {
    const name = "org.freedesktop.DBus.Error.Failed"
    field = Buffer.alloc(8 + Buffer.byteLength(name) + 1)
    field.writeUInt8(4, 0)
    field.writeUInt8(1, 1)
    field.write("s", 2, "ascii")
    field.writeUInt8(0, 3)
    field.writeUInt32LE(Buffer.byteLength(name), 4)
    field.write(name, 8, "ascii")
    field.writeUInt8(0, 8 + Buffer.byteLength(name))
  }

  header.writeUInt32LE(field.length, 12)
  const padding = align(16 + field.length, 8) - (16 + field.length)
  return Buffer.concat([header, field, Buffer.alloc(padding)])
}

type FakeBusOptions = { reply: "return" | "error"; rejectFirstAuth?: boolean; sendData?: boolean }

type ObservedBus = {
  authLines: string[]
  clientLines: string[]
  frames: Buffer[]
  failure?: unknown
}

async function startFakeBus(options: FakeBusOptions) {
  const directory = await mkdtemp(path.join(os.tmpdir(), "opencode-aurora-dbus-"))
  const socketPath = path.join(directory, "bus")
  const sockets = new Set<Socket>()
  const observed: ObservedBus = { authLines: [], clientLines: [], frames: [] }

  const server: Server = createServer((socket) => {
    sockets.add(socket)
    socket.on("close", () => sockets.delete(socket))
    socket.on("error", (error) => {
      observed.failure = error
    })

    let phase: "auth" | "binary" = "auth"
    let authText = ""
    let binary: Buffer = Buffer.alloc(0)
    let rejected = false
    let dataRequested = false
    const inBinaryPhase = () => phase === "binary"

    const consumeBinary = () => {
      while (binary.length >= 16) {
        const bodyLength = binary.readUInt32LE(4)
        const fieldsLength = binary.readUInt32LE(12)
        const total = align(16 + fieldsLength, 8) + bodyLength
        if (binary.length < total) return
        observed.frames.push(Buffer.from(binary.subarray(0, total)))
        binary = binary.subarray(total)
        socket.write(buildReplyFrame(options.reply))
      }
    }

    const handleLine = (line: string) => {
      observed.clientLines.push(line)
      if (line === "BEGIN") {
        phase = "binary"
        return
      }
      if (line === "DATA") {
        socket.write("OK fake-guid\r\n")
        return
      }
      if (line.startsWith("\0") || line.startsWith("AUTH ")) {
        observed.authLines.push(line)
        if (line.startsWith("\0")) {
          if (options.rejectFirstAuth && !rejected) {
            rejected = true
            socket.write("REJECTED EXTERNAL\r\n")
            return
          }
          if (options.sendData && !dataRequested) {
            dataRequested = true
            socket.write("DATA\r\n")
            return
          }
        }
        socket.write("OK fake-guid\r\n")
      }
    }

    socket.on("data", (chunk: Buffer) => {
      try {
        if (phase === "auth") {
          authText += chunk.toString("latin1")
          while (true) {
            const newline = authText.indexOf("\n")
            if (newline === -1) break
            let line = authText.slice(0, newline)
            if (line.endsWith("\r")) line = line.slice(0, -1)
            authText = authText.slice(newline + 1)
            handleLine(line)
            if (inBinaryPhase()) {
              if (authText.length > 0) {
                binary = Buffer.concat([binary, Buffer.from(authText, "latin1")])
                authText = ""
              }
              break
            }
          }
        } else {
          binary = binary.length === 0 ? chunk : Buffer.concat([binary, chunk])
        }
        if (phase === "binary") consumeBinary()
      } catch (error) {
        observed.failure = error
        socket.destroy()
      }
    })
  })

  await new Promise<void>((resolve, reject) => {
    server.once("error", reject)
    server.listen(socketPath, () => {
      server.removeListener("error", reject)
      resolve()
    })
  })

  const close = async () => {
    for (const socket of sockets) socket.destroy()
    await new Promise<void>((resolve) => server.close(() => resolve()))
    await rm(directory, { recursive: true, force: true })
  }

  return { directory, socketPath, observed, close }
}

describe("parseDbusAddresses", () => {
  test("parses percent-decoded unix path and abstract endpoints", () => {
    expect(parseDbusAddresses("unix:path=%2Ftmp%2Faurora%20bus;tcp:host=localhost;unix:abstract=aurora%2Dbus")).toEqual([
      { kind: "path", path: "/tmp/aurora bus" },
      { kind: "abstract", name: "aurora-bus" },
    ])
    expect(parseDbusAddresses(undefined)).toEqual([])
    expect(parseDbusAddresses("tcp:host=localhost")).toEqual([])
  })
})

describe("invokeOpenUri", () => {
  unixTest("authenticates and encodes InvokeIntent OpenURI bytes", async () => {
    const server = await startFakeBus({ reply: "return" })
    try {
      const encodedSocketPath = encodeURIComponent(server.socketPath)
      const address = `unix:path=${path.join(server.directory, "missing")};unix:path=${encodedSocketPath}`
      const uri = "https://example.com/path?query=1"
      await invokeOpenUri(uri, { address, timeoutMs: 5000 })

      expect(server.observed.failure).toBeUndefined()
      const expectedAuth =
        typeof process.getuid === "function"
          ? `\0AUTH EXTERNAL ${Buffer.from(String(process.getuid()), "ascii").toString("hex")}`
          : "\0AUTH EXTERNAL"
      expect(server.observed.authLines).toEqual([expectedAuth])
      expect(server.observed.frames).toHaveLength(1)

      const frame = server.observed.frames[0]
      expect(frame[0]).toBe(0x6c)
      expect(frame[1]).toBe(1)
      expect(frame[2]).toBe(0)
      expect(frame[3]).toBe(1)
      expect(frame.readUInt32LE(8)).toBe(1)

      const { fields, bodyStart, bodyLength } = parseHeaderFields(frame)
      expect(fields).toMatchObject({
        1: "/ru/omp/RuntimeManager/Intents1",
        2: "ru.omp.RuntimeManager.Intents1",
        3: "InvokeIntent",
        6: "ru.omp.RuntimeManager",
        8: "sa{sv}a{sv}",
      })
      const body = frame.subarray(bodyStart, bodyStart + bodyLength)
      expect(bodyStart + bodyLength).toBe(frame.length)
      expect(parseOpenUriBody(body)).toEqual({ intent: "OpenURI", hints: {}, request: { uri } })
    } finally {
      await server.close()
    }
  })

  unixTest("rejects when D-Bus returns ERROR", async () => {
    const server = await startFakeBus({ reply: "error" })
    try {
      await expect(
        invokeOpenUri("https://example.com/error", {
          address: `unix:path=${server.socketPath}`,
          timeoutMs: 5000,
        }),
      ).rejects.toThrow("ERROR")
      expect(server.observed.failure).toBeUndefined()
      expect(server.observed.frames).toHaveLength(1)
    } finally {
      await server.close()
    }
  })

  unixTest("falls back to AUTH EXTERNAL without identity after REJECTED", async () => {
    const server = await startFakeBus({ reply: "return", rejectFirstAuth: true })
    try {
      await invokeOpenUri("https://example.com/fallback", {
        address: `unix:path=${server.socketPath}`,
        timeoutMs: 5000,
      })
      expect(server.observed.authLines).toHaveLength(2)
      expect(server.observed.authLines[1]).toBe("AUTH EXTERNAL")
      expect(server.observed.frames).toHaveLength(1)
    } finally {
      await server.close()
    }
  })

  unixTest("answers DATA during SASL authentication", async () => {
    const server = await startFakeBus({ reply: "return", sendData: true })
    try {
      await invokeOpenUri("https://example.com/data", {
        address: `unix:path=${server.socketPath}`,
        timeoutMs: 5000,
      })
      expect(server.observed.clientLines).toContain("DATA")
      expect(server.observed.frames).toHaveLength(1)
    } finally {
      await server.close()
    }
  })
})
