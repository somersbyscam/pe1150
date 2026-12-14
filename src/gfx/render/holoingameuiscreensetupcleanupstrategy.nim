import api

proc construct(self: HoloIngameUIScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "holoingameuiscreensetupcleanupstrategy_construct".} =
  self.client = client
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloIngameUIScreenSetupCleanupStrategy) {.impl: "holoingameuiscreensetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloIngameUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoingameuiscreensetupcleanupstrategy_setupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  let patch = self.generateMatrixPatch()
  constants.getMatrixPatch(self.savedMatrixPatch)
  constants.setMatrixPatch(patch)
  ScreenSetupCleanupHelper.setupForVRDrawing(self.client, constants)

proc cleanupScreen(self: HoloIngameUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoingameuiscreensetupcleanupstrategy_cleanupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.setMatrixPatch(self.savedMatrixPatch)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc getEyeRenderingMode(self: HoloIngameUIScreenSetupCleanupStrategy): int32 {.impl: "holoingameuiscreensetupcleanupstrategy_getEyeRenderingMode".} =
  int32(self.client.getOptions().getStereoRendering()) * 5 + 1

proc generateMatrixPatch(self: HoloIngameUIScreenSetupCleanupStrategy): Matrix {.impl: "holoingameuiscreensetupcleanupstrategy_generateMatrixPatch".} =
  self.client.getHoloInput().getTransform(TransformSpace(5), TransformSpace(0xf), TransformSpace(9))
