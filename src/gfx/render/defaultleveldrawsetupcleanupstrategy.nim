import api

proc construct(self: DefaultLevelDrawSetupCleanupStrategy, client: ClientInstance) {.impl: "defaultleveldrawsetupcleanupstrategy_construct".} =
  self.client = client

proc destruct(self: DefaultLevelDrawSetupCleanupStrategy) {.impl: "defaultleveldrawsetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: DefaultLevelDrawSetupCleanupStrategy, a0: var ScreenContext) {.impl: "defaultleveldrawsetupcleanupstrategy_setupScreen".} = discard

proc getEyeRenderingMode(self: DefaultLevelDrawSetupCleanupStrategy): int32 {.impl: "defaultleveldrawsetupcleanupstrategy_getEyeRenderingMode".} =
  1
