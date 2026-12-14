import gamemath
import api
import ../render/gfxrendertypes

type
  FrameSetup = object

    cameraPos: Vec3
    uiWidth: float32
    uiHeight: float32
    invGuiScale: float32
    holoWidth: float32
    holoHeight: float32
    view: Matrix
    unk68: float32
    augmentation: Matrix
    headTransform: Matrix
    unkec: Matrix
    inLevel: bool
    mono: bool
    useHudDrift: bool
    noHudDrift: bool
    hudDrift: Matrix
    leftHandHud: Matrix
    uiToPoseSource: int32
    transitionScreen: Matrix

template makeFullBlock(bits: uint32): float32 =
  cast[float32](bits)

proc rotatedAboutY(angle: float32): Matrix =
  let identity = Matrix.IDENTITY
  let c = cos(angle)
  let s = sin(angle)
  let negS = -s
  result = identity
  for i in 0 .. 3:
    result.m[i] = negS * identity.m[8 + i] + identity.m[i] * c
    result.m[8 + i] = c * identity.m[8 + i] + s * identity.m[i]

proc construct(self: GameRenderer, a0: ClientInstance) {.impl: "gamerenderer_construct".} =
  self.clientInstance = a0
  self.level = nil
  self.uiRenderContext = nil
  self.renderGraph.stages = @[]
  self.renderGraph.usedStages = initHashSetStd[pointer](10)
  construct(self.clock)
  self.tickingTextureStage = nil
  self.lastTime = float32(getTimeS())
  self.pointerX = 0
  self.pointerY = 0
  self.ticks = 0
  self.lightTexture = nil
  construct(self.hudDrift, a0)
  self.holoUITexture.reset()
  self.holoUIStage = nil
  self.holoLevelStage = nil
  self.holoLevelTexture.reset()
  self.insideCubeRenderer = newInsideCubeRenderer(a0)
  self.headTransform = Matrix.IDENTITY
  self.unk150 = Matrix.IDENTITY
  self.unk190 = Matrix.IDENTITY
  self.hudDriftPatch = Matrix.IDENTITY
  self.transitionScreenMat = Matrix.IDENTITY
  self.unk250 = 0
  self.unk254 = 0
  self.vrRotation = 0
  self.unk25c = 0
  self.unk260 = 0
  self.unk264 = 0
  self.unk268 = 0
  self.unk26c = 1
  self.sleepHeadsetDir = 0
  self.unk275 = false
  self.unk276 = false
  self.unk277 = false
  self.uiToPoseSource = 1
  let context = newMinecraftUIRenderContext(a0)
  let old = self.uiRenderContext
  self.uiRenderContext = context
  if old != nil:
    old.destruct()
  self.unk274 = false
  self.unk108 = 0
  self.unk10c = 0

proc destruct(self: GameRenderer) {.impl: "gamerenderer_destruct".} =
  if self.insideCubeRenderer != nil:
    self.insideCubeRenderer.destruct()
  self.insideCubeRenderer = nil
  destruct(self.hudDrift)
  self.lightTexture = nil
  self.renderGraph.usedStages.clear()
  for i in 0 ..< self.renderGraph.stages.len:
    let stage = self.renderGraph.stages[i]
    if stage != nil:
      stage.destruct()
    self.renderGraph.stages[i] = nil
  self.renderGraph.stages = @[]
  if self.uiRenderContext != nil:
    self.uiRenderContext.destruct()
  self.uiRenderContext = nil

proc cleanupRenderGraph(self: GameRenderer) {.impl: "gamerenderer_cleanupRenderGraph".} =
  self.renderGraph.clearRenderGraph()

proc createRenderGraph(self: GameRenderer) {.impl: "gamerenderer_createRenderGraph".} =
  self.renderGraph.clearRenderGraph()
  let settings = MceRendererSettings.instance
  let context = MceRenderContextImmediate.get()
  settings.sampleDescription = MceRenderDevice.instance[].getClosestSupportedSampleDescription(settings.format, settings.sampleDescription)
  let tickingStage = newTickingTextureStage(self.clientInstance)
  self.tickingTextureStage = tickingStage
  self.renderGraph.addRenderStage(EyeRenderingModeBit(0), tickingStage)
  if self.clientInstance.getHoloInput().holographicMode() == 0:
    var description: MceFrameBufferDescription
    construct(description)
    description.sampleDescription = settings.sampleDescription
    description.width = uint32(ftoi64(settings.unk14) and 0xffffffff'i64)
    description.height = uint32(ftoi64(settings.unk18) and 0xffffffff'i64)
    var attachment: MceFrameBufferAttachmentDescription
    construct(attachment)
    attachment.useTexture = false
    if description.sampleDescription.count < 2:
      let gameStage = newDefaultGameRendererCompositorStage(self.clientInstance)
      let uiStage = newDefaultUIRendererCompositorStage(self.clientInstance)
      self.renderGraph.addRenderStage(EyeRenderingModeBit(0x3f), gameStage)
      self.renderGraph.addRenderStage(EyeRenderingModeBit(0x40), uiStage)
    else:
      let gameStage = newMultisampledGameRenderStageWithFrameBufferObject(self.clientInstance)
      gameStage.frameBuffer.createFrameBuffer(context[], description)
      attachment.bindFlags = MceBindFlagsBit(0x20)
      attachment.setTextureFormatAndAttachmentType(settings.format)
      discard gameStage.frameBuffer.createFrameBufferAttachment(context[], attachment)
      attachment.bindFlags = MceBindFlagsBit(0x40)
      attachment.setTextureFormatAndAttachmentType(MceTextureFormat(0x2d))
      discard gameStage.frameBuffer.createFrameBufferAttachment(context[], attachment)
      gameStage.frameBuffer.finalizeFrameBuffer()
      let uiStage = newDefaultUIRendererCompositorStage(self.clientInstance)
      uiStage.unk1c = true
      self.renderGraph.addRenderStage(EyeRenderingModeBit(0x3f), gameStage)
      self.renderGraph.addRenderStage(EyeRenderingModeBit(0x40), uiStage)
  else:
    self.clientInstance.getHoloInput().createRenderGraph(self.renderGraph, self.clientInstance)

proc recreateTickingTextureStage(self: GameRenderer) {.impl: "gamerenderer_recreateTickingTextureStage".} =
  self.tickingTextureStage.resetStage()

proc setLevel(self: GameRenderer, level: Level, dimension: Dimension) {.impl: "gamerenderer_setLevel".} =
  self.level = level
  if level != nil and dimension != nil:
    self.tickLightTexture(dimension, 1'f32)
    if self.tickingTextureStage != nil:
      self.tickingTextureStage.createRenderTarget(MceRenderContextImmediate.get()[])
  if self.level == nil:
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(0x3b))
    if renderer != nil:
      MapRenderer(renderer).resetData()

proc tickLightTexture(self: GameRenderer, a0: Dimension, a1: float32) {.impl: "gamerenderer_tickLightTexture".} =
  if self.lightTexture == nil:
    let location = MceTextureGroup.getLocationFor(DynamicTexture(0))
    let pair = self.clientInstance.getTextures().getTexturePair(location)
    let fresh = new LightTexture
    construct(fresh[], pair[])
    self.lightTexture = fresh
  var data: LightTextureData
  let sunrise = a0.getSunriseColor(a1)
  data.unk0 = [sunrise.r, sunrise.g, sunrise.b]
  data.unkc = sunrise.a
  data.unk18 = a0.getSkyDarken(a1)
  data.unk10 = int32(a0.getId())
  data.unk14 = self.clientInstance.getOptions().getGamma()
  data.unk2c = a0.getBrightnessRamp()
  data.unk1c = 0
  data.unk20 = self.clientInstance.getLocalPlayer().hasEffect(MobEffect.NIGHT_VISION)
  var nightVision = 0'f32
  if data.unk20:
    nightVision = LevelRendererPlayer.getNightVisionScale(self.clientInstance.getLocalPlayer(), a1)
  data.unk24 = nightVision
  var flash = 0'i32
  if self.clientInstance.getLocalPlayer() != nil:
    flash = a0.getWeather().getSkyFlashTime()
  data.unk28 = flash
  let gamma = self.clientInstance.getOptions().getGamma()
  let boost = self.clientInstance.getHoloInput().getAmbientBoost(gamma)
  let clampLight = self.clientInstance.getHoloInput().clampToMinimumLight()
  self.lightTexture[].refresh(data, a1, boost, clampLight)

proc setLevelRenderer(self: GameRenderer, level: Level, levelRenderer: LevelRenderer, dimension: Dimension) {.impl: "gamerenderer_setLevelRenderer".} =
  discard

proc render(self: GameRenderer, partialTicks: float32) {.impl: "gamerenderer_render".} =
  let self {.cursor.} = self

  let now = getTimeS()
  let current = float32(now)
  self.clock.update(float32(now - float64(self.lastTime)), current)
  self.lastTime = current
  var pointerX = 0'i32
  var pointerY = 0'i32
  if self.clientInstance.getInput() != nil:
    let scaleX = GuiData.getInvGuiScale()
    let scaleY = GuiData.getInvGuiScale()
    pointerX = ftoi(float32(self.pointerX) * scaleX)
    pointerY = ftoi(float32(self.pointerY) * scaleY)
  let renderContext = MceRenderContextImmediate.get()
  var graphContext: RenderGraphContext
  var ui = UIRenderContext(self.uiRenderContext)
  construct(graphContext, renderContext[], MatrixStack.camera, self.clock,
    MceGlobalConstantBuffers.instance[], MceGlobalConstantBufferManager.instance[], ui, pointerX, pointerY, partialTicks)
  MatrixStack.Projection.getTop()[] = Matrix.IDENTITY
  MatrixStack.View.getTop()[] = Matrix.IDENTITY
  MatrixStack.World.getTop()[] = Matrix.IDENTITY
  if not self.unk277:
    self.prepHoloTransforms(1'f32, false)
  self.unk277 = false
  self.renderGraph.cleanupRenderStage()
  if self.clientInstance.isReadyToRender():
    self.clientInstance.forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
      if self.clientInstance.getOptions().getFixedCamera() and screen.isShowingMenu():
        return
      if self.clientInstance.getOptions().getHideScreens() and not screen.isPlayScreen():
        return
      self.renderGraph.addScreenToRenderGraph(screen), true)
  self.renderGraph.render(graphContext)
  self.renderGraph.cleanupRenderScreens()
  self.checkAndDrawInputUI()
  if self.clientInstance.getHoloInput().holographicMode() == 0 and not self.clientInstance.getMouseGrabbed():
    if ord(self.clientInstance.getInput().getCurrentInputMode()) == 1:
      if AppPlatform.singleton().showPointMenuCursor():
        var cursorX: float32
        var cursorY: float32
        self.clientInstance.getInput().getCursorPos(cursorX, cursorY)
        let scaleX = GuiData.getInvGuiScale()
        let scaleY = GuiData.getInvGuiScale()
        let screenRenderer = ScreenRenderer.singleton()
        let texture = self.clientInstance.getGuiData().getIconTex()
        screenRenderer[].blit(texture, scaleX * cursorX + -1'f32, scaleY * cursorY + -1'f32, 0'i32, 0x5e'i32, 3'f32, 3'f32, 0'i32, 0'i32, addr self.clientInstance.getGuiData().getCursorMat())

proc prepHoloTransforms(self: GameRenderer, a0: float32, a1: bool) {.impl: "gamerenderer_prepHoloTransforms".} =
  if self.level != nil and self.clientInstance.getCameraTargetEntity() != nil:
    self.hudDriftPatch = self.hudDrift.updateAndGenerateMatrixPatch()
  let identity = Matrix.IDENTITY
  var setup: FrameSetup
  setup.view = identity
  setup.augmentation = identity
  setup.headTransform = identity
  setup.unkec = identity
  setup.hudDrift = identity
  setup.leftHandHud = self.getLeftHandHUDMatrixPatch()
  setup.uiToPoseSource = self.getUItoPoseSource()
  self.uiToPoseSource = setup.uiToPoseSource
  self.transitionScreenMat = self.computeTransitionScreenMat()
  setup.transitionScreen = self.transitionScreenMat
  if self.clientInstance.getCameraTargetEntity() != nil:
    setup.cameraPos = self.clientInstance.getCameraTargetEntity().getInterpolatedPosition(a0)
  setup.uiWidth = float32(self.clientInstance.getUIWidth())
  setup.uiHeight = float32(self.clientInstance.getUIHeight())
  setup.invGuiScale = GuiData.getInvGuiScale()
  let livingRoom = self.clientInstance.isLivingroomMode()
  let holoScene = self.clientInstance.getHolosceneRenderer()
  if holoScene == nil:
    setup.holoWidth = 1'f32
    setup.holoHeight = 1'f32
  elif not livingRoom:
    let half = self.clientInstance.getHolosceneRenderer().unk8
    let height = half / self.clientInstance.getHoloInput().getPreferredUIAspectRatio()
    let width = self.clientInstance.getHolosceneRenderer().unk8
    setup.holoWidth = width + width
    setup.holoHeight = height + height
  else:
    setup.holoWidth = 2'f32
    setup.holoHeight = 2'f32 / self.clientInstance.getHoloInput().getPreferredLivingRoomLevelAspectRation()
  var view = identity
  let factor = self.clientInstance.getRealityModeFrameFactor()
  if not (abs(self.unk254) >= 0.01'f32) and self.unk276 and a1:
    self.adjustVRRotationActual(false)
    self.unk276 = false
  let target = self.clientInstance.getCameraTargetEntity()
  if target == nil:
    view = rotatedAboutY(self.vrRotation * makeFullBlock(0x3c8efa35'u32))
  elif target.hasCategory(EntityCategory(1)) and Mob(target).isSleeping():
    view = self.computeViewForSleeping()
  else:
    view = rotatedAboutY(self.vrRotation * makeFullBlock(0x3c8efa35'u32))
    if target.isSneaking():
      for i in 0 .. 3:
        view.m[12 + i] = view.m[4 + i] * 0.1'f32 + view.m[12 + i]
  var lift = identity
  lift.m[12] = 0
  lift.m[13] = self.unk250
  lift.m[14] = 0
  var head = glmMul(self.headTransform, lift)
  let reality = self.clientInstance.isHoloRealityMode()
  if 1'f32 <= factor or not reality:
    setup.view = head
  elif not (factor > 0'f32):
    setup.view = view
  else:
    for i in 0 .. 2:
      head.m[i * 4] = view.m[i * 4]
      head.m[i * 4 + 1] = view.m[i * 4 + 1]
      head.m[i * 4 + 2] = view.m[i * 4 + 2]
      head.m[i * 4 + 3] = 0
    MceMathUtility.interpolateTransforms(setup.view, view, head, factor)
  setup.unk68 = (1'f32 - factor) + self.clientInstance.getHoloInput().unk2ac * factor
  self.unk26c = setup.unk68
  self.computeRealityAugmentationMatrix(setup.augmentation)
  setup.headTransform = self.headTransform
  setup.unkec = self.unk190
  setup.inLevel = false
  if self.clientInstance.getGameRenderer().level != nil:
    if not self.clientInstance.getOptions().getVRLivingRoomMode():
      setup.inLevel = true
  setup.mono = not self.clientInstance.getOptions().getStereoRendering()
  let mapping = self.clientInstance.getInput().getCurrentInputMapping()
  let notInBed = mapping != "screenBed"
  if not self.clientInstance.isShowingMenu() and self.clientInstance.isHoloRealityMode() and notInBed:
    setup.useHudDrift = true
    setup.hudDrift = self.hudDriftPatch
  else:
    setup.useHudDrift = false
  setup.noHudDrift = not self.clientInstance.getOptions().getVRHudDrifts()
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() != 0:
    var data: HolographicPlatformHoloFrameOfReferenceSetupData
    data.unk0 = setup.cameraPos
    data.unkc = setup.uiWidth
    data.unk10 = setup.uiHeight
    data.unk14 = setup.invGuiScale

    data.unk20 = setup.holoWidth
    data.unk24 = setup.holoHeight
    data.unk28 = setup.view
    data.unk68 = setup.unk68
    data.unk6c = setup.augmentation
    data.unkac = setup.headTransform
    data.unkec = setup.unkec

    data.unk12c = int32(ord(setup.inLevel)) or (int32(ord(setup.mono)) shl 8) or
      (int32(ord(setup.useHudDrift)) shl 16) or (int32(ord(setup.noHudDrift)) shl 24)
    data.unk130 = setup.hudDrift
    data.unk170 = setup.leftHandHud
    data.situation = setup.uiToPoseSource
    data.unk1b4 = setup.transitionScreen
    holo.setNewFrameOfReferenceFrameData(data)
  if not self.unk275:
    return
  self.adjustVRRotationActual(true)
  if self.clientInstance.isShowingMenu():
    if self.level == nil or not self.clientInstance.isRealityFullVRMode():
      self.clientInstance.getHoloInput().resetBaseFrameOfReference(1'f32, false)
    else:
      self.recenterHoloUI()
  if self.clientInstance.getLocalPlayer() != nil:
    self.clientInstance.getLocalPlayer().resetLastHmdAngle()
  self.unk275 = false

proc checkAndDrawInputUI(self: GameRenderer) {.impl: "gamerenderer_checkAndDrawInputUI".} =
  if self.clientInstance.getLocalPlayer() != nil:
    if not self.clientInstance.isShowingMenu():
      if not self.clientInstance.getOptions().getHideGui():
        if self.clientInstance.getInput() != nil:
          self.clientInstance.getInput().render()

proc renderCursor(self: GameRenderer, a0: float32, a1: float32) {.impl: "gamerenderer_renderCursor".} =
  let screenRenderer = ScreenRenderer.singleton()
  let texture = self.clientInstance.getGuiData().getIconTex()
  let x = a0 + -1'f32
  let y = -1'f32 + a1
  screenRenderer[].blit(texture, x, y, 0'i32, 0x5e'i32, 3'f32, 3'f32, 0'i32, 0'i32, addr self.clientInstance.getGuiData().getCursorMat())

proc renderDebugScreen(self: GameRenderer, area: var RectangleArea) {.impl: "gamerenderer_renderDebugScreen".} =
  var show = false
  if int32(self.clientInstance.getOptions().getRenderDebug()) == 0:
    discard self.clientInstance.getOptions()
    show = Options.mOptions[OptionID(0x7a)].getBool()
  show = SharedConstants.IsBeta and show
  if self.clientInstance.getHoloInput().holographicMode() != 0 and self.level != nil:
    show = false
  let guiScale = GuiData.getGuiScale()
  if show:
    let wholeScale = cvttss2si32(guiScale)
    var matrix = MatrixStack.World.push()
    let top = matrix.deref()
    let halfScale = (wholeScale + 1) div 2
    let factor = float32(halfScale) / GuiData.getGuiScale()
    for i in 0 .. 11:
      top.m[i] = top.m[i] * factor
    var text = Common.getGameVersionString()
    if self.clientInstance.getLevel() != nil:
      let seed = $cast[int32](self.clientInstance.getLevel().getSeed())
      let protocol = $SharedConstants.NetworkProtocolVersion
      if self.clientInstance.getServerData().isOnlineClient():
        text.add(" (cli-p" & protocol & ", s" & seed & ")")
      else:
        text.add(" (p" & protocol & ", s" & seed & ")")
    text.add(" Gui:" & Util.toString(GuiData.getGuiScale()))
    let scaledWidth = self.clientInstance.getUIWidth() div halfScale
    let textLength = self.clientInstance.getFont().getLineLength(text, 1'f32, false)
    let white = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)
    self.clientInstance.getFont().drawShadow(text, float32(scaledWidth div 2 - textLength div 2), 2'f32, white, false, nil)
    let chipset = MceRenderDevice.instance[].getDeviceInformation()[].getChipsetName()
    let hardware = AppPlatform.singleton().getHardwareInformation()
    let fps = cvttss2si32(ProfilerLite.gProfilerLiteInstance.unk4c0)
    let model = AppPlatform.singleton().getModelName()
    var line = Util.format("%s, %s, %s, FPS:%4d", [fmtArg(model), fmtArg(chipset), fmtArg(hardware.unk4), fmtArg(fps)])
    if GameRenderer.debugFrameCounter mod 600'u64 == 0'u64:
      GameRenderer.debugUsedMemory = AppPlatform.singleton().getUsedMemory()
    GameRenderer.debugFrameCounter = GameRenderer.debugFrameCounter + 1'u64
    let usedMemory = GameRenderer.debugUsedMemory
    if usedMemory >= 1'i64:

      let megabytes = cast[int32](uint32(cast[uint64](usedMemory div 0x100000'i64) and 0xffffffff'u64))
      line.add(Util.format(", Mem:%4dmb", [fmtArg(megabytes)]))
    let lineLength = self.clientInstance.getFont().getLineLength(line, 1'f32, false)
    let uiWidth = self.clientInstance.getUIWidth()
    self.clientInstance.getFont().drawShadow(line, float32((uiWidth div halfScale) div 2 - lineLength div 2), 14'f32, white, false, nil)
    matrix.destruct()
    let right = float32(self.clientInstance.getUIWidth()) * GuiData.getInvGuiScale()
    let bottom = float32(self.clientInstance.getUIHeight()) * GuiData.getInvGuiScale()
    area.set(0'f32, 0'f32, right, bottom)

proc getLeftHandHUDMatrixPatch(self: GameRenderer): Matrix {.impl: "gamerenderer_getLeftHandHUDMatrixPatch".} =
  let ratio = self.clientInstance.getHoloInput().getPreferredUIAspectRatio()
  let identity = Matrix.IDENTITY
  let down = -0.5'f32 * (makeFullBlock(0x3f333333'u32) / ratio)
  var scale: Matrix
  for i in 0 .. 3:
    scale.m[i] = 0.35'f32 * identity.m[i]
    scale.m[4 + i] = down * identity.m[4 + i]
    scale.m[8 + i] = identity.m[8 + i]
    scale.m[12 + i] = identity.m[12 + i]
  let up = (makeFullBlock(0x3f333333'u32) / ratio) * 0.5'f32
  var offset = identity
  for i in 0 .. 3:
    offset.m[12 + i] = up * identity.m[4 + i] + identity.m[12 + i]
  let sinLean = makeFullBlock(0x3eaf1d44'u32)
  let cosLean = makeFullBlock(0x3f708fb2'u32)
  let cosTilt = makeFullBlock(0x3f7746ea'u32)
  let sinTilt = makeFullBlock(0x3e8483ee'u32)
  var rotation: Matrix
  for i in 0 .. 3:
    rotation.m[i] = identity.m[8 + i] * sinLean - cosLean * identity.m[i]
    let back = identity.m[8 + i] * -cosLean - identity.m[i] * sinLean
    rotation.m[4 + i] = identity.m[4 + i] * cosTilt - back * sinTilt
    rotation.m[8 + i] = back * cosTilt + identity.m[4 + i] * sinTilt
    rotation.m[12 + i] = identity.m[12 + i]
  glmMul(glmMul(rotation, offset), scale)

proc getUItoPoseSource(self: GameRenderer): int32 {.impl: "gamerenderer_getUItoPoseSource".} =
  if self.clientInstance.getHoloInput().holographicMode() == 0:
    return 0
  if self.level == nil:
    return 1
  if self.clientInstance.isLivingroomMode():
    return 2
  if self.clientInstance.isHoloRealityMode() and self.clientInstance.isVRTransitioning():
    return 3
  if not self.clientInstance.isRealityFullVRMode():
    return self.uiToPoseSource
  if self.clientInstance.isShowingMenu():
    return 4
  if self.clientInstance.getOptions().getVRHandControlsHUD() and
      (int32(self.clientInstance.getHoloInput().unk294) and 0xff) != 0:
    return 6
  5

proc computeTransitionScreenMat(self: GameRenderer): Matrix {.impl: "gamerenderer_computeTransitionScreenMat".} =
  result = self.clientInstance.getHoloInput().getTransform(TransformSpace(7), TransformSpace(0xf), TransformSpace(0))
  var offset = Matrix.IDENTITY
  let translation = self.clientInstance.getHoloInput().getTransformTranslation(TransformSpace(10), TransformSpace(7), TransformSpace(0))
  offset.m[12] = translation.x
  offset.m[13] = translation.y
  offset.m[14] = translation.z
  offset.m[15] = 1
  result = glmMul(result, offset)

proc getHoloLevelWidthHeight(self: GameRenderer, a0: var float32, a1: var float32) {.impl: "gamerenderer_getHoloLevelWidthHeight".} =
  if self.clientInstance.getHolosceneRenderer() == nil:
    a0 = 1'f32
    a1 = 1'f32
  else:
    a0 = 2'f32
    a1 = 2'f32 / self.clientInstance.getHoloInput().getPreferredLivingRoomLevelAspectRation()

proc getHoloUIWidthHeight(self: GameRenderer, a0: var float32, a1: var float32) {.impl: "gamerenderer_getHoloUIWidthHeight".} =
  if self.clientInstance.getHolosceneRenderer() == nil:
    a0 = 1'f32
    a1 = 1'f32
  else:
    let half = self.clientInstance.getHolosceneRenderer().unk8
    let height = half / self.clientInstance.getHoloInput().getPreferredUIAspectRatio()
    let width = self.clientInstance.getHolosceneRenderer().unk8
    a0 = width + width
    a1 = height + height

proc adjustVRRotationActual(self: GameRenderer, a0: bool) {.impl: "gamerenderer_adjustVRRotationActual".} =
  let target = self.clientInstance.getCameraTargetEntity()
  if target == nil:
    return
  let showingMenu = self.clientInstance.isShowingMenu()
  if not a0 and showingMenu:
    return
  var rotation: float32
  if not target.isRiding() or not target.getRide().inheritRotationWhenRiding:
    let transform = self.clientInstance.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(0xe), TransformSpace(0xf))
    let direction = MceMathUtility.getBestHorizDirFromViewMatrix(transform)
    rotation = self.clientInstance.getCameraTargetEntity().rot.y + direction
  else:
    rotation = self.vrRotation
  self.vrRotation = rotation + self.unk25c

proc computeViewForSleeping(self: GameRenderer): Matrix {.impl: "gamerenderer_computeViewForSleeping".} =
  let identity = Matrix.IDENTITY
  let turn = rotatedAboutY(self.sleepHeadsetDir * makeFullBlock(0x3c8efa35'u32))
  var head = self.headTransform
  head.m[12] = 0
  head.m[13] = 0
  head.m[14] = 0
  var lifted = identity
  for i in 0 .. 3:
    lifted.m[12 + i] = identity.m[8 + i] * 0.2'f32 + identity.m[12 + i]
  glmMul(glmMul(lifted, turn), head)

proc computeRealityAugmentationMatrix(self: GameRenderer, a0: var Matrix) {.impl: "gamerenderer_computeRealityAugmentationMatrix".} =
  let t = 1'f32 - self.clientInstance.getRealityModeFrameFactor()
  let transform = self.clientInstance.getHoloInput().getTransform(TransformSpace(0xe), TransformSpace(7), TransformSpace(0))
  var blended = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  var rotationOnly = transform
  rotationOnly.m[12] = 0
  rotationOnly.m[13] = 0
  rotationOnly.m[14] = 0
  rotationOnly.m[15] = 1
  MceMathUtility.interpolateTransforms(blended, rotationOnly, transform, t)
  a0 = blended

proc recenterHoloUI(self: GameRenderer) {.impl: "gamerenderer_recenterHoloUI".} =
  if self.level == nil:
    return
  if self.clientInstance.getCameraTargetEntity() == nil:
    return
  var target = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  if ((int32(self.clientInstance.getHoloInput().unk294) shr 8) and 0xff) == 0:
    let origin = self.clientInstance.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(1), TransformSpace(10))
    if (cast[uint32](int32(self.level.getHitResult().kind)) and 0xfffffffe'u32) == 2:
      let ahead = self.clientInstance.getHoloInput().getTransformZDir(TransformSpace(0x10), TransformSpace(1), TransformSpace(10))
      target = Vec3(x: ahead.x * 6'f32 + origin.x, y: ahead.y * 6'f32 + origin.y, z: 6'f32 * ahead.z + origin.z)
    else:
      target = self.level.getHitResult().pos
  let t = self.clientInstance.getHoloInput().getTransform(TransformSpace(1), TransformSpace(0x10), TransformSpace(10)).m
  let candidate = self.computeCandidateUIPlacementHorizontal()

  let targetY = (t[13] + (t[9] * target.z + t[1] * target.x)) + t[5] * target.y
  let candX = (t[12] + (t[8] * candidate.z + t[0] * candidate.x)) + t[4] * candidate.y
  let targetZ = (t[14] + (t[10] * target.z + t[2] * target.x)) + t[6] * target.y
  let candY = (t[13] + (t[9] * candidate.z + t[1] * candidate.x)) + t[5] * candidate.y
  let targetX = (t[12] + (t[8] * target.z + t[0] * target.x)) + t[4] * target.y
  let candZ = (t[14] + (t[10] * candidate.z + t[2] * candidate.x)) + t[6] * candidate.y
  let targetDistance = sqrt((targetX * targetX + targetZ * targetZ) + targetY * targetY)
  var distance = sqrt((candZ * candZ + candY * candY) + candX * candX)
  if ((int32(self.clientInstance.getHoloInput().unk294) shr 8) and 0xff) == 0:
    if not (distance > targetDistance):
      distance = targetDistance
  if not (distance > 0.8'f32):
    distance = 0.8'f32
  let right = self.clientInstance.getHoloInput().getTransformXDir(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  let flat = sqrt(right.x * right.x + right.z * right.z)
  var forwardX: float32
  var forwardY: float32
  var forwardZ: float32
  if flat >= 0.0001'f32:
    let inv = 1'f32 / flat
    forwardX = -right.z * inv
    forwardZ = right.x * inv
    forwardY = 0'f32
  else:
    forwardX = Vec3.ZERO.x
    forwardY = Vec3.ZERO.y
    forwardZ = Vec3.ZERO.z
  let head = self.clientInstance.getHoloInput().getTransform(TransformSpace(0xf), TransformSpace(9), TransformSpace(0))
  var placement: Matrix
  placement.m[0] = -forwardZ
  placement.m[1] = 0'f32
  placement.m[2] = forwardX
  placement.m[3] = 0'f32
  placement.m[4] = 0'f32
  placement.m[5] = 1'f32
  placement.m[6] = 0'f32
  placement.m[7] = 0'f32
  placement.m[8] = -forwardX
  placement.m[9] = -forwardY
  placement.m[10] = -forwardZ
  placement.m[11] = 0'f32
  placement.m[12] = forwardX * distance
  placement.m[13] = forwardY * distance
  placement.m[14] = forwardZ * distance
  placement.m[15] = 1'f32
  var placed = glmMul(head, placement)
  let ratio = distance / self.clientInstance.getHoloInput().getDefaultIngameUIDistance()
  for i in 0 .. 11:
    placed.m[i] = placed.m[i] * ratio
  self.clientInstance.getHoloInput().unk280.x = distance
  self.clientInstance.getHolosceneRenderer().unk5f4 = distance
  self.clientInstance.getHoloInput().setHeadlockedUITransform(placed)

proc updatePointerLocation(self: GameRenderer, x: int16, y: int16) {.impl: "gamerenderer_updatePointerLocation".} =
  self.pointerX = x
  self.pointerY = y

proc tick(self: GameRenderer) {.impl: "gamerenderer_tick".} =
  let player = self.clientInstance.getLocalPlayer()
  if player != nil:
    if player.getLoadingState() == 0x10:
      if player.isRegionValid():
        self.tickLightTexture(player.getDimension(), 1'f32)
      if self.clientInstance.getCameraTargetEntity() == nil:
        self.clientInstance.setCameraTargetEntity(self.clientInstance.getLocalPlayer())
      self.ticks = self.ticks +% 1
      EntityRenderDispatcher.getInstance().getItemInHandRenderer().tick()

proc adjustVRRotationSmoothTurningMode(self: GameRenderer, delta: float32) {.impl: "gamerenderer_adjustVRRotationSmoothTurningMode".} =
  self.vrRotation = self.vrRotation + delta

proc computeCandidateUIPlacementHorizontal(self: GameRenderer): Vec3 {.impl: "gamerenderer_computeCandidateUIPlacementHorizontal".} =
  let position = self.clientInstance.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(1), TransformSpace(10))
  let right = self.clientInstance.getHoloInput().getTransformXDir(TransformSpace(0x10), TransformSpace(1), TransformSpace(10))
  let ahead = Vec3(x: position.x - right.z * 6'f32, y: position.y, z: 6'f32 * right.x + position.z)
  let region = self.clientInstance.getCameraTargetEntity().getRegion()
  let hit = region.clip(position, ahead, false, false, 200'i32, false)
  if (int32(hit.kind) and not 1'i32) == 2:
    return ahead
  hit.pos

proc getIncompleteScreenContext(self: GameRenderer): ScreenContext {.impl: "gamerenderer_getIncompleteScreenContext".} =
  if not GameRenderer.incompleteCameraReady:
    construct(GameRenderer.incompleteCamera.viewMatrixStack)
    construct(GameRenderer.incompleteCamera.worldMatrixStack)
    construct(GameRenderer.incompleteCamera.projectionMatrixStack)
    GameRenderer.incompleteCamera.worldRight = Vec3()
    GameRenderer.incompleteCamera.worldUp = Vec3()
    GameRenderer.incompleteCamera.worldForward = Vec3()
    GameRenderer.incompleteCamera.worldPosition = Vec3()
    GameRenderer.incompleteCameraReady = true
  if not GameRenderer.incompleteClockReady:
    construct(GameRenderer.incompleteClock)
    GameRenderer.incompleteClockReady = true
  let renderContext = MceRenderContextImmediate.get()
  var graphContext: RenderGraphContext
  var ui = UIRenderContext(self.uiRenderContext)
  construct(graphContext, renderContext[], GameRenderer.incompleteCamera, GameRenderer.incompleteClock,
    MceGlobalConstantBuffers.instance[], MceGlobalConstantBufferManager.instance[], ui, -1'i32, -1'i32, -1'f32)
  construct(result, graphContext, 0'u16)

proc clearRenderTarget(T: typedesc[GameRenderer], a0: var RenderGraphContext, a1: ClientInstance) {.impl: "gamerenderer_clearRenderTarget".} =
  var color: Color
  if a1.getLevelRenderer() != nil:
    color = a1.getLevelRenderer().getLevelRendererPlayer().getFogClearColor()
  elif a1.getLocalPlayer() != nil and a1.getLocalPlayer().isRegionValid():
    color = a1.getLocalPlayer().getDimension().getFogColor(a0.uiScreenContext.unkc)
  if a1.getHoloInput().holographicMode() != 0 and a1.isExitingLevel():
    color = Color(r: 0, g: 0, b: 0, a: 0)
  a0.renderContext[].clearColorBuffer(color)
  a0.renderContext[].clearDepthStencilBuffer()

proc renderInsideCubes(self: GameRenderer, partialTicks: float32) {.impl: "gamerenderer_renderInsideCubes".} =
  if self.insideCubeRenderer != nil:
    self.insideCubeRenderer.render(partialTicks)

proc wasViewInsideSolidBlockLastRender(self: GameRenderer): bool {.impl: "gamerenderer_wasViewInsideSolidBlockLastRender".} =
  self.insideCubeRenderer != nil and self.insideCubeRenderer.unk98

proc setInsideCubePlane(self: GameRenderer, a0: var Vec4, a1: var Vec3) {.impl: "gamerenderer_setInsideCubePlane".} =
  self.insideCubeRenderer.plane = a0
  self.insideCubeRenderer.planePoint = a1

proc captureHeadsetDirForSleeping(self: GameRenderer) {.impl: "gamerenderer_captureHeadsetDirForSleeping".} =
  let transform = self.clientInstance.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(0xf), TransformSpace(0))
  self.sleepHeadsetDir = MceMathUtility.getBestHorizDirFromViewMatrix(transform)
