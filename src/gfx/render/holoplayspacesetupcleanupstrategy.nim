import api

proc construct(self: HoloPlayspaceSetupCleanupStrategy, client: ClientInstance) {.impl: "holoplayspacesetupcleanupstrategy_construct".} =
  self.client = client
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloPlayspaceSetupCleanupStrategy) {.impl: "holoplayspacesetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloPlayspaceSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoplayspacesetupcleanupstrategy_setupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.getMatrixPatch(self.savedMatrixPatch)
  constants.setMatrixPatch(Matrix.IDENTITY)
  ScreenSetupCleanupHelper.setupForVRDrawing(self.client, constants)

proc cleanupScreen(self: HoloPlayspaceSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoplayspacesetupcleanupstrategy_cleanupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.setMatrixPatch(self.savedMatrixPatch)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc getEyeRenderingMode(self: HoloPlayspaceSetupCleanupStrategy): int32 {.impl: "holoplayspacesetupcleanupstrategy_getEyeRenderingMode".} =
  1
