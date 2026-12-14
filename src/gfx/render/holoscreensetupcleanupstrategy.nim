import api

proc construct(self: HoloScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "holoscreensetupcleanupstrategy_construct".} =
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloScreenSetupCleanupStrategy) {.impl: "holoscreensetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoscreensetupcleanupstrategy_setupScreen".} =
  a0.globalConstantBuffers.worldConstantsHolographic.getMatrixPatch(self.savedMatrixPatch)
  a0.globalConstantBuffers.worldConstantsHolographic.resetViewProjOverride()
  a0.globalConstantBuffers.worldConstantsHolographic.setMatrixPatch(Matrix.IDENTITY)

proc cleanupScreen(self: HoloScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoscreensetupcleanupstrategy_cleanupScreen".} =
  a0.globalConstantBuffers.worldConstantsHolographic.setMatrixPatch(self.savedMatrixPatch)

proc getEyeRenderingMode(self: HoloScreenSetupCleanupStrategy): int32 {.impl: "holoscreensetupcleanupstrategy_getEyeRenderingMode".} =
  8
