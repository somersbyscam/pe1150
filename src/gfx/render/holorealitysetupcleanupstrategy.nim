import api

proc construct(self: HoloRealitySetupCleanupStrategy, client: ClientInstance) {.impl: "holorealitysetupcleanupstrategy_construct".} =
  self.client = client
  self.savedMatrixPatch = Matrix.IDENTITY

proc destruct(self: HoloRealitySetupCleanupStrategy) {.impl: "holorealitysetupcleanupstrategy_destruct".} = discard

proc setupScreen(self: HoloRealitySetupCleanupStrategy, a0: var ScreenContext) {.impl: "holorealitysetupcleanupstrategy_setupScreen".} =
  let patch = self.generateMatrixPatch()
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.getMatrixPatch(self.savedMatrixPatch)
  constants.setMatrixPatch(patch)
  let holo = self.client.getHoloInput()
  var viewLeft = holo.getTransform(TransformSpace(0xf), TransformSpace(0x15), TransformSpace(0))
  var viewRight = holo.getTransform(TransformSpace(0xf), TransformSpace(0x16), TransformSpace(0))
  var projLeft = holo.getTransform(TransformSpace(0x15), TransformSpace(0x17), TransformSpace(0))
  var projRight = holo.getTransform(TransformSpace(0x16), TransformSpace(0x18), TransformSpace(0))
  if not self.client.isRealityFullVRMode():
    self.adjustProjectionMatrixForRealityMode(projLeft, projRight)
  constants.setViewProjOverrides(viewLeft, projLeft, viewRight, projRight)

proc generateMatrixPatch(self: HoloRealitySetupCleanupStrategy): Matrix {.impl: "holorealitysetupcleanupstrategy_generateMatrixPatch".} =
  let factor = self.client.getRealityModeFrameFactor()
  let holo = self.client.getHoloInput()
  let world = holo.getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(0xe))
  let frame = holo.getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(0xa))
  if 0.0'f32 >= factor: world else: frame

func frameSign(v: float32): float32 =
  if v < 0.0'f32: 1.0'f32 elif 0.0'f32 < v: -1.0'f32 else: 0.0'f32

proc adjustProjectionMatrixForRealityMode(self: HoloRealitySetupCleanupStrategy, a0: var Matrix, a1: var Matrix) {.impl: "holorealitysetupcleanupstrategy_adjustProjectionMatrixForRealityMode".} =
  let holo = self.client.getHoloInput()
  let transition = self.client.getGameRenderer().transitionScreenMat
  let left = holo.getTransform(TransformSpace(0xf), TransformSpace(0x15), TransformSpace(0))
  let right = holo.getTransform(TransformSpace(0xf), TransformSpace(0x16), TransformSpace(0))
  let p = glmMul(left, transition)
  let lx = p.m[8]
  let ly = p.m[9]
  let lz = p.m[10]
  let leftSide = p.m[12] * lx
  let leftDepth = p.m[14] * lz
  let q = glmMul(right, transition)
  let rx = q.m[8]
  let ry = q.m[9]
  let rz = q.m[10]
  let distLeft = (p.m[13] * -ly - leftSide) - leftDepth
  let rightSide = q.m[12] * rx
  let rightDepth = q.m[14] * rz
  let minimum = holo.getMinimumLivingRoomFrameDistance()
  if not (distLeft >= minimum):
    return
  let distRight = (q.m[13] * -ry - rightSide) - rightDepth
  if not (distRight >= minimum):
    return
  let one = 1.0'f32
  block:
    let w = -distLeft
    let xTerm = (frameSign(lx) / a0.m[0]) * -lx - lz
    let yTerm = (frameSign(ly) / a0.m[5]) * -ly
    let s = one / ((((one - a0.m[10]) / a0.m[14]) * w + yTerm) + xTerm)
    a0.m[2] = -lx * s
    a0.m[6] = -ly * s
    a0.m[14] = s * w
    a0.m[10] = -lz * s + one
  block:
    let w = -distRight
    let xTerm = (frameSign(rx) / a1.m[0]) * -rx - rz
    let yTerm = (frameSign(ry) / a1.m[5]) * -ry
    let s = one / ((((one - a1.m[10]) / a1.m[14]) * w + yTerm) + xTerm)
    a1.m[2] = -rx * s
    a1.m[6] = -ry * s
    a1.m[14] = s * w
    a1.m[10] = -rz * s + one

proc adjustProjMat(self: HoloRealitySetupCleanupStrategy, projection: var Matrix, a1: Vec4) {.impl: "holorealitysetupcleanupstrategy_adjustProjMat".} =
  let one = 1.0'f32
  let signX = if 0.0'f32 < a1.x: one elif a1.x < 0.0'f32: -1.0'f32 else: 0.0'f32
  let signY = if 0.0'f32 < a1.y: one elif a1.y < 0.0'f32: -1.0'f32 else: 0.0'f32
  let xTerm = (signX / projection.m[0]) * a1.x
  let yTerm = (signY / projection.m[5]) * a1.y
  let wTerm = ((one - projection.m[10]) / projection.m[14]) * a1.w
  let s = one / (((yTerm + xTerm) + wTerm) + a1.z)
  projection.m[2] = a1.x * s
  projection.m[6] = a1.y * s
  projection.m[14] = s * a1.w
  projection.m[10] = a1.z * s + one
proc cleanupScreen(self: HoloRealitySetupCleanupStrategy, a0: var ScreenContext) {.impl: "holorealitysetupcleanupstrategy_cleanupScreen".} =
  let constants = a0.globalConstantBuffers.worldConstantsHolographic
  constants.setMatrixPatch(self.savedMatrixPatch)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc getEyeRenderingMode(self: HoloRealitySetupCleanupStrategy): int32 {.impl: "holorealitysetupcleanupstrategy_getEyeRenderingMode".} =
  int32(self.client.getOptions().getStereoRendering()) * 5 + 1
