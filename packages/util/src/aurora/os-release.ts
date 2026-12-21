/**
 * Разбор `/etc/os-release` (формат ключ=значение) без зависимостей от node:fs.
 * Понимает комментарии, пустые строки, пробелы вокруг `=` и кавычки.
 */
export function parseOsRelease(content: string): Record<string, string> {
  const result: Record<string, string> = {}
  for (const rawLine of content.split(/\r?\n/)) {
    const line = rawLine.trim()
    if (!line || line.startsWith("#")) continue
    const eq = line.indexOf("=")
    if (eq <= 0) continue
    const key = line.slice(0, eq).trim()
    if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(key)) continue
    result[key] = parseValue(line.slice(eq + 1).trim())
  }
  return result
}

function parseValue(raw: string): string {
  if (raw.startsWith('"')) return parseDoubleQuoted(raw)
  if (raw.startsWith("'")) return parseSingleQuoted(raw)
  return parseUnquoted(raw)
}

function parseDoubleQuoted(raw: string): string {
  let out = ""
  let index = 1
  while (index < raw.length) {
    const char = raw[index]
    if (char === '"') break
    if (char === "\\" && index + 1 < raw.length) {
      const next = raw[index + 1]
      if (next === '"' || next === "\\" || next === "$" || next === "`") {
        out += next
        index += 2
        continue
      }
      out += char
      index += 1
      continue
    }
    out += char
    index += 1
  }
  return out
}

function parseSingleQuoted(raw: string): string {
  const end = raw.indexOf("'", 1)
  return raw.slice(1, end === -1 ? raw.length : end)
}

function parseUnquoted(raw: string): string {
  let out = ""
  let index = 0
  while (index < raw.length) {
    const char = raw[index]
    if (char === "\\" && index + 1 < raw.length) {
      out += raw[index + 1]
      index += 2
      continue
    }
    out += char
    index += 1
  }
  return out
}
