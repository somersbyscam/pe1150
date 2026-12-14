import api

proc construct(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_construct".} =
  self.appPlatformListener = newAppPlatformListener()
  self.uiQuadWidth = 0
  self.uiQuadHeight = 0
  self.levelWidth = 0
  self.levelHeight = 0
  construct(self.uiQuadMesh)
  construct(self.levelMesh)
  self.levelMeshDirty = false
  self.materials[0] = MceRenderMaterialGroup.switchable.getMaterial("holoscreen_monoscopic_quad")
  self.materials[1] = MceRenderMaterialGroup.switchable.getMaterial("holo_hud_quad")
  self.materials[2] = MceRenderMaterialGroup.switchable.getMaterial("holoscreen_level_quad")
  self.materials[3] = MceRenderMaterialGroup.common.getMaterial("ui_fill_color")

proc destruct(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_destruct".} = discard

proc onAppSuspended(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_onAppSuspended".} =
  self.uiQuadMesh.reset()
  self.levelMesh.reset()

proc onAppResumed(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_onAppResumed".} =
  self.buildUIQuadMesh()
  self.buildLevelMesh()

proc buildUIQuadMesh(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_buildUIQuadMesh".} =
  self.uiQuadMesh.reset()
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 4)
  let width = self.uiQuadWidth
  let height = self.uiQuadHeight
  tessellator.vertexUV(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), 0.0'f32, 1.0'f32)
  tessellator.vertexUV(Vec3(x: width, y: 0.0'f32, z: 0.0'f32), 1.0'f32, 1.0'f32)
  tessellator.vertexUV(Vec3(x: width, y: height + 0.0'f32, z: 0.0'f32), 1.0'f32, 0.0'f32)
  tessellator.vertexUV(Vec3(x: 0.0'f32, y: height, z: 0.0'f32), 0.0'f32, 0.0'f32)
  tessellator.beginIndices(6)
  tessellator.quad(3'u32, 2'u32, 1'u32, 0'u32)
  var mesh = tessellator.`end`(nil, false)
  self.uiQuadMesh.assign(mesh)
  destruct(mesh)

proc buildLevelMesh(self: HolographicPostRenderer) {.impl: "holographicpostrenderer_buildLevelMesh".} =
  self.levelMesh.reset()
  let halfWidth = self.levelWidth * 0.5'f32
  let halfHeight = 0.5'f32 * self.levelHeight
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 4)
  tessellator.vertexUV(Vec3(x: -halfWidth, y: halfHeight, z: 0.0'f32), 0.0'f32, 1.0'f32)
  tessellator.vertexUV(Vec3(x: halfWidth, y: halfHeight, z: 0.0'f32), 1.0'f32, 1.0'f32)
  tessellator.vertexUV(Vec3(x: halfWidth, y: -halfHeight, z: 0.0'f32), 1.0'f32, 0.0'f32)

  tessellator.vertexUV(Vec3(x: -halfWidth, y: -halfHeight, z: -0.0'f32), 0.0'f32, 0.0'f32)
  tessellator.beginIndices(6)
  tessellator.quad(3'u32, 2'u32, 1'u32, 0'u32)
  var mesh = tessellator.`end`(nil, false)
  self.levelMesh.assign(mesh)
  destruct(mesh)

proc updateUIQuadMesh(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_updateUIQuadMesh".} =
  let width = float32(client.getUIWidth()) / GuiData.getGuiScale()
  let height = float32(client.getUIHeight()) / GuiData.getGuiScale()
  if fne(width, self.uiQuadWidth) or fne(height, self.uiQuadHeight):
    self.uiQuadWidth = width
    self.uiQuadHeight = height
    self.buildUIQuadMesh()

proc updateLevelMesh(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_updateLevelMesh".} =
  var width, height: float32
  client.getGameRenderer().getHoloLevelWidthHeight(width, height)

  if (self.levelWidth < width or self.levelWidth > width) or (self.levelHeight < height or self.levelHeight > height):
    self.levelWidth = width
    self.levelHeight = height
    self.buildLevelMesh()
    self.levelMeshDirty = true

proc clone(self: HolographicPostRenderer): UICustomRenderer {.impl: "holographicpostrenderer_clone".} = newHolographicPostRenderer()

proc render(self: HolographicPostRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "holographicpostrenderer_render".} =
  var alpha = 1.0'f32
  if client.isRealityFullVRMode() and not client.isShowingMenu():
    let player = client.getLocalPlayer()
    if player != nil and player.isUsingItem():
      alpha = if player.getItemInUse().item == Item.mBow: 0.25'f32 else: 1.0'f32
  client.getHoloInput().unk280.z = alpha
  if client.isLivingroomMode():
    if client.getHoloInput().isFeatureEnabled(1):
      client.getHolosceneRenderer().renderLivingRoom()
  let levelStage = client.getGameRenderer().holoLevelStage
  var levelDrawn = false
  if levelStage != nil:
    if (client.getHoloInput().getUIRenderMode() and 0xff) != 0 and levelStage.stageWasUsed() and client.isLivingroomMode():
      self.drawLevelQuad(client)
    levelDrawn = levelStage.stageWasUsed()
  if not levelDrawn:
    if client.getGameRenderer().holoUIStage != nil:
      if (client.getHoloInput().getUIRenderMode() and 0xff) != 0:
        if not client.isVRTransitioning():
          self.drawUIQuad(client)
  self.checkAndDrawHoloUIFrameAndCursor(client)
  self.drawHandPointer(client)
  if client.isARVRClient():
    self.processAndRenderFadeScreenQuad(client)

proc drawLivingRoom(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_drawLivingRoom".} =
  client.getHolosceneRenderer().renderLivingRoom()

proc drawLevelQuad(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_drawLevelQuad".} =
  let texture = client.getGameRenderer().holoLevelTexture.lock()
  if texture == nil:
    return
  var width, height: float32
  client.getGameRenderer().getHoloLevelWidthHeight(width, height)

  if (self.levelWidth < width or self.levelWidth > width) or (self.levelHeight < height or self.levelHeight > height):
    self.levelWidth = width
    self.levelHeight = height
    self.buildLevelMesh()
    self.levelMeshDirty = true
  let transform = client.getHoloInput().getTransform(TransformSpace(7), TransformSpace(0xf), TransformSpace(0))
  var saved = Matrix(m: [1.0'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  constants.getMatrixPatch(saved)
  constants.setMatrixPatch(transform)
  texture[].bindTexture(MceRenderContextImmediate.get()[], 0, 2)
  self.levelMesh.render(self.materials[2], 0'u32, 0'u32)

  texture[].unbindTexture(MceRenderContextImmediate.get()[], 2)
  constants.setMatrixPatch(saved)

proc drawUIQuad(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_drawUIQuad".} =
  let screenContext = ScreenContextHelper.getIncompleteScreenContext(client)
  let texture = client.getGameRenderer().holoUITexture.lock()
  if texture == nil:
    return
  let width = float32(client.getUIWidth()) / GuiData.getGuiScale()
  let height = float32(client.getUIHeight()) / GuiData.getGuiScale()
  if (width < self.uiQuadWidth or width > self.uiQuadWidth) or (height < self.uiQuadHeight or height > self.uiQuadHeight):
    self.uiQuadWidth = width
    self.uiQuadHeight = height
    self.buildUIQuadMesh()
  var saved = Matrix(m: [1.0'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  let screenConstants = screenContext.globalConstantBuffers[].worldConstantsHolographic
  screenConstants.getMatrixPatch(saved)
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  ScreenSetupCleanupHelper.setupForVRDrawing(client, constants)
  let toScreen = client.getHoloInput().getTransform(TransformSpace(6), TransformSpace(0xf), TransformSpace(8))
  let toQuad = client.getHoloInput().getTransform(TransformSpace(5), TransformSpace(6), TransformSpace(0))
  screenConstants.setMatrixPatch(glmMul(toScreen, toQuad))
  texture[].bindTexture(MceRenderContextImmediate.get()[], 0, 2)
  let alpha = client.getHoloInput().unk280.z
  ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: alpha))
  if not client.isShowingMenu():
    self.uiQuadMesh.render(self.materials[1], 0'u32, 0'u32)
    ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: alpha * 0.25'f32))
    self.uiQuadMesh.render(self.materials[0], 0'u32, 0'u32)
  else:
    self.uiQuadMesh.render(self.materials[0], 0'u32, 0'u32)
  texture[].unbindTexture(MceRenderContextImmediate.get()[], 0)
  screenConstants.setMatrixPatch(saved)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc checkAndDrawHoloUIFrameAndCursor(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_checkAndDrawHoloUIFrameAndCursor".} =
  if (client.getHoloInput().holographicMode() and 0xff) == 0:
    return
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  ScreenSetupCleanupHelper.setupForVRDrawing(client, constants)

  if client.isHoloCursorNeeded() or ((int32(client.getHoloInput().unk294) shr 8) and 0xff) != 0:
    if (client.getHoloInput().getUIRenderMode() and 0xff) != 2 and
        (not client.isHoloRealityMode() or client.isRealityFullVRMode()) and
        client.getGameRenderer().unk274 and client.getHolosceneRenderer() != nil:
      client.getHolosceneRenderer().renderHoloUICursor(false)
  if client.isLivingroomMode():
    if client.getHoloInput().isFeatureEnabled(1) and client.getHolosceneRenderer() != nil:
      var width, height: float32
      client.getGameRenderer().getHoloLevelWidthHeight(width, height)
      client.getHolosceneRenderer().renderFrame_Level(width * 0.5'f32, Matrix.IDENTITY)
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc drawHandPointer(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_drawHandPointer".} =
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  ScreenSetupCleanupHelper.setupForVRDrawing(client, constants)
  if client.getOptions().getVRHandPointer():
    if not (client.isHoloRealityMode() and client.isVRTransitioning()):
      client.getHolosceneRenderer().renderHandPointer()
  if client.getOptions().getVRHandsVisible():
    if not client.isHoloRealityMode():
      client.getHolosceneRenderer().renderHand()
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)

proc processAndRenderFadeScreenQuad(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_processAndRenderFadeScreenQuad".} =
  const fadeStep = cast[float32](0x3d072b02'u32)
  let target = client.getGameRenderer().unk268
  var fade = client.getGameRenderer().unk264
  if target < fade or target > fade:
    if fade > target:
      let delta = fade - target
      fade = fade - (if delta < fadeStep: delta else: fadeStep)
    else:
      let delta = target - fade
      fade = fade + (if delta < fadeStep: delta else: fadeStep)
  client.getGameRenderer().unk264 = fade
  if not (fade > cast[float32](0x3a83126f'u32)):
    return
  var world = MatrixStack.World.pushIdentity()
  var view = MatrixStack.View.pushIdentity()
  var projection = MatrixStack.Projection.pushIdentity()
  let width = float32(client.getUIWidth())
  let height = float32(client.getUIHeight())
  let matrix = projection.deref()
  matrix.m = [2.0'f32 / width, 0, 0, 0, 0, 2.0'f32 / (-height), 0, 0, 0, 0, -1, 0, -1, 1, -1, 1]
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 4)
  tessellator.beginIndices(6)
  tessellator.vertex(0.0'f32, 0.0'f32, -1.0'f32)
  tessellator.vertex(0.0'f32, height, -1.0'f32)
  tessellator.vertex(width, height, -1.0'f32)
  tessellator.vertex(width, 0.0'f32, -1.0'f32)
  tessellator.quad(0'u32, 1'u32, 2'u32, 3'u32)
  var mesh = tessellator.`end`(nil, false)
  ShaderColor.currentShaderColor.setColor(Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: fade))
  mesh.render(self.materials[3], 0'u32, 0'u32)
  destruct(mesh)
  destruct(projection)
  destruct(view)
  destruct(world)

proc drawDebugHandFrames(self: HolographicPostRenderer, client: ClientInstance) {.impl: "holographicpostrenderer_drawDebugHandFrames".} =
  let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
  ScreenSetupCleanupHelper.setupForVRDrawing(client, constants)
  client.getHolosceneRenderer().renderHandFrames()
  ScreenSetupCleanupHelper.cleanupFromVRDrawing(constants)
