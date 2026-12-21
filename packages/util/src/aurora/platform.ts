import { readOsReleaseContent } from "#aurora-host"
import { parseOsRelease } from "./os-release.js"

let detected: boolean | undefined

/** Чистая проверка: описывает ли содержимое os-release ОС Аврора. */
export function isAuroraOsRelease(content: string): boolean {
  return parseOsRelease(content).ID === "auroraos"
}

/**
 * Определяет, запущено ли приложение на ОС Аврора.
 * Только Linux читает `/etc/os-release`; результат кэшируется на процесс.
 */
export function runningOnAurora(): boolean {
  if (detected !== undefined) return detected
  detected = typeof process !== "undefined" && process.platform === "linux" && detectFromHost()
  return detected
}

function detectFromHost(): boolean {
  const content = readOsReleaseContent()
  return content !== undefined && isAuroraOsRelease(content)
}
