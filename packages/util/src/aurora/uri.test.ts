import { describe, expect, test } from "bun:test"
import { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises"
import os from "node:os"
import path from "node:path"
import { auroraOpenPathUri, formatAuroraPathUri, percentEncodeAuroraPath } from "./uri.js"

const CYRILLIC_ENCODED = `%D0%94%D0%BE%D0%BA%D1%83%D0%BC%D0%B5%D0%BD%D1%82%D1%8B/%D0%BE%D1%82%D1%87%D1%91%D1%82%202026.txt`

describe("Aurora path URI", () => {
  test("percent-encodes UTF-8 bytes like Rune", () => {
    expect(percentEncodeAuroraPath("/tmp/Документы/отчёт 2026.txt")).toBe(`/tmp/${CYRILLIC_ENCODED}`)
    expect(percentEncodeAuroraPath("/a-b_c.d~e/f g#?%д")).toBe("/a-b_c.d~e/f%20g%23%3F%25%D0%B4")
  })

  test("formats file:// and file manager directory URIs", () => {
    expect(formatAuroraPathUri("/tmp/Документы/отчёт 2026.txt", false)).toBe(`file:///tmp/${CYRILLIC_ENCODED}`)
    expect(formatAuroraPathUri("/tmp/Документы/отчёт 2026", true)).toBe(
      "aurora-ru.omp.filemanager:openDirectory?/tmp/%D0%94%D0%BE%D0%BA%D1%83%D0%BC%D0%B5%D0%BD%D1%82%D1%8B/%D0%BE%D1%82%D1%87%D1%91%D1%82%202026",
    )
  })

  test("rejects relative and NUL paths", () => {
    expect(formatAuroraPathUri("relative/path", false)).toBeUndefined()
    expect(formatAuroraPathUri("", false)).toBeUndefined()
    expect(formatAuroraPathUri("C:\\tmp\\file.txt", false)).toBeUndefined()
    expect(formatAuroraPathUri("/tmp/bad\0file", false)).toBeUndefined()
    expect(formatAuroraPathUri("/tmp/bad\0dir", true)).toBeUndefined()
  })

  test("resolves real directories and files through stat", async () => {
    const root = await mkdtemp(path.join(os.tmpdir(), "opencode-aurora-uri-"))
    try {
      const directory = path.join(root, "Документы")
      const file = path.join(directory, "отчёт 2026.txt")
      await mkdir(directory)
      await writeFile(file, "data")

      expect(await auroraOpenPathUri(directory)).toBe(`aurora-ru.omp.filemanager:openDirectory?${percentEncodeAuroraPath(directory)}`)
      expect(await auroraOpenPathUri(file)).toBe(`file://${percentEncodeAuroraPath(file)}`)
      expect(await auroraOpenPathUri(path.relative(process.cwd(), file))).toBe(`file://${percentEncodeAuroraPath(file)}`)
      await expect(auroraOpenPathUri(path.join(root, "missing"))).rejects.toThrow()
      await expect(auroraOpenPathUri("")).rejects.toThrow("empty")
      await expect(auroraOpenPathUri(`${file}\0`)).rejects.toThrow()
    } finally {
      await rm(root, { recursive: true, force: true })
    }
  })
})
