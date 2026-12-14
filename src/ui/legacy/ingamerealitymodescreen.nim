import gamemath
import api
import gfx/entity/gfxentitytypes
import gfx/models/gfxmodelstypes

func absf(x: float32): float32 =
  cast[float32](cast[uint32](x) and 0x7fffffff'u32)

func deadbanded(value, deadband: float32): float32 =
  if value <= deadband:
    if not (value >= -deadband):
      return (value + deadband) / (1.0'f32 - deadband)
    return 0
  (value - deadband) / (1.0'f32 - deadband)

proc heldBow(player: Player): bool =
  player.isUsingItem() and player.getItemInUse().item == Item.mBow

proc construct(self: InGameRealityModeScreen, game: MinecraftGame, client: ClientInstance) {.impl: "ingamerealitymodescreen_construct".} =
  construct(InGamePlayScreen(self), game, client)
  self.transitionTarget = 0
  self.unk1c0 = false
  self.pitchAssistAngle = 0
  self.gazeAdjust = 0
  self.rawStick = Vec2(x: 0, y: 0)
  self.smoothStick = Vec2(x: 0, y: 0)
  self.holoscreenHalfWidth = 1.0
  self.aimDirection = Vec3(x: 0, y: 0, z: 0)
  self.aimSettleFrames = 0
  self.cursorDirection = Vec3(x: 0, y: 0, z: 1.0)
  self.frameVisible = false
  self.stickyHit = false
  self.cursorOrigin = Vec3(x: 0, y: 0, z: 0)
  self.cursorBrightness = 0
  self.hitResult = initHitResult()
  self.holoscreenHalfWidth = game.getHoloscreenHalfWidth()

proc destruct(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_destruct".} =
  self.client.getGameRenderer().unk250 = 0
  self.client.getHoloInput().resetScreenLocationOffset()
  self.client.getGameRenderer().unk260 = 0
  self.client.getHoloInput().unk280.z = 1.0
  InGamePlayScreen_destruct(self)

proc init(self: InGameRealityModeScreen, width: int32, height: int32) {.impl: "ingamerealitymodescreen_init".} =
  InGamePlayScreen_init(self, width, height)
  self.dropVRAnchor()
  var location = Matrix.IDENTITY
  for i in 0 .. 3:
    location.m[12 + i] = location.m[12 + i] - (location.m[8 + i] + location.m[8 + i])
  self.client.getHoloInput().setScreenLocation(location)
  self.client.setRealityModeFrameFactor(0.0)
  self.transitionTarget = 0
  self.transitionFactor = 0
  self.prevTransitionFactor = 0
  self.cutoutFade = 0
  self.unk1e0 = 0
  self.client.getHoloInput().unk2ac = cast[float32](0x3e99999a'u32)
  self.client.getVoiceSystem().switchToGrammar(MCGrammar(4))
  self.aimSettleFrames = 5

proc dropVRAnchor(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_dropVRAnchor".} =
  discard self.client.getHoloInput().getTransformZDir(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  self.client.getGameRenderer().unk25c = 0
  self.client.getGameRenderer().unk276 = true

proc setHoloMode(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_setHoloMode".} =
  self.client.setClientPlayMode(ClientPlayMode(4))

proc preLevelRender(self: InGameRealityModeScreen, context: var ScreenContext) {.impl: "ingamerealitymodescreen_preLevelRender".} =
  InGamePlayScreen_preLevelRender(self, context)
  self.frameVisible = false
  if not self.client.isRealityFullVRMode():
    let minDistance = self.client.getHoloInput().getMinimumLivingRoomFrameDistance()
    let frame = self.client.getHoloInput().getTransform(TransformSpace(7), TransformSpace(10), TransformSpace(0))
    let head = self.client.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(7), TransformSpace(0xf))
    if not (minDistance > glmMul(frame, head).m[14]):
      self.frameVisible = true
      self.setCorrectViewProj(context.globalConstantBuffers.worldConstantsHolographic)
      self.client.getHolosceneRenderer().renderLivingRoom()
      var placement = Matrix.IDENTITY
      let origin = self.client.getHoloInput().getTransformTranslation(TransformSpace(10), TransformSpace(7), TransformSpace(0))
      var frameWidth, frameHeight: float32
      self.client.getGameRenderer().getHoloLevelWidthHeight(frameWidth, frameHeight)
      let renderer = self.client.getHolosceneRenderer()
      placement.m[12] = origin.x
      placement.m[13] = origin.y
      placement.m[14] = origin.z
      placement.m[15] = 1.0
      renderer.renderFrame_Level(frameWidth * 0.5'f32, placement)
      let cube = self.client.getHoloInput().getTransform(TransformSpace(10), TransformSpace(1), TransformSpace(2)).m
      var point = Vec3(x: cube[12], y: cube[13], z: cube[14])
      var plane = Vec4(x: cube[8], y: cube[9], z: cube[10], w: cube[14] * cube[10] + cube[13] * cube[9] + cube[12] * cube[8])
      self.client.getGameRenderer().setInsideCubePlane(plane, point)
      context.renderContext[].clearDepthStencilBuffer()
      self.screenSetupCleanup.setupScreen(context)
      self.drawOneToOneCutoutStencil()
      ScreenSetupCleanupHelper.cleanupFromVRDrawing(context.globalConstantBuffers.worldConstantsHolographic)
  self.updateTurnStickRawProcessing()
  if self.client.getOptions().getResetPlayerAlignment():
    self.client.getHoloInput().resetBaseFrameOfReference(1.0, false)
    self.client.getGameRenderer().unk276 = true
    self.client.getOptions().setResetPlayerAlignment(false)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(context.globalConstantBuffers.worldConstantsHolographic)
  self.SetupTransitionForRender(context.uiScreenContext.unkc)

proc drawOneToOneCutoutStencil(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_drawOneToOneCutoutStencil".} =
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  var saved = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  constants.getMatrixPatch(saved)
  constants.setMatrixPatch(self.client.getGameRenderer().transitionScreenMat)
  var halfWidth, halfHeight: float32
  self.client.getGameRenderer().getHoloLevelWidthHeight(halfWidth, halfHeight)
  halfWidth = halfWidth * 0.5'f32
  halfHeight = 0.5'f32 * halfHeight
  ShaderColor.currentShaderColor.setColor(Color(r: 0, g: 0, b: 0, a: 0))
  let tess = Tessellator.instance
  tess.begin(McePrimitiveMode(2), 0xc)
  tess.vertex(-1000.0, 1000.0, -0.03125)
  tess.vertex(1000.0, 1000.0, -0.03125)
  tess.vertex(1000.0, -1000.0, -0.03125)
  tess.vertex(-1000.0, -1000.0, -0.03125)
  tess.vertex(-halfWidth, halfHeight, -0.0078125)
  tess.vertex(halfWidth, halfHeight, -0.0078125)
  tess.vertex(halfWidth, -halfHeight, -0.0078125)
  tess.vertex(-halfWidth, -halfHeight, -0.0078125)
  tess.beginIndices(0)
  tess.quad(4'u32, 5'u32, 1'u32, 0'u32)
  tess.quad(5'u32, 6'u32, 2'u32, 1'u32)
  tess.quad(6'u32, 7'u32, 3'u32, 2'u32)
  tess.quad(7'u32, 4'u32, 0'u32, 3'u32)
  var mesh = tess.`end`(nil, false)
  block:
    var material = MceRenderMaterialGroup.switchable.getMaterial("reality_frame_cutout")
    mesh.render(material, 0, 0)
    material.destruct()
  tess.begin(McePrimitiveMode(2), 4)
  tess.vertex(-halfWidth, halfHeight, -0.0078125)
  tess.vertex(halfWidth, halfHeight, -0.0078125)
  tess.vertex(halfWidth, -halfHeight, -0.0078125)
  tess.vertex(-halfWidth, -halfHeight, -0.0078125)
  tess.vertex(-halfWidth, halfHeight, -1.0)
  tess.vertex(halfWidth, halfHeight, -1.0)
  tess.vertex(halfWidth, -halfHeight, -1.0)
  tess.vertex(-halfWidth, -halfHeight, -1.0)
  tess.beginIndices(0)
  tess.quad(7'u32, 6'u32, 5'u32, 4'u32)
  tess.quad(1'u32, 0'u32, 4'u32, 5'u32)
  tess.quad(2'u32, 1'u32, 5'u32, 6'u32)
  tess.quad(3'u32, 2'u32, 6'u32, 7'u32)
  tess.quad(0'u32, 3'u32, 7'u32, 5'u32)
  var fog = self.client.getLevelRenderer().getLevelRendererPlayer().getFogClearColor()
  fog.a = 1.0
  ShaderColor.currentShaderColor.setColor(fog)
  var sky = tess.`end`(nil, false)
  mesh.assign(sky)
  sky.destruct()
  block:
    var material = MceRenderMaterialGroup.switchable.getMaterial("reality_frame_skyfill")
    mesh.render(material, 0, 0)
    material.destruct()
  constants.setMatrixPatch(saved)
  mesh.destruct()

proc updateTurnStickRawProcessing(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_updateTurnStickRawProcessing".} =
  let now = getTimeS()
  let elapsed = float32(now - InGameRealityModeScreen.lastStickTime)
  var stickX = self.rawStick.x
  var stickY = self.rawStick.y
  InGameRealityModeScreen.lastStickTime = now
  let deadband = if self.client.getOptions().getVRRightStickDeadBand(): 0.5'f32 else: 0'f32
  let limit = elapsed + elapsed
  if deadband >= cast[float32](0x34000000'u32):
    stickX = deadbanded(stickX, deadband)
    stickY = deadbanded(stickY, deadband)
  let deltaX = stickX - self.smoothStick.x
  let lower = -limit
  var stepX = deltaX
  stepX = maxss(deltaX, lower)
  let deltaY = stickY - self.smoothStick.y
  var stepY = lower
  stepY = maxss(lower, deltaY)
  self.smoothStick.x = (if limit < deltaX: limit else: stepX) + self.smoothStick.x
  var pitch = (if limit < deltaY: limit else: stepY) + self.smoothStick.y
  self.smoothStick.y = pitch
  let maxAngle = self.client.getOptions().getVRRightStickPitchMaxAngle()
  if self.client.getOptions().getVRRightStickPitchAssist():
    if not (pitch < 1.0'f32):
      pitch = 1.0
    if not (pitch > -1.0'f32):
      pitch = -1.0
    let target = float32(maxAngle) * pitch
    let steppings = self.client.getOptions().getVRRightStickPitchAssistSteppings()
    block stepped:
      if steppings < 0:
        self.pitchAssistAngle = target
        break stepped
      let stride = float32(self.client.getOptions().getVRRightStickPitchMaxAngle()) / float32(steppings + 1)
      var angle = self.pitchAssistAngle
      var next = angle + stride
      var moved = false
      if next <= target:
        while true:
          angle = maxss(next, -90.0'f32)
          next = angle + stride
          if not (next <= target):
            break
        self.pitchAssistAngle = angle
        moved = true
      angle = angle - stride
      if target <= angle:
        var settled: float32
        while true:
          settled = minss(angle, 90.0'f32)
          angle = settled - stride
          if not (target <= angle):
            break
        self.pitchAssistAngle = settled
      elif not moved:
        break stepped
      self.client.getHoloInput().resetBaseFrameOfReference(cast[float32](0x3e4ccccd'u32), true)
      self.client.getGameRenderer().unk276 = true
    self.client.getGameRenderer().unk254 = self.pitchAssistAngle
  if self.client.getOptions().getVRRightStickGazeAdjust():
    self.gazeAdjust = stickY * -20.0'f32

proc SetupTransitionForRender(self: InGameRealityModeScreen, alpha: float32) {.impl: "ingamerealitymodescreen_SetupTransitionForRender".} =
  var factor = (1.0'f32 - alpha) * self.prevTransitionFactor + self.transitionFactor * alpha
  factor = (-2.0'f32 * factor + 3.0'f32) * factor * factor
  self.client.setRealityModeFrameFactor(factor)
  if factor <= 0:
    self.client.getGameRenderer().unk250 = 0
    self.client.getHoloInput().setScreenLocationOffset(Vec3(x: 0, y: 0, z: 0))
  else:
    self.client.getHoloInput().setScreenLocationOffset(Vec3(x: 0, y: 0, z: 0))
    var halfWidth, halfHeight: float32
    self.client.getGameRenderer().getHoloLevelWidthHeight(halfWidth, halfHeight)
    halfWidth = halfWidth * 0.5'f32
    halfHeight = 0.5'f32 * halfHeight
    let drop = (Player.DEFAULT_PLAYER_HEIGHT_OFFSET - halfHeight / self.client.getHoloInput().unk2ac) * factor
    self.client.getGameRenderer().unk250 = drop

proc getInterpolatedFrameFactor(self: InGameRealityModeScreen, alpha: float32): float32 {.impl: "ingamerealitymodescreen_getInterpolatedFrameFactor".} =
  (1.0'f32 - alpha) * self.prevTransitionFactor + alpha * self.transitionFactor

proc updateInGameCursor(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_updateInGameCursor".} =
  if self.client.getGameRenderer().unk274 or self.client.isShowingMenu():
    return
  if self.client.getGameRenderer().wasViewInsideSolidBlockLastRender():
    return
  var params = HolographicPlatformHoloCursorWorldParams(hit: initHitResult(), unk78: 1.0, unk7c: 1.0)
  params.unk44 = self.getPickRange()
  params.unk48 = self.pickDirection
  params.unk54 = self.cursorOrigin
  params.unk60 = self.cursorDirection
  params.unk6c = self.client.getLevelRenderer().getLevelRendererPlayer().getComfortRenderAdj()
  if self.stickyHit:
    params.hit = self.hitResult
    params.unk78 = 1.0
    params.unk81 = true
    self.client.getHoloInput().cursorWorldParams.add params
  params.hit = self.client.getCameraTargetEntity().getLevel().getHitResult()
  if not self.stickyHit:
    if heldBow(self.client.getLocalPlayer()):
      params.unk82 = true
    params.unk78 = self.cursorBrightness
  else:
    params.unk78 = 0.5
  params.unk81 = false
  self.client.getHoloInput().cursorWorldParams.add params

proc shouldRenderFirstPersonObjects(self: InGameRealityModeScreen, renderer: LevelRenderer): bool {.impl: "ingamerealitymodescreen_shouldRenderFirstPersonObjects".} =
  if self.client.getGameRenderer().wasViewInsideSolidBlockLastRender():
    return false
  InGamePlayScreen_shouldRenderFirstPersonObjects(self, renderer)

proc postLevelRender(self: InGameRealityModeScreen, context: var ScreenContext) {.impl: "ingamerealitymodescreen_postLevelRender".} =
  InGamePlayScreen_postLevelRender(self, context)
  self.setCorrectViewProj(context.globalConstantBuffers.worldConstantsHolographic)
  if not self.client.isRealityFullVRMode() and self.frameVisible:
    var threshold = cast[float32](0x3f266666'u32)
    if not (0.5'f32 >= self.transitionTarget):
      threshold = 0.75
    if threshold < self.transitionFactor:
      self.drawCutoutFadeout(context.uiScreenContext.unkc)
    let offset = InGameRealityModeScreen.mRealityModeLSR_ZOffset * self.client.getHoloInput().unk2ac
    self.client.getHoloInput().updateLSRPlane(HolographicPlatformMCLocation(1), Vec3(x: 0, y: 0, z: offset))
  else:
    self.client.getHoloInput().updateLSRPlane(HolographicPlatformMCLocation(3), Vec3(x: 0, y: 0, z: 0))
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(context.globalConstantBuffers.worldConstantsHolographic)

proc drawCutoutFadeout(self: InGameRealityModeScreen, alpha: float32) {.impl: "ingamerealitymodescreen_drawCutoutFadeout".} =
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  var saved = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  constants.getMatrixPatch(saved)
  constants.setMatrixPatch(self.client.getGameRenderer().transitionScreenMat)
  var halfWidth, halfHeight: float32
  self.client.getGameRenderer().getHoloLevelWidthHeight(halfWidth, halfHeight)
  halfWidth = halfWidth * 0.5'f32
  halfHeight = halfHeight * 0.5'f32
  let tess = Tessellator.instance
  tess.begin(McePrimitiveMode(2), 4)
  tess.vertex(-halfWidth, halfHeight, 0.0)
  tess.vertex(halfWidth, halfHeight, 0.0)
  tess.vertex(halfWidth, -halfHeight, 0.0)
  tess.vertex(-halfWidth, -halfHeight, 0.0)
  tess.beginIndices(0)
  tess.quad(3'u32, 2'u32, 1'u32, 0'u32)
  let factor = (1.0'f32 - alpha) * self.prevTransitionFactor + self.transitionFactor * alpha
  var fade: float32
  if self.transitionTarget <= 0.5'f32:
    fade = minss((factor + cast[float32](0xbf266666'u32)) * 4.0'f32, 1.0'f32)
  else:
    fade = (factor + -0.75'f32) * 4.0'f32
  self.cutoutFade = fade
  ShaderColor.currentShaderColor.setColor(Color(r: 0, g: 0, b: 0, a: fade))
  var mesh = tess.`end`(nil, false)
  var material = MceRenderMaterialGroup.switchable.getMaterial("reality_frame_skyfill")
  mesh.render(material, 0, 0)
  material.destruct()
  constants.setMatrixPatch(saved)
  mesh.destruct()

proc computeGazeStickRotMatByHead(self: InGameRealityModeScreen, matrix: var Matrix) {.impl: "ingamerealitymodescreen_computeGazeStickRotMatByHead".} =
  if not self.client.getOptions().getVRGazePitchBoost():
    matrix = Matrix.IDENTITY
    return
  if ((self.client.getHoloInput().unk294 shr 8) and 0xff) != 0:
    self.client.getGameRenderer().unk260 = 0
    return
  var space = TransformSpace(0x13)
  if self.client.getLocalPlayer().isUsingItem():
    space = TransformSpace(0x10)
    if self.client.getLocalPlayer().getItemInUse().item != Item.mBow:
      space = TransformSpace(0x13)
  let gaze = self.client.getHoloInput().getTransform(space, TransformSpace(10), TransformSpace(0)).m
  var boost = minss((1.0'f32 - sqrt(gaze[10] * gaze[10] + gaze[8] * gaze[8])) * 45.0'f32, 20.0'f32)
  if not (0 >= gaze[9]):
    boost = -boost
  matrix = Matrix.IDENTITY
  glmRotate(matrix, boost, 1.0, 0.0, 0.0)
  self.client.getGameRenderer().unk260 = boost

proc prepareCuller(self: InGameRealityModeScreen, a0: var FrustumData, a1: var FrustumData) {.impl: "ingamerealitymodescreen_prepareCuller".} =
  if self.client.isRealityFullVRMode() or not self.frameVisible:
    self.prepareVRCuller(a0, a1)
    return

  var origin, corner0, corner1, corner2, corner3: Vec3
  self.calculateHoloScreenCullingExtents(origin, corner0, corner1, corner2, corner3)
  let culler = initScreenCuller(origin, corner0, corner1, corner2, corner3)
  a1.planes = culler.frustum.planes
  a0.planes = culler.frustum.planes

proc prepareFrameCuller(self: InGameRealityModeScreen, a0: var FrustumData, a1: var FrustumData) {.impl: "ingamerealitymodescreen_prepareFrameCuller".} =
  var origin, corner0, corner1, corner2, corner3: Vec3
  self.calculateHoloScreenCullingExtents(origin, corner0, corner1, corner2, corner3)
  let culler = initScreenCuller(origin, corner0, corner1, corner2, corner3)
  a1.planes = culler.frustum.planes
  a0.planes = culler.frustum.planes

proc prepareVRCuller(self: InGameRealityModeScreen, a0: var FrustumData, a1: var FrustumData) {.impl: "ingamerealitymodescreen_prepareVRCuller".} =
  let holo = self.client.getHoloInput()
  let leftView = holo.getTransform(TransformSpace(0xf), TransformSpace(0x15), TransformSpace(0))
  let leftProj = holo.getTransform(TransformSpace(0x15), TransformSpace(0x17), TransformSpace(0))
  let rightView = holo.getTransform(TransformSpace(0xf), TransformSpace(0x16), TransformSpace(0))
  let rightProj = holo.getTransform(TransformSpace(0x16), TransformSpace(0x18), TransformSpace(0))
  let anchor = holo.getTransform(TransformSpace(10), TransformSpace(0xf), TransformSpace(0))
  let level = holo.getTransform(TransformSpace(2), TransformSpace(10), TransformSpace(0))
  let placed = glmMul(anchor, level)
  var world = MatrixStack.World.push()
  `*`(world)[] = placed
  var view = MatrixStack.View.push()
  `*`(view)[] = leftView
  var proj = MatrixStack.Projection.push()
  `*`(proj)[] = leftProj
  a0.planes = Frustum.getFrustum(MatrixStack.Projection.top()[], MatrixStack.View.top()[], MatrixStack.World.top()[]).planes
  destruct(proj)
  destruct(view)
  var view2 = MatrixStack.View.push()
  `*`(view2)[] = rightView
  var proj2 = MatrixStack.Projection.push()
  `*`(proj2)[] = rightProj
  a1.planes = Frustum.getFrustum(MatrixStack.Projection.top()[], MatrixStack.View.top()[], MatrixStack.World.top()[]).planes
  destruct(proj2)
  destruct(view2)
  destruct(world)

proc calculateHoloScreenCullingExtents(self: InGameRealityModeScreen, a0: var Vec3, a1: var Vec3, a2: var Vec3, a3: var Vec3, a4: var Vec3) {.impl: "ingamerealitymodescreen_calculateHoloScreenCullingExtents".} =
  var halfWidth, halfHeight: float32
  self.client.getGameRenderer().getHoloLevelWidthHeight(halfWidth, halfHeight)
  halfWidth = halfWidth * 0.5'f32
  halfHeight = halfHeight * 0.5'f32
  let left = self.client.getHoloInput().getTransformTranslation(TransformSpace(0x15), TransformSpace(0xf), TransformSpace(0))
  let right = self.client.getHoloInput().getTransformTranslation(TransformSpace(0x16), TransformSpace(0xf), TransformSpace(0))
  let spread = sqrt((right.z - left.z) * (right.z - left.z) + (right.x - left.x) * (right.x - left.x) +
    (right.y - left.y) * (right.y - left.y)) * 0.5'f32
  let negSpread = -spread
  a1 = Vec3(x: -halfWidth - spread, y: -halfHeight - spread, z: 0)
  a2 = Vec3(x: halfWidth + spread, y: negSpread - halfHeight, z: 0)
  a3 = Vec3(x: halfWidth + spread, y: spread + halfHeight, z: 0)
  a4 = Vec3(x: negSpread - halfWidth, y: spread + halfHeight, z: 0)
  let m = self.client.getHoloInput().getTransform(TransformSpace(10), TransformSpace(2), TransformSpace(0)).m
  template place(v: var Vec3) =
    let px = v.x
    let py = v.y
    let pz = v.z
    v.x = m[8] * pz + m[0] * px + m[12] + m[4] * py
    v.y = m[9] * pz + m[1] * px + m[13] + m[5] * py
    v.z = pz * m[10] + px * m[2] + m[14] + py * m[6]
  place(a1)
  place(a2)
  place(a4)
  place(a3)
  let head = self.client.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  var patch = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  MceGlobalConstantBuffers.instance.worldConstantsHolographic.getMatrixPatch(patch)
  let inv = GlobalScope.glmInverse(patch).m
  a0.x = inv[8] * head.z + inv[0] * head.x + inv[12] + inv[4] * head.y
  a0.y = inv[13] + (inv[9] * head.z + inv[1] * head.x) + inv[5] * head.y
  a0.z = inv[14] + (inv[10] * head.z + head.x * inv[2]) + head.y * inv[6]

proc onFocusLost(self: InGameRealityModeScreen) {.impl: "ingamerealitymodescreen_onFocusLost".} =
  Screen_onFocusLost(self)

proc handleCommandEvent(self: InGameRealityModeScreen, command: VoiceCommand) {.impl: "ingamerealitymodescreen_handleCommandEvent".} =
  case command.kind
  of 0x12:
    if not self.isShowingMenu():
      self.client.getScreenChooser().setGameplayScreen()
  of 0x14:
    if self.client.getHoloInput().allowVRFrameExperience():
      self.dropVRAnchor()
      self.transitionTarget = 0
  of 0x15:
    if self.client.getHoloInput().allowVRFrameExperience():
      self.transitionTarget = 1.0
  of 0x1f:
    self.minecraftGame.setHoloscreenHalfWidth(0.25)
  of 0x20:
    self.minecraftGame.setHoloscreenHalfWidth(0.35)
  of 0x21:
    self.minecraftGame.setHoloscreenHalfWidth(0.64)
  of 0x22:
    self.minecraftGame.setHoloscreenHalfWidth(1.02)
  of 0x26:
    ClientInputCallbacks.handleToggleThirdPersonViewButtonPress(self.client)
  else:
    discard

proc handleDirection(self: InGameRealityModeScreen, direction: DirectionId, x: float32, y: float32) {.impl: "ingamerealitymodescreen_handleDirection".} =
  var vertical = y
  if int32(direction) == 3:
    self.rawStick = Vec2(x: x, y: y)
  elif int32(direction) == 1:
    if self.client.isRealityFullVRMode():
      vertical = 0
  if (not self.client.getOptions().getVRJoystickAim() and self.client.isRealityFullVRMode()) or
      not self.client.isRealityFullVRMode():
    InGamePlayScreen_handleDirection(self, direction, x, vertical)

proc applyDeadbandToJoystickInput(self: InGameRealityModeScreen, input: var Vec2, deadband: float32) {.impl: "ingamerealitymodescreen_applyDeadbandToJoystickInput".} =
  var band = 0.5'f32
  if not self.client.getOptions().getVRRightStickDeadBand():
    band = deadband
  if not (deadband < 0.5'f32):
    band = deadband
  if not (band >= cast[float32](0x34000000'u32)):
    return
  input.x = deadbanded(input.x, band)
  input.y = deadbanded(input.y, band)

proc localPlayerTurned(self: InGameRealityModeScreen, angle: float32) {.impl: "ingamerealitymodescreen_localPlayerTurned".} =
  if not (absf(angle) >= cast[float32](0x34000000'u32)):
    return
  let i = Matrix.IDENTITY.m
  let radians = angle * cast[float32](0xbc8efa35'u32)
  let c = cos(radians)
  let s = sin(radians)
  let v = self.aimDirection
  self.aimDirection.x = (c * i[0] - i[8] * s) * v.x + i[12] + (i[0] * s + c * i[8]) * v.z + i[4] * v.y
  self.aimDirection.y = (c * i[1] - i[9] * s) * v.x + i[13] + (i[1] * s + c * i[9]) * v.z + i[5] * v.y
  self.aimDirection.z = (c * i[2] - i[10] * s) * v.x + i[14] + (s * i[2] + c * i[10]) * v.z + v.y * i[6]

proc updateFreeformPickDirection(self: InGameRealityModeScreen, alpha: float32, a1: var Vec3, a2: var Vec3): bool {.impl: "ingamerealitymodescreen_updateFreeformPickDirection".} =
  let player = self.client.getLocalPlayer()
  let playerRegion = player.getRegion()
  if not self.client.allowPicking():
    InGamePlayScreen.shTicks = 1
    return false
  if not (0 >= self.transitionFactor) and not (self.transitionFactor >= 1.0'f32):
    return false
  InGamePlayScreen.shTicks = -1
  let level = self.client.getGameRenderer().level
  let frameFactor = self.client.getRealityModeFrameFactor()

  if not (0 >= frameFactor) and not (frameFactor >= 1.0'f32):
    return false
  if zfEq(frameFactor, 0) and self.client.getGameRenderer().unk274:
    level.getHitResult().kind = hrtNoHit
    return false
  if frameFactor > 0:
    return false
  let holo = self.client.getHoloInput()
  discard holo.getTransformZDir(TransformSpace(0x13), TransformSpace(10), TransformSpace(0))
  let eye = holo.getTransformTranslation(TransformSpace(0x13), TransformSpace(10), TransformSpace(0))
  let gaze = holo.getTransform(TransformSpace(0x13), TransformSpace(10), TransformSpace(0))
  let toWorld = holo.getTransform(TransformSpace(10), TransformSpace(1), TransformSpace(0))
  let w = toWorld.m
  let partX = w[8] * eye.z + w[0] * eye.x + w[12]
  let partY = w[9] * eye.z + w[1] * eye.x + w[13]
  let partZ = eye.z * w[10] + eye.x * w[2] + w[14]
  let upX = w[4] * eye.y
  let upY = w[5] * eye.y
  let upZ = eye.y * w[6]
  var pitch = Matrix.IDENTITY
  var boost = Matrix.IDENTITY
  if self.client.isRealityFullVRMode():
    let radians = self.gazeAdjust * cast[float32](0x3c8efa35'u32)
    let c = cos(radians)
    let s = sin(radians)
    let n = -s
    for i in 0 .. 3:
      let second = pitch.m[4 + i]
      let third = pitch.m[8 + i]
      pitch.m[4 + i] = s * third + second * c
      pitch.m[8 + i] = c * third + n * second
    self.computeGazeStickRotMatByHead(boost)
  var originX = upX + partX
  var originY = upY + partY
  var originZ = upZ + partZ
  var dx, dy, dz: float32
  if not self.client.getOptions().getVRJoystickAim():
    let aim = glmMul(glmMul(glmMul(toWorld, gaze), pitch), boost).m
    dx = aim[8]
    dy = aim[9]
    dz = aim[10]
  elif self.aimSettleFrames > 0:
    let aim = glmMul(toWorld, gaze).m
    self.aimDirection = Vec3(x: aim[8], y: aim[9], z: aim[10])
    self.aimSettleFrames -= 1
    dx = aim[8]
    dy = aim[9]
    dz = aim[10]
  else:
    dx = self.aimDirection.x
    dy = self.aimDirection.y
    dz = self.aimDirection.z
  let hand = holo.getTransform(TransformSpace(0x10), TransformSpace(10), TransformSpace(0))
  let handAim = glmMul(glmMul(glmMul(toWorld, hand), pitch), boost).m
  holo.unk204 = Vec3(x: handAim[8], y: handAim[9], z: handAim[10])
  let comfort = self.client.getLevelRenderer().getLevelRendererPlayer().getComfortRenderAdj()
  originX = originX + comfort.x
  originY = originY + comfort.y
  originZ = originZ + comfort.z
  let stop = Vec3(x: dx * 12.0'f32 + originX, y: dy * 12.0'f32 + originY, z: 12.0'f32 * dz + originZ)
  let start = Vec3(x: originX, y: originY, z: originZ)
  a1 = start
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  if length >= 0.0001'f32:
    let inv = 1.0'f32 / length
    a2 = Vec3(x: dx * inv, y: dy * inv, z: inv * dz)
  else:
    a2 = Vec3.ZERO
  self.cursorDirection = Vec3(x: dx, y: dy, z: dz)
  self.cursorOrigin = start
  var liquid = false
  let selected = player.getSelectedItem()
  if selected.valid and selected.item != nil and not selected[].isNull():
    liquid = player.getSelectedItem()[].isLiquidClipItem()
  let camera = self.client.getCameraTargetEntity()
  let found = camera.getRegion().clip(start, stop, liquid, false, 200, false)
  let probe = Vec3(x: found.pos.x - dx * cast[float32](0x3e99999a'u32), y: found.pos.y - dy * cast[float32](0x3e99999a'u32),
    z: found.pos.z - dz * cast[float32](0x3e99999a'u32))
  let brightness = playerRegion.getBrightness(initBlockPos(probe)) + cast[float32](0x3eb33333'u32)
  self.cursorBrightness = if brightness < 1.0'f32: brightness else: 1.0'f32
  self.stickyHit = false
  let handPointer = ((holo.unk294 shr 8) and 0xff) != 0
  let options = self.client.getOptions()
  let sticky = if handPointer: options.getVRStickyMiningHandPointer() else: options.getVRStickyMining()
  if sticky:
    let destroying = player.destroying
    let stickActive = holo.stickCursorActive
    let current = addr level.getHitResult()
    var onBlock = false
    if int32(ord(current.kind)) == 0:
      onBlock = true
      if camera.getRegion().isEmptyBlock(current.blockPos):
        onBlock = false
    let velocity = camera.getVelocity()
    if destroying and stickActive and onBlock and
        not (sqrt(velocity.z * velocity.z + velocity.x * velocity.x) > cast[float32](0x3c23d70a'u32)):
      self.stickyHit = true
      self.hitResult = found
      return true
  level.getHitResult() = found
  true

proc tick(self: InGameRealityModeScreen, a0: int32, a1: int32) {.impl: "ingamerealitymodescreen_tick".} =
  InGamePlayScreen_tick(self, a0, a1)
  if self.checkForTransitionToggle():
    if self.client.getRealityModeToggleTriggered():
      self.client.getScreenChooser().pushRealityModeTransitionScreen()

proc getScreenName(self: InGameRealityModeScreen): string {.impl: "ingamerealitymodescreen_getScreenName".} =
  "in_game_reality_mode_screen"

proc getScreenNameW(self: InGameRealityModeScreen): seq[uint32] {.impl: "ingamerealitymodescreen_getScreenNameW".} =
  for c in "in_game_reality_mode_screen":
    result.add uint32(c)

proc checkForTransitionToggle(self: InGameRealityModeScreen): bool {.impl: "ingamerealitymodescreen_checkForTransitionToggle".} =
  true
