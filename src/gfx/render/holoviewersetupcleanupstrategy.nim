import api

proc construct(self: HoloViewerSetupCleanupStrategy, client: ClientInstance) {.impl: "holoviewersetupcleanupstrategy_construct".} =
  self.client = client
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloViewerSetupCleanupStrategy) {.impl: "holoviewersetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloViewerSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoviewersetupcleanupstrategy_setupScreen".} =
  let patch = self.client.getHoloInput().getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(0))
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.getMatrixPatch(self.savedMatrixPatch)
  constants.setMatrixPatch(patch)
  ScreenSetupCleanupHelper.setupForVRDrawing(self.client, constants)

proc generateMatrixPatch(self: HoloViewerSetupCleanupStrategy): Matrix {.impl: "holoviewersetupcleanupstrategy_generateMatrixPatch".} =
  self.client.getHoloInput().getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(0))

proc cleanupScreen(self: HoloViewerSetupCleanupStrategy, a0: var ScreenContext) {.impl: "holoviewersetupcleanupstrategy_cleanupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.setMatrixPatch(self.savedMatrixPatch)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc getEyeRenderingMode(self: HoloViewerSetupCleanupStrategy): int32 {.impl: "holoviewersetupcleanupstrategy_getEyeRenderingMode".} =
  6
