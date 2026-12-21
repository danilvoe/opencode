import { Effect } from "effect"
import { runningOnAurora } from "@opencode/util/aurora/platform"

export { runningOnAurora }

export const auroraUpdateMessage =
  "OpenCode is installed from the Aurora OS package ru.lifeteo.opencode. Update it through APM or install a newer RPM; self-update is disabled."

export const auroraUninstallMessage =
  "OpenCode is installed from the Aurora OS package ru.lifeteo.opencode. Remove it through APM or uninstall the RPM package; self-uninstall is disabled."

export const auroraUpdateSkipReason = "aurora-package"

export function auroraUpdateUnavailable() {
  return { type: "unavailable" as const, message: auroraUpdateMessage }
}

export function auroraUpdateBlocked() {
  return new Error(auroraUpdateMessage)
}

export function auroraUninstallBlocked() {
  return new Error(auroraUninstallMessage)
}

export function auroraInspectSkipped(): Effect.Effect<undefined, never, never> {
  return Effect.logInfo("update check skipped", { reason: auroraUpdateSkipReason }).pipe(Effect.as(undefined))
}
