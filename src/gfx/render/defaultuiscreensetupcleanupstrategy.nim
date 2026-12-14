import api

proc construct(self: DefaultUIScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "defaultuiscreensetupcleanupstrategy_construct".} =
  self.client = client

proc destruct(self: DefaultUIScreenSetupCleanupStrategy) {.impl: "defaultuiscreensetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: DefaultUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "defaultuiscreensetupcleanupstrategy_setupScreen".} =
  ScreenSetupCleanupHelper.setupForStandardUIDrawing(self.client, a0.renderContext[])

proc clearScreen(self: DefaultUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "defaultuiscreensetupcleanupstrategy_clearScreen".} =
  ScreenSetupCleanupHelper.setupForStandardUIDrawing(self.client, a0.renderContext[])

proc getEyeRenderingMode(self: DefaultUIScreenSetupCleanupStrategy): int32 {.impl: "defaultuiscreensetupcleanupstrategy_getEyeRenderingMode".} =
  if self.client.isLivingroomMode(): 8 else: 0x40
