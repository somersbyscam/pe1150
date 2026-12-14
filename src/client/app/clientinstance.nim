import gamemath
import api

proc construct(self: ClientInstance, minecraftGame: MinecraftGame, iMinecraftApp: IMinecraftApp, soundEngine: SoundEngine, minecraftApiApi: MinecraftApiApi, a4: ptr FilePathManager, minecraftEventing: MinecraftEventing) {.impl: "clientinstance_construct".} =
  let self {.cursor.} = self
  self.unk10 = 0
  self.unk14 = iMinecraftApp
  self.minecraftGame = minecraftGame
  self.holoInput = nil
  self.serverData = nil
  self.unk28 = nil
  self.voiceSystem = nil
  self.localPlayer = nil
  self.cameraTargetEntity = nil
  self.unk38 = 0
  self.inProgressBAI = nil
  self.unk3c = 1'f32
  self.unk40 = 1'f32
  self.realityModeToggleTriggered = false
  self.clientPlayMode = ClientPlayMode(0)
  self.unk4c = false
  self.unk50 = 0
  self.dictationText = ""
  self.uiWidth = 1
  self.uiHeight = 1
  self.unk74 = nil
  self.displayPosition = false
  self.holoInput = newHolographicPlatform()
  self.voiceSystem = newVoiceSystem()
  self.skinInfoFactoryBase.createSkin = proc (): SkinInfoData {.closure, raises: [].} = self.createSkin()
  self.gameCallbacksBase = ClientInstanceCallbacks(client: self)
  self.unk74 = newTaskGroup(WorkerPool.ASYNC[], "A client task group")
  self.serverData = newMinecraft(self.unk14, self.gameCallbacksBase, self.skinInfoFactoryBase, soundEngine, minecraftApiApi, ClientInstance.emptyWhitelist, ClientInstance.emptyOpsList, a4, 0'i64, minecraftEventing)
  self.lastPointerLocation = Vec3.ZERO
  self.unk50 = steadyClockNowNs()
  self.unk58 = false
  self.dictationText = ""

proc destruct(self: ClientInstance) {.impl: "clientinstance_destruct".} =
  if self.unk74 != nil:
    self.unk74.destruct()
  self.unk74 = nil
  self.dictationText = ""
  self.inProgressBAI = nil
  if self.voiceSystem != nil:
    self.voiceSystem.destruct()
  self.voiceSystem = nil
  if self.holoInput != nil:
    self.holoInput.destruct()
  self.holoInput = nil
  if self.serverData != nil:
    self.serverData.destruct()
  self.serverData = nil

proc init(self: ClientInstance) {.impl: "clientinstance_init".} =
  self.uiWidth = 1
  self.uiHeight = 1

proc stop(T: typedesc[ClientInstance]) {.impl: "clientinstance_stop".} =
  discard

proc shutdown(self: ClientInstance) {.impl: "clientinstance_shutdown".} =
  self.serverData.teardown()
  self.localPlayer = nil
  self.unk28 = nil
  self.cameraTargetEntity = nil

proc leaveGame(self: ClientInstance, a0: bool) {.impl: "clientinstance_leaveGame".} =
  if a0:
    self.minecraftGame.getScreenChooser().setStartMenuScreen()
  if self.localPlayer != nil:
    for user in self.localPlayer.getLevel().getUsers():
      user.deleteContainerManager()
  self.unk28 = nil
  self.cameraTargetEntity = nil
  self.localPlayer = nil
  self.displayPosition = false
  self.minecraftGame.getGameRenderer().setLevel(nil, nil)
  self.minecraftGame.getInput().resetPlayerState()
  self.minecraftGame.getGuiData().clearMessages()
  self.minecraftGame.getEventing().forceSendEvents()
  self.serverData.stopGame()

proc getScreenChooser(self: ClientInstance): ScreenChooser {.impl: "clientinstance_getScreenChooser".} =
  self.minecraftGame.getScreenChooser()

proc getGameRenderer(self: ClientInstance): GameRenderer {.impl: "clientinstance_getGameRenderer".} =
  self.minecraftGame.getGameRenderer()

proc getInput(self: ClientInstance): MinecraftInputHandler {.impl: "clientinstance_getInput".} =
  self.minecraftGame.getInput()

proc getGuiData(self: ClientInstance): GuiData {.impl: "clientinstance_getGuiData".} =
  self.minecraftGame.getGuiData()

proc getEventing(self: ClientInstance): MinecraftEventing {.impl: "clientinstance_getEventing".} =
  self.minecraftGame.getEventing()

proc tick(T: typedesc[ClientInstance]) {.impl: "clientinstance_tick".} =
  discard

proc update(self: ClientInstance): bool {.impl: "clientinstance_update".} =
  self.unk4c = self.serverData.update()
  if self.holoInput.holographicMode() != 0:
    self.processNewGazeHoloScreenData()
  self.unk4c

proc getHoloInput(self: ClientInstance): HolographicPlatform {.impl: "clientinstance_getHoloInput".} =
  self.holoInput

proc lowWord(value: float32): int16 =
  cast[int16](uint16(cast[uint32](ftoi(value)) and 0xffff'u32))

proc processNewGazeHoloScreenData(self: ClientInstance) {.impl: "clientinstance_processNewGazeHoloScreenData".} =
  let holo = self.holoInput
  holo.unk2d0 = false
  let handTracked = ((int32(holo.unk294) shr 8) and 0xff) != 0
  if int32(self.clientPlayMode) == 4 and holo.isVRMode() and feq(self.unk40, 0'f32):
    let stealsMouse = self.minecraftGame.getScreen().shouldStealMouse()
    if not handTracked and stealsMouse:
      self.minecraftGame.getGameRenderer().unk274 = false
      return
  let identity = Matrix.IDENTITY
  var tilt = identity
  let cursorNeeded = self.minecraftGame.isHoloCursorNeeded()
  if not handTracked and not cursorNeeded:
    let angle = self.minecraftGame.getGameRenderer().unk260 * cast[float32](0x3c8efa35'u32)
    let c = cos(angle)
    let s = sin(angle)
    let negS = -s
    for i in 0 .. 3:
      tilt.m[4 + i] = s * identity.m[8 + i] + identity.m[4 + i] * c
      tilt.m[8 + i] = c * identity.m[8 + i] + negS * identity.m[4 + i]
  let gazeToHead = holo.getTransform(TransformSpace(0x13), TransformSpace(8), TransformSpace(0))
  let headToScreen = holo.getTransform(TransformSpace(8), TransformSpace(6), TransformSpace(0))
  let q = glmMul(headToScreen, glmMul(gazeToHead, tilt)).m
  let reach = if handTracked: cast[float32](0xbe4ccccd'u32) else: cast[float32](0x3e99999a'u32)
  if not (q[14] >= reach):
    self.minecraftGame.getGameRenderer().unk274 = false
    return
  var t = 0'f32
  if abs(q[10]) > cast[float32](0x358637bd'u32):
    t = (-q[14]) / q[10]
  let x = q[8] * t + q[12]
  if abs(x) >= 1'f32:
    self.minecraftGame.getGameRenderer().unk274 = false
    return
  let y = t * q[9] + q[13]
  if abs(y) >= 1'f32:
    self.minecraftGame.getGameRenderer().unk274 = false
    return
  let m = self.holoInput.getTransform(TransformSpace(6), TransformSpace(5), TransformSpace(0)).m
  var screenX = (m[0] * x + m[12]) + m[4] * y
  var screenY = (m[1] * x + m[13]) + m[5] * y
  screenX = screenX * GuiData.getGuiScale()
  screenY = screenY * GuiData.getGuiScale()
  holo.unk2d0 = true
  if holo.unk2d2:
    holo.unk2c0 = x
    holo.unk2c4 = y
    holo.unk2d2 = false
  var pointer = int32(self.minecraftGame.getInput().getHoloUIInputMode()) == 2
  if not pointer:
    if int32(self.minecraftGame.getInput().getHoloUIInputMode()) == 3:
      pointer = not self.minecraftGame.isHoloCursorNeeded()
  if not pointer:
    let mode = int32(self.minecraftGame.getInput().getHoloUIInputMode())
    self.minecraftGame.getGameRenderer().unk274 = mode == 3
    let dx = x - holo.unk2c0
    let dy = y - holo.unk2c4
    if sqrt(dy * dy + dx * dx) > cast[float32](0x3e99999a'u32):
      self.minecraftGame.getInput().updateHoloUIInputMode(HoloUIInputMode(2), false)
    return
  let pixelX = lowWord(screenX)
  let pixelY = lowWord(screenY)
  let data = PointerLocationEventData(unk0: int32(ord(self.minecraftGame.getCurrentInputMode())), x: pixelX, y: pixelY)
  let handled = ClientInputCallbacks.handlePointerLocation(self, data, FocusImpact(2))
  let needed = self.minecraftGame.isHoloCursorNeeded()
  let renderer = self.minecraftGame.getGameRenderer()
  if needed:
    renderer.unk274 = true
  elif not handTracked:
    renderer.unk274 = false
  else:
    renderer.unk274 = handled
  holo.gazeCursor.x = x
  holo.gazeCursor.y = y
  holo.unk2d2 = true
  self.minecraftGame.getGameRenderer().unk108 = x
  self.minecraftGame.getGameRenderer().unk10c = y

proc isRealityFullVRMode(self: ClientInstance): bool {.impl: "clientinstance_isRealityFullVRMode".} =
  if int32(self.clientPlayMode) == 4:
    if self.holoInput.isVRMode():
      return feq(self.unk40, 0'f32)
  false

proc getScreen(self: ClientInstance): AbstractScreen {.impl: "clientinstance_getScreen".} =
  self.minecraftGame.getScreen()

proc isHoloCursorNeeded(self: ClientInstance): bool {.impl: "clientinstance_isHoloCursorNeeded".} =
  self.minecraftGame.isHoloCursorNeeded()

proc computeScreenCoordsFromScreenNormCoords(self: ClientInstance, a0: float32, a1: float32, a2: var int16, a3: var int16) {.impl: "clientinstance_computeScreenCoordsFromScreenNormCoords".} =
  let m = self.holoInput.getTransform(TransformSpace(6), TransformSpace(5), TransformSpace(0)).m
  a2 = lowWord((m[0] * a0 + m[12] + m[4] * a1) * GuiData.getGuiScale())
  a3 = lowWord((a0 * m[1] + m[13] + a1 * m[5]) * GuiData.getGuiScale())

proc getCurrentInputMode(self: ClientInstance): InputMode {.impl: "clientinstance_getCurrentInputMode".} =
  self.minecraftGame.getCurrentInputMode()

proc endFrame(T: typedesc[ClientInstance]) {.impl: "clientinstance_endFrame".} =
  discard

proc getLocalPlayer(self: ClientInstance): LocalPlayer {.impl: "clientinstance_getLocalPlayer".} =
  self.localPlayer

proc startExternalNetworkWorld(self: ClientInstance, a0: SocialGameConnectionInfo, a1: string, a2: bool) {.impl: "clientinstance_startExternalNetworkWorld".} =
  if not self.minecraftGame.hasNetworkPrivileges(true):
    self.minecraftGame.getScreenChooser().setDisconnectScreen("disconnectionScreen.cantConnect",
      "disconnectionScreen.noInternet", "")
    return
  if a2:

    let params = @[a1]
    let info = a0
    self.minecraftGame.getScreenChooser().pushXblOptionalSignInScreen(I18n.get("networkWorld.thirdparty.connect", params),
      I18n.get("xbox.thirdpartysignin.line1", params), "xbox.thirdpartysignin.line2", "textures/gui/newgui/lava",
      proc () {.closure, raises: [].} =
        self.startExternalNetworkWorld(info, a1))
    return
  self.startExternalNetworkWorld(a0, a1)

proc getUserManager(self: ClientInstance): pointer {.impl: "clientinstance_getUserManager".} =
  self.minecraftGame.getUserManager()

proc startExternalNetworkWorld(self: ClientInstance, a0: SocialGameConnectionInfo, a1: string) {.impl: "clientinstance_startExternalNetworkWorldV2".} =
  let self {.cursor.} = self
  var info = a0
  info.thirdParty.unk0 = info.hostIp
  var server: PingedCompatibleServer
  construct(server)
  if not server.address.fromStringExplicitPort(cstring(info.hostIp), uint16(info.port and 0xffff), 0):
    self.minecraftGame.getScreenChooser().setDisconnectScreen("disconnectionScreen.invalidIP", "", "")
    return
  server.unk0 = a1
  let valid = info.thirdParty.creatorId.len != 0 and info.thirdParty.whitelistUrl.len != 0
  self.minecraftGame.getEventing().fireEventStartWorld(MinecraftEventingNetworkType(int32(valid) * 3 + 2), info.hostIp)
  let target = server
  let thirdParty = info.thirdParty
  let handler = newGameServerConnectProgressHandler(proc () {.closure, raises: [].} =
    self.minecraftGame.joinMultiplayer(initSocialGameConnectionInfo(target.address, thirdParty), false))
  self.minecraftGame.getScreenChooser().pushNetworkProgressScreen("joining_multiplayer_external_server", handler)

proc onTick(self: ClientInstance, a0: int32, a1: int32) {.impl: "clientinstance_onTick".} =
  if self.serverData.getGameMode() != nil:

    self.serverData.getGameMode().setTrialMode(false)
  if not self.serverData.getSimPaused():
    let levelRenderer = self.minecraftGame.getLevelRenderer()
    if levelRenderer != nil:
      let level = self.serverData.getLevel()
      self.minecraftGame.getMobEffectsLayout()[].tick()
      self.minecraftGame.getGuiData().tick()
      self.minecraftGame.getGameRenderer().tick()
      levelRenderer.tick()
      levelRenderer.seasonsRenderer[].tick()
      if self.localPlayer != nil:
        level.animateTick(self.localPlayer)
      if self.minecraftGame.getScreen().renderGameBehind():
        if a0 == a1:
          self.minecraftGame.getTextures().tick()
        levelRenderer.particleEngine[].tick()
  self.minecraftGame.getScreenStack()[].setScreenTickingFlag(true)
  if not self.minecraftGame.unk154:
    self.forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
      screen.tick(a0, a1), false)
  self.minecraftGame.getScreenStack()[].setScreenTickingFlag(false)
  discard self.minecraftGame.updateScheduledScreen()

proc getServerData(self: ClientInstance): Minecraft {.impl: "clientinstance_getServerData".} =
  self.serverData

proc getLevelRenderer(self: ClientInstance): LevelRenderer {.impl: "clientinstance_getLevelRenderer".} =
  self.minecraftGame.getLevelRenderer()

proc getLevel(self: ClientInstance): Level {.impl: "clientinstance_getLevel".} =
  self.serverData.getLevel()

proc getMobEffectsLayout(self: ClientInstance): ptr MobEffectsLayout {.impl: "clientinstance_getMobEffectsLayout".} =
  self.minecraftGame.getMobEffectsLayout()

proc getTextures(self: ClientInstance): MceTextureGroup {.impl: "clientinstance_getTextures".} =
  self.minecraftGame.getTextures()

proc forEachVisibleScreen(self: ClientInstance, a0: proc (a0: AbstractScreen) {.closure, raises: [].}, a1: bool) {.impl: "clientinstance_forEachVisibleScreen".} =
  var lowFrequency = false
  if a1:
    if self.holoInput.getVRLowFrequencyHUD():
      if int32(self.clientPlayMode) == 4:
        if self.holoInput.isVRMode():
          if zfEq(self.unk40, 0'f32):
            if not self.minecraftGame.isShowingMenu():
              lowFrequency = not self.minecraftGame.getScreenStack()[].hasChangedThisFrame()
  self.minecraftGame.getScreenStack()[].forEachVisibleScreen(a0, self.unk4c, lowFrequency)

proc onLevelCorrupt(self: ClientInstance) {.impl: "clientinstance_onLevelCorrupt".} =
  let levelName = self.serverData.getLevel().getLevelData().getLevelName()
  let prefix = "\"%" & ColorFormat.ColorCodeFromColor(Color.WHITE) & "\" "
  let message = Util.simpleFormat(prefix & I18n.get("worldError.writeCorrupted"), @[levelName])
  self.minecraftGame.leaveGame(false)
  self.minecraftGame.getScreenChooser().setDisconnectScreen("", message, "")

proc onGameModeChanged(self: ClientInstance) {.impl: "clientinstance_onGameModeChanged".} =
  let input = self.minecraftGame.getInput()
  input.onConfigChanged(createConfig(self.minecraftGame))

proc onInternetUpdate(self: ClientInstance) {.impl: "clientinstance_onInternetUpdate".} =
  self.minecraftGame.getScreen().onInternetUpdate()

proc onGameSessionReset(self: ClientInstance) {.impl: "clientinstance_onGameSessionReset".} =
  ClientCommands.setupStartMenuScreen(self.serverData.getCommands()[], self.minecraftGame)

proc onLevelExit(self: ClientInstance) {.impl: "clientinstance_onLevelExit".} =
  self.unk10 = 0
  self.minecraftGame.getGuiData().clearAllTTSMessages()
  self.minecraftGame.onClientLevelExit(self)

proc createSkin(self: ClientInstance): ClientSkinInfoData {.impl: "clientinstance_createSkin".} =
  newClientSkinInfoData()

proc setPlayer(self: ClientInstance, localPlayer: LocalPlayer) {.impl: "clientinstance_setPlayer".} =
  self.localPlayer = localPlayer

proc getCameraEntity(self: ClientInstance): Entity {.impl: "clientinstance_getCameraEntity".} =
  if self.unk28 == nil:
    return self.localPlayer
  self.unk28

proc setCameraEntity(self: ClientInstance, entity: Entity) {.impl: "clientinstance_setCameraEntity".} =
  self.unk28 = entity

proc getCameraTargetEntity(self: ClientInstance): Entity {.impl: "clientinstance_getCameraTargetEntity".} =
  self.cameraTargetEntity

proc setCameraTargetEntity(self: ClientInstance, entity: Entity) {.impl: "clientinstance_setCameraTargetEntity".} =
  self.cameraTargetEntity = entity

proc isHoloviewerMode(self: ClientInstance): bool {.impl: "clientinstance_isHoloviewerMode".} =
  int32(self.clientPlayMode) == 3

proc isHoloscreenMode(self: ClientInstance): bool {.impl: "clientinstance_isHoloscreenMode".} =
  int32(self.clientPlayMode) == 2

proc isLivingroomMode(self: ClientInstance): bool {.impl: "clientinstance_isLivingroomMode".} =
  int32(self.clientPlayMode) == 8 or int32(self.clientPlayMode) == 6

proc isExitingLevel(self: ClientInstance): bool {.impl: "clientinstance_isExitingLevel".} =
  uint32(int32(self.clientPlayMode)) - 7'u32 < 2'u32

proc isNotVLRMode(self: ClientInstance): bool {.impl: "clientinstance_isNotVLRMode".} =
  let mode = int32(self.clientPlayMode)
  mode == 0 or (mode != 8 and mode != 6)

proc isHoloRealityMode(self: ClientInstance): bool {.impl: "clientinstance_isHoloRealityMode".} =
  int32(self.clientPlayMode) == 4

proc isVRClient(self: ClientInstance): bool {.impl: "clientinstance_isVRClient".} =
  self.holoInput.isVRMode()

proc getRealityModeFrameFactor(self: ClientInstance): float32 {.impl: "clientinstance_getRealityModeFrameFactor".} =
  self.unk40

proc getHoloviewerScale(self: ClientInstance): float32 {.impl: "clientinstance_getHoloviewerScale".} =
  self.unk3c

proc setRealityModeFrameFactor(self: ClientInstance, a0: float32) {.impl: "clientinstance_setRealityModeFrameFactor".} =
  self.unk40 = a0

proc getRealityModeToggleTriggered(self: ClientInstance): bool {.impl: "clientinstance_getRealityModeToggleTriggered".} =
  self.realityModeToggleTriggered

proc setRealityModeToggleTriggered(self: ClientInstance, value: bool) {.impl: "clientinstance_setRealityModeToggleTriggered".} =
  self.realityModeToggleTriggered = value

proc getClientPlayMode(self: ClientInstance): ClientPlayMode {.impl: "clientinstance_getClientPlayMode".} =
  self.clientPlayMode

proc setClientPlayMode(self: ClientInstance, clientPlayMode: ClientPlayMode) {.impl: "clientinstance_setClientPlayMode".} =
  self.clientPlayMode = clientPlayMode

proc setUIWidth(self: ClientInstance, value: int32) {.impl: "clientinstance_setUIWidth".} =
  self.uiWidth = value

proc setUIHeight(self: ClientInstance, value: int32) {.impl: "clientinstance_setUIHeight".} =
  self.uiHeight = value

proc getUIWidth(self: ClientInstance): int32 {.impl: "clientinstance_getUIWidth".} =
  self.uiWidth

proc getUIHeight(self: ClientInstance): int32 {.impl: "clientinstance_getUIHeight".} =
  self.uiHeight

proc getMinecraftGame(self: ClientInstance): MinecraftGame {.impl: "clientinstance_getMinecraftGame".} =
  self.minecraftGame

proc quit(self: ClientInstance) {.impl: "clientinstance_quit".} =
  self.minecraftGame.quit()

proc getAutomationClient(self: ClientInstance): AutomationAutomationClient {.impl: "clientinstance_getAutomationClient".} =
  self.minecraftGame.getAutomationClient()

proc getFont(self: ClientInstance): Font {.impl: "clientinstance_getFont".} =
  self.minecraftGame.getFont()

proc getRuneFont(self: ClientInstance): Font {.impl: "clientinstance_getRuneFont".} =
  self.minecraftGame.getRuneFont()

proc getUnicodeFont(self: ClientInstance): Font {.impl: "clientinstance_getUnicodeFont".} =
  self.minecraftGame.getUnicodeFont()

proc getGeometryGroup(self: ClientInstance): GeometryGroup {.impl: "clientinstance_getGeometryGroup".} =
  self.minecraftGame.getGeometryGroup()

proc getMultiplayer(self: ClientInstance): pointer {.impl: "clientinstance_getMultiplayer".} =
  self.minecraftGame.getMultiplayer()

proc getLocalServerLevel(self: ClientInstance): Level {.impl: "clientinstance_getLocalServerLevel".} =
  self.minecraftGame.getLocalServerLevel()

proc getResourcePackRepository(self: ClientInstance): ResourcePackRepository {.impl: "clientinstance_getResourcePackRepository".} =
  self.minecraftGame.getResourcePackRepository()

proc getResourcePackManager(self: ClientInstance): ResourcePackManager {.impl: "clientinstance_getResourcePackManager".} =
  self.minecraftGame.getResourcePackManager()

proc getResourcePacksInfoData(self: ClientInstance): var ResourcePacksInfoData {.impl: "clientinstance_getResourcePacksInfoData".} =
  self.minecraftGame.getResourcePacksInfoData()

proc getSkinGeometryGroup(self: ClientInstance): SkinGeometryGroup {.impl: "clientinstance_getSkinGeometryGroup".} =
  self.minecraftGame.getSkinGeometryGroup()

proc getSkinRepository(self: ClientInstance): SkinRepository {.impl: "clientinstance_getSkinRepository".} =
  self.minecraftGame.getSkinRepository()

proc wantToQuit(self: ClientInstance): bool {.impl: "clientinstance_wantToQuit".} =
  self.minecraftGame.wantToQuit()

proc isReadyToRender(self: ClientInstance): bool {.impl: "clientinstance_isReadyToRender".} =
  self.minecraftGame.unk1be

proc onDimensionChanged(self: ClientInstance) {.impl: "clientinstance_onDimensionChanged".} =
  self.minecraftGame.onDimensionChanged()

proc onGameEventNotification(self: ClientInstance, uiGameEventNotification: UiGameEventNotification) {.impl: "clientinstance_onGameEventNotification".} =
  self.minecraftGame.onGameEventNotification(uiGameEventNotification)

proc stopDestroying(self: ClientInstance) {.impl: "clientinstance_stopDestroying".} =
  if self.localPlayer != nil and self.serverData != nil:
    self.localPlayer.stopDestroying()
    self.serverData.getGameMode().stopDestroyBlock(self.localPlayer)

proc onClientCreatedLevel(self: ClientInstance, level: Level, localPlayer: LocalPlayer) {.impl: "clientinstance_onClientCreatedLevel".} =
  self.localPlayer = localPlayer
  localPlayer.resetPos(false)
  self.minecraftGame.onClientCreatedLevel(level, localPlayer)

proc getClientRandomId(self: ClientInstance): int64 {.impl: "clientinstance_getClientRandomId".} =
  self.minecraftGame.getClientRandomId()

proc getUserAuthentication(self: ClientInstance): ptr UserAuthentication {.impl: "clientinstance_getUserAuthentication".} =
  self.minecraftGame.getUserAuthentication()

proc isARClient(self: ClientInstance): bool {.impl: "clientinstance_isARClient".} =
  self.holoInput.isARMode()

proc isARVRClient(self: ClientInstance): bool {.impl: "clientinstance_isARVRClient".} =
  if self.holoInput.isVRMode():
    return true
  self.holoInput.isARMode()

proc useController(self: ClientInstance): bool {.impl: "clientinstance_useController".} =
  self.minecraftGame.useController()

proc useTouchscreen(self: ClientInstance): bool {.impl: "clientinstance_useTouchscreen".} =
  self.minecraftGame.useTouchscreen()

proc getMouseGrabbed(self: ClientInstance): bool {.impl: "clientinstance_getMouseGrabbed".} =
  self.minecraftGame.getMouseGrabbed()

proc currentInputModeIsGamePadOrMotionController(self: ClientInstance): bool {.impl: "clientinstance_currentInputModeIsGamePadOrMotionController".} =
  self.minecraftGame.currentInputModeIsGamePadOrMotionController()

proc getForceMonoscopic(self: ClientInstance): int32 {.impl: "clientinstance_getForceMonoscopic".} =
  self.minecraftGame.getForceMonoscopic()

proc allowPicking(self: ClientInstance): bool {.impl: "clientinstance_allowPicking".} =
  self.minecraftGame.allowPicking()

proc isShowingMenu(self: ClientInstance): bool {.impl: "clientinstance_isShowingMenu".} =
  self.minecraftGame.isShowingMenu()

proc isScreenReplaceable(self: ClientInstance): bool {.impl: "clientinstance_isScreenReplaceable".} =
  self.minecraftGame.isScreenReplaceable()

proc isInBedScreen(self: ClientInstance): bool {.impl: "clientinstance_isInBedScreen".} =
  self.minecraftGame.isInBedScreen()

proc isKeyboardEnabled(self: ClientInstance): bool {.impl: "clientinstance_isKeyboardEnabled".} =
  self.minecraftGame.keyboardManager.isKeyboardEnabled()

proc isVRTransitioning(self: ClientInstance): bool {.impl: "clientinstance_isVRTransitioning".} =
  self.unk40 < 1'f32 and not (0'f32 >= self.unk40)

proc isInGame(self: ClientInstance): bool {.impl: "clientinstance_isInGame".} =
  self.minecraftGame.isInGame()

proc getDisplayPosition(self: ClientInstance): bool {.impl: "clientinstance_getDisplayPosition".} =
  self.displayPosition

proc setDisplayPosition(self: ClientInstance, value: bool) {.impl: "clientinstance_setDisplayPosition".} =
  self.displayPosition = value

proc readyForShutdown(self: ClientInstance): bool {.impl: "clientinstance_readyForShutdown".} =
  (uint32(self.unk10) or 2'u32) == 2'u32

proc isPrimaryClient(self: ClientInstance): bool {.impl: "clientinstance_isPrimaryClient".} =
  self.minecraftGame.getPrimaryClientInstance() == self

proc isEduMode(self: ClientInstance): bool {.impl: "clientinstance_isEduMode".} =
  self.minecraftGame.isEduMode()

proc getServerDataConst(self: ClientInstance): Minecraft {.impl: "clientinstance_getServerDataConst".} =
  self.serverData

proc getLevelConst(self: ClientInstance): Level {.impl: "clientinstance_getLevelConst".} =
  self.serverData.getLevel()

proc getOptions(self: ClientInstance): Options {.impl: "clientinstance_getOptions".} =
  self.minecraftGame.getOptions()

proc getHolosceneRenderer(self: ClientInstance): HolosceneRenderer {.impl: "clientinstance_getHolosceneRenderer".} =
  self.minecraftGame.getHolosceneRenderer()

proc getToastManager(self: ClientInstance): ptr ToastManager {.impl: "clientinstance_getToastManager".} =
  self.minecraftGame.getToastManager()

proc getScreenConst(self: ClientInstance): AbstractScreen {.impl: "clientinstance_getScreenConst".} =
  self.minecraftGame.getScreen()

proc getScreenStack(self: ClientInstance): ptr ScreenStack {.impl: "clientinstance_getScreenStack".} =
  self.minecraftGame.getScreenStack()

proc getScreenNames(self: ClientInstance): seq[string] {.impl: "clientinstance_getScreenNames".} =
  self.minecraftGame.getScreenNames()

proc getScreenWidth(self: ClientInstance): int32 {.impl: "clientinstance_getScreenWidth".} =
  self.minecraftGame.getScreenWidth()

proc getScreenHeight(self: ClientInstance): int32 {.impl: "clientinstance_getScreenHeight".} =
  self.minecraftGame.getScreenHeight()

proc setUISizeAndScale(self: ClientInstance, a0: int32, a1: int32, a2: float32) {.impl: "clientinstance_setUISizeAndScale".} =
  self.minecraftGame.setUISizeAndScale(a0, a1, a2)

proc forEachScreen(self: ClientInstance, a0: proc (a0: AbstractScreen): bool {.closure, raises: [].}, a1: bool) {.impl: "clientinstance_forEachScreen".} =
  self.minecraftGame.getScreenStack()[].forEachScreen(a0, a1)

proc getVoiceSystem(self: ClientInstance): VoiceSystem {.impl: "clientinstance_getVoiceSystem".} =
  self.voiceSystem

proc setVoiceSystem(self: ClientInstance, voiceSystem: VoiceSystem) {.impl: "clientinstance_setVoiceSystem".} =
  self.voiceSystem = voiceSystem

proc setHoloInput(self: ClientInstance, holographicPlatform: HolographicPlatform) {.impl: "clientinstance_setHoloInput".} =
  self.holoInput = holographicPlatform
  self.minecraftGame.getOptions().vrMode = self.holoInput.isVRMode()

proc setDisableInput(self: ClientInstance, a0: bool) {.impl: "clientinstance_setDisableInput".} =
  self.minecraftGame.setDisableInput(a0)

proc grabMouse(self: ClientInstance) {.impl: "clientinstance_grabMouse".} =
  self.minecraftGame.grabMouse()

proc releaseMouse(self: ClientInstance) {.impl: "clientinstance_releaseMouse".} =
  self.minecraftGame.releaseMouse()

proc setLastPointerLocation(self: ClientInstance, a0: float32, a1: float32, a2: float32) {.impl: "clientinstance_setLastPointerLocation".} =
  self.lastPointerLocation.x = a0
  self.lastPointerLocation.y = a1
  self.lastPointerLocation.z = a2

proc getLastPointerLocation(self: ClientInstance): Vec3 {.impl: "clientinstance_getLastPointerLocation".} =
  self.lastPointerLocation

proc adjustGazeCursorByMouse(self: ClientInstance, a0: float32, a1: float32) {.impl: "clientinstance_adjustGazeCursorByMouse".} =
  let aspect = float32(self.minecraftGame.getScreenWidth()) / float32(self.minecraftGame.getScreenHeight())
  let sensitivity = self.minecraftGame.getOptions().getVRMouseUISensitivity()
  let holo = self.holoInput
  let movedX = (a0 * 4'f32) * sensitivity + holo.gazeCursor.x
  let movedY = holo.gazeCursor.y - (aspect * sensitivity) * (4'f32 * a1)
  let margin = 2'f32 / float32(self.minecraftGame.getScreenHeight())
  let upper = 1'f32 - margin
  let lower = margin + -1'f32
  var x = if movedX > lower: movedX else: lower
  if upper < movedX:
    x = upper
  holo.gazeCursor.x = x
  var y = if lower > movedY: lower else: movedY
  if upper < movedY:
    y = upper
  holo.gazeCursor.y = y
  let m = self.holoInput.getTransform(TransformSpace(6), TransformSpace(5), TransformSpace(0)).m
  let screenX = (m[0] * x + m[12]) + m[4] * y
  let screenY = (m[1] * x + m[13]) + m[5] * y
  let pixelX = lowWord(screenX * GuiData.getGuiScale())
  let pixelY = lowWord(screenY * GuiData.getGuiScale())
  let data = PointerLocationEventData(unk0: int32(ord(self.minecraftGame.getCurrentInputMode())), x: pixelX, y: pixelY)
  discard ClientInputCallbacks.handlePointerLocation(self, data, FocusImpact(0))
  self.minecraftGame.getGameRenderer().unk274 = true
  self.minecraftGame.getGameRenderer().unk108 = x
  self.minecraftGame.getGameRenderer().unk10c = y
  if int32(self.minecraftGame.getInput().getHoloUIInputMode()) != 3:
    self.minecraftGame.getInput().updateHoloUIInputMode(HoloUIInputMode(3), false)

proc currentScreenShouldStealMouse(self: ClientInstance): bool {.impl: "clientinstance_currentScreenShouldStealMouse".} =
  if (not self.minecraftGame.getScreen().shouldStealMouse() and not self.holoInput.wantsToStealMouse()) or self.holoInput.neverStealMouse():
    return self.minecraftGame.currentScreenShouldStealMouse()
  true

proc getInProgressBAI(self: ClientInstance): ref BuildActionIntention {.impl: "clientinstance_getInProgressBAI".} =
  self.inProgressBAI

proc clearInProgressBAI(self: ClientInstance) {.impl: "clientinstance_clearInProgressBAI".} =
  self.inProgressBAI = nil

proc resetBai(self: ClientInstance, a0: int32) {.impl: "clientinstance_resetBai".} =
  self.inProgressBAI = nil
  self.inProgressBAI = (ref BuildActionIntention)(kind: a0)

proc tickBuildAction(self: ClientInstance) {.impl: "clientinstance_tickBuildAction".} =
  let player = self.localPlayer
  if player != nil and player.isSleeping():
    return
  let timer = self.serverData.getTimer()
  var handled = false
  if self.minecraftGame.getInput().allowInteract():
    if self.inProgressBAI != nil:
      if player != nil:
        player.registerFramewiseActionOrStop()
      let kind = self.inProgressBAI.kind
      if (kind and 8) != 0 or (kind and 3) == 0:
        discard ClientInputCallbacks.handleBuildAction(self, self.inProgressBAI[])
        handled = true
  let level = self.serverData.getLevel()
  let gameMode = self.serverData.getGameMode()
  if player != nil and level != nil and gameMode != nil:
    var destroying = false
    var building = false
    var noBlockHit = false
    if self.inProgressBAI != nil:
      let kind = self.inProgressBAI.kind
      destroying = (kind and 6) != 0
      building = (kind and 0x21) != 0
      noBlockHit = int32(level.getHitResult().kind) != 0
    let item = player.getSupplies().getSelectedItem()[]
    var toDestroy = noBlockHit
    if not noBlockHit:
      var swingFirst = destroying
      if not swingFirst and building and item.valid and item.item != nil and not item.isNull() and
          int32(item.getUseAnimation()) != 1:
        swingFirst = int32(item.getUseAnimation()) != 2
      if swingFirst:
        if self.minecraftGame.useController():
          player.swing()
        toDestroy = true
    if toDestroy and destroying:
      if int32(level.getHitResult().kind) == 0 and not level.getHitResult().indirectHit:
        var destroyed = false
        let pos = level.getHitResult().blockPos
        if not gameMode.continueDestroyBlock(player, pos, level.getHitResult().face, destroyed):
          self.inProgressBAI = nil
          gameMode.stopDestroyBlock(player)
          player.stopDestroying()
        else:
          if self.unk38 < timer[].getTicks():
            player.crackBlock(level.getHitResult().blockPos, level.getHitResult().face)
          player.startDestroying()
          if destroyed:
            ClientInputCallbacks.vibrate(self, 0x18)
      else:
        gameMode.stopDestroyBlock(player)
        player.stopDestroying()
    elif player.destroying:
      player.stopDestroying()
      gameMode.stopDestroyBlock(player)
    elif int32(level.getHitResult().kind) != 0 or not building or level.getHitResult().indirectHit or handled:
      gameMode.stopBuildBlock(player)
    else:
      let pos = level.getHitResult().blockPos
      gameMode.continueBuildBlock(player, pos, level.getHitResult().face)
  self.unk38 = timer[].getTicks()

proc newDictationDataAvailable(self: ClientInstance): bool {.impl: "clientinstance_newDictationDataAvailable".} =
  self.unk58

proc clearDictationDataAvailable(self: ClientInstance) {.impl: "clientinstance_clearDictationDataAvailable".} =
  self.unk58 = false

proc getDictationText(self: ClientInstance): string {.impl: "clientinstance_getDictationText".} =
  self.dictationText

proc getSoundEngine(self: ClientInstance): SoundEngine {.impl: "clientinstance_getSoundEngine".} =
  self.minecraftGame.getSoundEngine()

proc play(self: ClientInstance, a0: string, vec3: Vec3, a2: float32, a3: float32) {.impl: "clientinstance_play".} =
  self.minecraftGame.play(a0, vec3, a2, a3)

proc playUI(self: ClientInstance, a0: string, a1: float32, a2: float32) {.impl: "clientinstance_playUI".} =
  self.minecraftGame.playUI(a0, a1, a2)

proc muteAudio(self: ClientInstance) {.impl: "clientinstance_muteAudio".} =
  self.minecraftGame.muteAudio()

proc unMuteAudio(self: ClientInstance) {.impl: "clientinstance_unMuteAudio".} =
  self.minecraftGame.unMuteAudio()

proc onPlayerLoaded(self: ClientInstance, player: Player) {.impl: "clientinstance_onPlayerLoaded".} =
  self.minecraftGame.onPlayerLoaded(player)

proc initializeTrialWorld(self: ClientInstance, player: Player) {.impl: "clientinstance_initializeTrialWorld".} =
  self.minecraftGame.initializeTrialWorld(player)

proc setClientGameMode(self: ClientInstance, gameType: GameType) {.impl: "clientinstance_setClientGameMode".} =
  self.minecraftGame.setClientGameMode(gameType)

proc checkForPiracy(self: ClientInstance) {.impl: "clientinstance_checkForPiracy".} =
  self.minecraftGame.checkForPiracy()

proc requestScreenshot(self: ClientInstance, screenshotOptions: ScreenshotOptions) {.impl: "clientinstance_requestScreenshot".} =
  self.minecraftGame.requestScreenshot(screenshotOptions)

proc getDevConsoleLogger(self: ClientInstance): ptr DevConsoleLogger {.impl: "clientinstance_getDevConsoleLogger".} =
  self.minecraftGame.getDevConsoleLogger()
