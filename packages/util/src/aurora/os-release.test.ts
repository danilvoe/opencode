import { describe, expect, test } from "bun:test"
import { kernelRelease, readOsReleaseContent } from "./host.workerd.js"
import { parseOsRelease } from "./os-release.js"
import { isAuroraOsRelease } from "./platform.js"

const T1_OS_RELEASE = `NAME="Aurora"
ID=auroraos
VERSION="5.2.2.140 (Khabarovsk)"
VERSION_ID=5.2.2.140
PRETTY_NAME="Aurora 5.2.2.140 (Khabarovsk)"
AURORA_BUILD=140
AURORA_FLAVOUR=release`

const EMULATOR_OS_RELEASE = `NAME="Aurora"
ID=auroraos
VERSION="5.2.0.180"
VERSION_ID=5.2.0.180
PRETTY_NAME="Aurora 5.2.0.180"
AURORA_BUILD=180
AURORA_FLAVOUR=release`

const UBUNTU_OS_RELEASE = `NAME="Ubuntu"
VERSION="22.04.3 LTS (Jammy Jellyfish)"
ID=ubuntu
ID_LIKE=debian
PRETTY_NAME="Ubuntu 22.04.3 LTS"
VERSION_ID="22.04"`

const DEBIAN_OS_RELEASE = `PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"
NAME="Debian GNU/Linux"
VERSION_ID="12"
VERSION="12 (bookworm)"
VERSION_CODENAME=bookworm
ID=debian`

describe("parseOsRelease", () => {
  test("parses Aurora 5.2.2.140 fields from TrustPhone T1", () => {
    expect(parseOsRelease(T1_OS_RELEASE)).toEqual({
      NAME: "Aurora",
      ID: "auroraos",
      VERSION: "5.2.2.140 (Khabarovsk)",
      VERSION_ID: "5.2.2.140",
      PRETTY_NAME: "Aurora 5.2.2.140 (Khabarovsk)",
      AURORA_BUILD: "140",
      AURORA_FLAVOUR: "release",
    })
  })

  test("parses Aurora emulator sample and regular Linux releases", () => {
    expect(parseOsRelease(EMULATOR_OS_RELEASE)).toMatchObject({
      ID: "auroraos",
      VERSION_ID: "5.2.0.180",
      PRETTY_NAME: "Aurora 5.2.0.180",
    })
    expect(parseOsRelease(UBUNTU_OS_RELEASE)).toMatchObject({ ID: "ubuntu", PRETTY_NAME: "Ubuntu 22.04.3 LTS" })
    expect(parseOsRelease(DEBIAN_OS_RELEASE)).toMatchObject({ ID: "debian", VERSION_ID: "12" })
  })

  test("handles spaces, comments, quotes and escapes", () => {
    const content = [
      "# comment",
      "  NAME = \"Aurora \\\"Test\\\" \\\\ \\$ \\`\"  ",
      "ID = 'auroraos'",
      'VERSION_ID = "5.2.2.140" # trailing comment',
      "UNQUOTED = plain value with spaces",
      "EMPTY=",
      "not-a-key-line",
      "SINGLE='single quoted value'",
      "ESCAPED_UNQUOTED = a\\ b",
    ].join("\n")

    expect(parseOsRelease(content)).toEqual({
      NAME: "Aurora \"Test\" \\ $ `",
      ID: "auroraos",
      VERSION_ID: "5.2.2.140",
      UNQUOTED: "plain value with spaces",
      EMPTY: "",
      SINGLE: "single quoted value",
      ESCAPED_UNQUOTED: "a b",
    })
  })

  test("ignores blank content and malformed lines", () => {
    expect(parseOsRelease("")).toEqual({})
    expect(parseOsRelease("\n# only a comment\n=value\nNO_EQUALS\n")).toEqual({})
  })
})

describe("isAuroraOsRelease", () => {
  test("detects Aurora but not regular Linux", () => {
    expect(isAuroraOsRelease(T1_OS_RELEASE)).toBe(true)
    expect(isAuroraOsRelease(EMULATOR_OS_RELEASE)).toBe(true)
    expect(isAuroraOsRelease(UBUNTU_OS_RELEASE)).toBe(false)
    expect(isAuroraOsRelease(DEBIAN_OS_RELEASE)).toBe(false)
    expect(isAuroraOsRelease("")).toBe(false)
  })

  test("workerd host source exposes no os-release and no kernel", () => {
    expect(readOsReleaseContent()).toBeUndefined()
    expect(kernelRelease()).toBe("")
  })
})
