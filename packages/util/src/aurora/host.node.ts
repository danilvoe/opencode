import { readFileSync } from "node:fs"
import os from "node:os"

/** Читает `/etc/os-release`; при ошибке доступа возвращает `undefined`. */
export function readOsReleaseContent(): string | undefined {
  try {
    return readFileSync("/etc/os-release", "utf8")
  } catch {
    return undefined
  }
}

/** Версия ядра текущего хоста (как `os.release()` в Node). */
export function kernelRelease(): string {
  return os.release()
}
