import api

proc construct(self: DefaultMonoscopicScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "defaultmonoscopicscreensetupcleanupstrategy_construct".} =
  self.client = client

proc destruct(self: DefaultMonoscopicScreenSetupCleanupStrategy) {.impl: "defaultmonoscopicscreensetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: DefaultMonoscopicScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "defaultmonoscopicscreensetupcleanupstrategy_setupScreen".} =
  ScreenSetupCleanupHelper.setupForStandardUIDrawing(self.client, a0.renderContext[])

proc getEyeRenderingMode(self: DefaultMonoscopicScreenSetupCleanupStrategy): int32 {.impl: "defaultmonoscopicscreensetupcleanupstrategy_getEyeRenderingMode".} =
  1
