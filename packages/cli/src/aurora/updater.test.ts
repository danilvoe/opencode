import { describe, expect, test } from "bun:test"
import { Effect } from "effect"
import {
  auroraInspectSkipped,
  auroraUninstallBlocked,
  auroraUninstallMessage,
  auroraUpdateBlocked,
  auroraUpdateMessage,
  auroraUpdateSkipReason,
  auroraUpdateUnavailable,
} from "./updater"

describe("aurora updater", () => {
  test("explains package-managed updates and uninstall", () => {
    expect(auroraUpdateMessage).toBe(
      "OpenCode is installed from the Aurora OS package ru.lifeteo.opencode. Update it through APM or install a newer RPM; self-update is disabled.",
    )
    expect(auroraUninstallMessage).toBe(
      "OpenCode is installed from the Aurora OS package ru.lifeteo.opencode. Remove it through APM or uninstall the RPM package; self-uninstall is disabled.",
    )
    for (const message of [auroraUpdateMessage, auroraUninstallMessage]) {
      expect(message).toContain("APM")
      expect(message).toContain("RPM")
      expect(message).toContain("ru.lifeteo.opencode")
    }
  })

  test("reports updates as unavailable", () => {
    expect(auroraUpdateUnavailable()).toEqual({ type: "unavailable", message: auroraUpdateMessage })
  })

  test("blocks self-update and self-uninstall with clear errors", () => {
    const update = auroraUpdateBlocked()
    expect(update).toBeInstanceOf(Error)
    expect(update.message).toBe(auroraUpdateMessage)
    const uninstall = auroraUninstallBlocked()
    expect(uninstall).toBeInstanceOf(Error)
    expect(uninstall.message).toBe(auroraUninstallMessage)
  })

  test("skips the update check without doing work", async () => {
    expect(auroraUpdateSkipReason).toBe("aurora-package")
    expect(await Effect.runPromise(auroraInspectSkipped())).toBeUndefined()
  })
})
