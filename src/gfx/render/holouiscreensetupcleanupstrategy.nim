import api

proc construct(self: HoloUIScreenSetupCleanupStrategy, client: ClientInstance) {.impl: "holouiscreensetupcleanupstrategy_construct".} =
  self.client = client
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloUIScreenSetupCleanupStrategy) {.impl: "holouiscreensetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holouiscreensetupcleanupstrategy_setupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  let patch = self.generateMatrixPatch()
  constants.getMatrixPatch(self.savedMatrixPatch)
  constants.setMatrixPatch(patch)
  ScreenSetupCleanupHelper.setupForVRDrawing(self.client, constants)

proc cleanupScreen(self: HoloUIScreenSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holouiscreensetupcleanupstrategy_cleanupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.setMatrixPatch(self.savedMatrixPatch)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc getEyeRenderingMode(self: HoloUIScreenSetupCleanupStrategy): int32 {.impl: "holouiscreensetupcleanupstrategy_getEyeRenderingMode".} =
  if (cast[uint32](self.client.getForceMonoscopic()) and 0xff) == 0:
    if self.client.getOptions().getStereoRendering():
      return 6
  1

proc generateMatrixPatch(self: HoloUIScreenSetupCleanupStrategy): Matrix {.impl: "holouiscreensetupcleanupstrategy_generateMatrixPatch".} =
  self.client.getHoloInput().getTransform(TransformSpace(5), TransformSpace(0xf), TransformSpace(0))
