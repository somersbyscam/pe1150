import api

proc construct(self: HoloHUDScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "holohudscreensetupcleanupstrategy_construct".} =
  construct(HoloUIScreenSetupCleanupStrategy(self), client)

proc destruct(self: HoloHUDScreenSetupCleanupStrategy) {.impl: "holohudscreensetupcleanupstrategy_destruct".} = discard

proc getEyeRenderingMode(self: HoloHUDScreenSetupCleanupStrategy): int32 {.impl: "holohudscreensetupcleanupstrategy_getEyeRenderingMode".} =
  if (cast[uint32](self.client.getHoloInput().getVRHUDRenderMode()) and 0xff) != 0: 0x40 else: 1

proc setupScreen(self: HoloHUDScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holohudscreensetupcleanupstrategy_setupScreen".} =
  if (cast[uint32](self.client.getHoloInput().getVRHUDRenderMode()) and 0xff) == 0:
    HoloUIScreenSetupCleanupStrategy_setupScreen(self, a0)
  else:
    ScreenSetupCleanupHelper.setupForStandardUIDrawing(self.client, a0.renderContext[])

proc cleanupScreen(self: HoloHUDScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holohudscreensetupcleanupstrategy_cleanupScreen".} =
  if (cast[uint32](self.client.getHoloInput().getVRHUDRenderMode()) and 0xff) == 0:
    HoloUIScreenSetupCleanupStrategy_cleanupScreen(self, a0)

proc generateMatrixPatch(self: HoloHUDScreenSetupCleanupStrategy): Matrix {.impl: "holohudscreensetupcleanupstrategy_generateMatrixPatch".} =
  self.client.getGameRenderer().hudDriftPatch
