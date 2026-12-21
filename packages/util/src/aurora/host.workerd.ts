// workerd: нет доступа к `/etc/os-release` и node:fs, Аврора не определяется.

export function readOsReleaseContent(): string | undefined {
  return undefined
}

export function kernelRelease(): string {
  return ""
}
