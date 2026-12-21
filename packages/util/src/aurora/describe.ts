import { kernelRelease, readOsReleaseContent } from "#aurora-host"
import { parseOsRelease } from "./os-release.js"
import { runningOnAurora } from "./platform.js"

/** Имя архитектуры Linux (`uname -m`) для значения `process.arch`. */
export function linuxArchitecture(arch: string): string {
  if (arch === "x64") return "x86_64"
  if (arch === "arm64") return "aarch64"
  if (arch === "ia32") return "i686"
  return arch
}

/**
 * Подробное описание ОС Аврора по содержимому `/etc/os-release`.
 * Для не-Авроры возвращает `undefined`.
 */
export function describeAuroraOS(content: string, arch: string, kernelRelease: string): string | undefined {
  const release = parseOsRelease(content)
  if (release.ID !== "auroraos") return undefined
  const name = release.PRETTY_NAME || release.NAME || "Aurora"
  const details = [`ID=${release.ID}`]
  if (release.VERSION_ID) details.push(`VERSION_ID=${release.VERSION_ID}`)
  else if (release.VERSION) details.push(`VERSION=${release.VERSION}`)
  if (release.AURORA_BUILD) details.push(`AURORA_BUILD=${release.AURORA_BUILD}`)
  if (release.AURORA_FLAVOUR) details.push(`AURORA_FLAVOUR=${release.AURORA_FLAVOUR}`)
  details.push(`linux ${linuxArchitecture(arch)}`)
  details.push(`kernel ${kernelRelease}`)
  return `${name} [${details.join("; ")}]`
}

const state: { computed: boolean; value: string | undefined } = { computed: false, value: undefined }

/** Описание текущей ОС Авроры (ленивый кэш); вне Авроры — `undefined`. */
export function currentAuroraOsDescription(): string | undefined {
  if (state.computed) return state.value
  state.computed = true
  if (!runningOnAurora()) return undefined
  const content = readOsReleaseContent()
  if (content === undefined) return undefined
  state.value = describeAuroraOS(content, process.arch, kernelRelease())
  return state.value
}

/** Платформа для описаний: подробная строка Авроры либо прежний `process.platform`. */
export function describePlatform(): string {
  return currentAuroraOsDescription() ?? process.platform
}
