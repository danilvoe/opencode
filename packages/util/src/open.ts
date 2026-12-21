import open from "open"
import { runningOnAurora } from "./aurora/platform.js"

export function openUrl(input: string): Promise<unknown> {
  const url = URL.canParse(input) ? new URL(input) : undefined
  if (!url || (url.protocol !== "http:" && url.protocol !== "https:"))
    return Promise.reject(new Error(`Only http and https links can be opened in the browser: ${input}`))
  if (!runningOnAurora()) return open(url.href)
  return openAuroraUrl(url.href)
}

export function openPath(path: string): Promise<unknown> {
  if (!runningOnAurora()) return open(path)
  return openAuroraPath(path)
}

async function openAuroraUrl(href: string) {
  try {
    const { invokeOpenUri } = await import("./aurora/dbus.js")
    await invokeOpenUri(href)
  } catch {
    await open(href)
  }
}

async function openAuroraPath(path: string) {
  try {
    const { auroraOpenPathUri } = await import("./aurora/uri.js")
    const { invokeOpenUri } = await import("./aurora/dbus.js")
    const uri = await auroraOpenPathUri(path)
    await invokeOpenUri(uri)
  } catch {
    await open(path)
  }
}
