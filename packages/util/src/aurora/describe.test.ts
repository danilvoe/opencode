import { describe, expect, test } from "bun:test"
import { describeAuroraOS } from "./describe.js"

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

describe("describeAuroraOS", () => {
  test("uses the detailed format for Aurora 5.2.2.140 on aarch64", () => {
    expect(describeAuroraOS(T1_OS_RELEASE, "aarch64", "4.14.186")).toBe(
      "Aurora 5.2.2.140 (Khabarovsk) [ID=auroraos; VERSION_ID=5.2.2.140; AURORA_BUILD=140; AURORA_FLAVOUR=release; linux aarch64; kernel 4.14.186]",
    )
  })

  test("describes the x86_64 Aurora emulator", () => {
    const description = describeAuroraOS(EMULATOR_OS_RELEASE, "x86_64", "5.4.0")
    expect(description).toBe(
      "Aurora 5.2.0.180 [ID=auroraos; VERSION_ID=5.2.0.180; AURORA_BUILD=180; AURORA_FLAVOUR=release; linux x86_64; kernel 5.4.0]",
    )
    expect(description).toContain("linux x86_64")
  })

  test("maps Node process.arch values to Linux architecture names", () => {
    expect(describeAuroraOS(T1_OS_RELEASE, "arm64", "4.14.186")).toContain("linux aarch64")
    expect(describeAuroraOS(EMULATOR_OS_RELEASE, "x64", "5.4.0")).toContain("linux x86_64")
    expect(describeAuroraOS(EMULATOR_OS_RELEASE, "ia32", "5.4.0")).toContain("linux i686")
  })

  test("returns undefined for non-Aurora Linux", () => {
    const ubuntu = `NAME="Ubuntu"
ID=ubuntu
PRETTY_NAME="Ubuntu 22.04.3 LTS"
VERSION_ID="22.04"`
    const debian = `NAME="Debian GNU/Linux"
ID=debian
VERSION_ID="12"`
    expect(describeAuroraOS(ubuntu, "x86_64", "6.8.0")).toBeUndefined()
    expect(describeAuroraOS(debian, "x86_64", "6.1.0")).toBeUndefined()
    expect(describeAuroraOS("", "aarch64", "5.0.0")).toBeUndefined()
  })

  test("falls back to NAME/Aurora and optional fields when absent", () => {
    expect(describeAuroraOS("ID=auroraos", "armv7l", "3.10.0")).toBe(
      "Aurora [ID=auroraos; linux armv7l; kernel 3.10.0]",
    )
    expect(
      describeAuroraOS('NAME="Aurora"\nID=auroraos\nVERSION="5.2.2.140"', "aarch64", "4.14.186"),
    ).toBe("Aurora [ID=auroraos; VERSION=5.2.2.140; linux aarch64; kernel 4.14.186]")
    expect(
      describeAuroraOS('PRETTY_NAME="Aurora 5.2.2.140 (Khabarovsk)"\nID=auroraos', "aarch64", "4.14.186"),
    ).toBe("Aurora 5.2.2.140 (Khabarovsk) [ID=auroraos; linux aarch64; kernel 4.14.186]")
  })
})
