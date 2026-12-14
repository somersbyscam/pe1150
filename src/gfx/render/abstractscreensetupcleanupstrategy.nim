import api

proc cleanupScreen(self: AbstractScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "abstractscreensetupcleanupstrategy_cleanupScreen".} = discard

proc getNumberOfRenderPasses(self: AbstractScreenSetupCleanupStrategy): int32 {.impl: "abstractscreensetupcleanupstrategy_getNumberOfRenderPasses".} =
  1
