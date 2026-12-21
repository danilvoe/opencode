import { stat } from "node:fs/promises"
import path from "node:path"

const AURORA_FILEMANAGER_OPEN_DIRECTORY = "aurora-ru.omp.filemanager:openDirectory?"

const encoder = new TextEncoder()

/**
 * Percent-encoding как в Rune: ASCII alnum и `-._~/` остаются как есть,
 * остальные UTF-8 байты кодируются `%XX` в верхнем регистре.
 */
export function percentEncodeAuroraPath(value: string): string {
  let out = ""
  for (const byte of encoder.encode(value)) {
    if (
      (byte >= 0x30 && byte <= 0x39) ||
      (byte >= 0x41 && byte <= 0x5a) ||
      (byte >= 0x61 && byte <= 0x7a) ||
      byte === 0x2d ||
      byte === 0x2e ||
      byte === 0x5f ||
      byte === 0x7e ||
      byte === 0x2f
    ) {
      out += String.fromCharCode(byte)
    } else {
      out += `%${byte.toString(16).toUpperCase().padStart(2, "0")}`
    }
  }
  return out
}

/** URI для `OpenURI`: каталог — схема файлового менеджера Авроры, файл — `file://`. */
export function formatAuroraPathUri(absolutePath: string, isDirectory: boolean): string | undefined {
  if (!absolutePath.startsWith("/") || absolutePath.includes("\0")) return undefined
  const encoded = percentEncodeAuroraPath(absolutePath)
  if (isDirectory) return `${AURORA_FILEMANAGER_OPEN_DIRECTORY}${encoded}`
  return `file://${encoded}`
}

/** Преобразует путь (в том числе относительный) в URI для аврорского `OpenURI`. */
export async function auroraOpenPathUri(input: string): Promise<string> {
  if (!input || input.includes("\0")) throw new Error("Path is empty or contains NUL byte")
  const absolutePath = path.resolve(input)
  const info = await stat(absolutePath)
  const uri = formatAuroraPathUri(absolutePath, info.isDirectory())
  if (!uri) throw new Error(`Cannot build URI for path: ${input}`)
  return uri
}
