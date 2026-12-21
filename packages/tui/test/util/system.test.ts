import { expect, test } from "bun:test"
import { release } from "node:os"
import { runningOnAurora } from "@opencode/util/aurora/platform"
import { describeOS } from "../../src/util/system"

test("describes the operating system", () => {
  const actual = describeOS()
  if (runningOnAurora()) {
    expect(actual).toContain("Aurora")
    return
  }
  const name =
    process.platform === "darwin"
      ? "macOS"
      : process.platform === "win32"
        ? "Windows"
        : process.platform === "linux"
          ? "Linux"
          : process.platform
  // Under emulation on Windows ARM64, process.arch reads x64 but PROCESSOR_IDENTIFIER still names the ARM host.
  const emulated =
    process.platform === "win32" && process.arch === "x64" && process.env.PROCESSOR_IDENTIFIER?.startsWith("ARM")
  expect(actual).toBe(`${name} ${release()} (${process.arch}${emulated ? ", emulated on ARM64" : ""})`)
})
