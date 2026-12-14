import api
import std/strutils
import gamemath
import core/resource/resourcelocation
import core/resource/coreresourceutil
import core/resource/builtinpack
import core/resource/skinpixels
import game/achievements/progress

type
  ProfilerScopeTimer = object
    parent: ptr ProfilerScopeTimer
    time: float64
    frameTime: float64
    scope: int32

proc beginScope(timer: var ProfilerScopeTimer, scope: int32) =
  timer.scope = scope
  timer.parent = cast[ptr ProfilerScopeTimer](MinecraftGame.profilerScopeTop)
  MinecraftGame.profilerScopeTop = addr timer
  let now = getTimeS()
  timer.time = -now
  if timer.parent != nil:
    timer.parent.time = now + timer.parent.time
  timer.frameTime = timer.time

proc endScope(timer: var ProfilerScopeTimer) =
  let now = getTimeS()
  timer.time = now + timer.time
  timer.frameTime = now + timer.frameTime
  if timer.parent != nil:
    timer.parent.time = timer.parent.time - now
  MinecraftGame.profilerScopeTop = timer.parent
  ProfilerLite.gProfilerLiteInstance.endScope(ProfilerLiteScope(timer.scope), timer.time, timer.frameTime)

proc nanosleepPort(sec: int32, nsec: int32) =
  if not nbSleepUsHook.isNil:
    nbSleepUsHook(sec *% 1000000 +% nsec div 1000)

func guiScaleLadder(v: int32): uint8 =
  if v <= 1:
    return 0
  if v >= 8:
    return 7
  uint8(v - 1)

proc construct(self: MinecraftGame, a0: int32, a1: pointer) {.impl: "minecraftgame_construct".} =
  let self {.cursor.} = self
  construct(App(self), a0, a1)
  self.app = MinecraftGameApp(game: self)
  self.keyboardManager = newMinecraftKeyboardManager()
  self.levelListener = LevelListener()
  self.resourcePackListener = MinecraftGameResourcePackListener(game: self)

  self.resourcePackListener.onActiveResourcePacksChanged = proc (manager: ResourcePackManager) {.closure, raises: [].} =
    MinecraftGame_onActiveResourcePacksChanged(self, manager)
  self.resourcePackListener.onVanillaPackDownloadComplete = proc () {.closure, raises: [].} =
    MinecraftGame_onVanillaPackDownloadComplete(self)
  self.resourcePackListener.onLanguageSubpacksChanged = proc () {.closure, raises: [].} =
    MinecraftGame_onLanguageSubpacksChanged(self)
  self.unk28 = 1024
  self.unk6a = false
  self.unk6b = false
  self.unk74 = 0
  self.unk78 = 0
  self.levelRenderer = nil
  self.unk38 = nil
  self.holosceneRenderer = nil
  self.gameRenderer = nil
  self.textures = nil
  self.externalServer = nil
  self.runeFont = nil
  self.font = nil
  self.smoothFont = nil
  self.unicodeFont = nil
  self.screenStack = nil
  self.uiMeasureStrategy = nil
  self.unk7c = 1'f32
  self.unk80 = 0
  self.unk84 = 0
  self.unk90 = 0
  self.unk94 = 0
  self.unk98 = 1'f32
  self.unk9c = 0
  self.unka0 = 0
  self.clientInstances = @[]
  self.unka4 = nil
  self.input = nil
  self.unkb4 = nil
  self.uiDefRepo = nil
  self.guiData = nil
  self.soundEngine = nil
  self.filePathManager = nil
  self.mobEffectsLayout = nil
  self.musicManager = nil
  self.oculusPlatformMessagePump = nil
  self.userAuthentication = nil
  self.skinRepository = nil
  self.downloadMonitor = nil
  self.contentCatalogService = nil
  self.offerRepository = nil
  self.thirdPartyServerRepository = nil
  self.storeCatalog = nil
  self.worldTemplateManager = nil
  self.resourcePackRepository = nil
  self.geometryGroup = nil
  self.devConsoleLogger = nil
  self.userManager = nil
  self.skinGeometryGroup = nil
  self.unk114 = 0
  self.multiplayer = nil
  self.treatmentService = nil
  self.unk118 = 0
  self.unk124 = 0
  self.entitlementManager = nil
  self.unk12c = 0
  self.levelArchiver = nil
  self.terrainAtlas = nil
  self.itemAtlas = nil
  self.realms = nil
  self.screenChooser = nil
  self.api = nil
  self.activeDirectoryIdentity = nil
  self.automationClient = nil
  self.unk15c = 0
  self.dpadScale = nil
  self.unk164 = 0
  self.unk160 = 0
  self.unk168 = 0
  self.unk188 = false
  self.unk190 = 0
  self.eventing = nil
  self.levelLoader = nil
  self.toastManager = nil
  self.packManifestFactory = nil
  self.contentManager = nil
  self.lastFrameTime = 0
  self.unk1be = false
  self.unk1bc = false
  self.unk1bd = false
  self.unk1c0 = @[]
  self.unk1f4 = 0
  self.unk1f0 = 0
  self.unk1fc = 0
  self.unk1f8 = 0
  self.unk204 = 0
  self.unk200 = 0
  self.resourceLoadManager = nil
  if MceRendererSettings.instance == nil:
    let settings = new(MceRendererSettings)
    construct(settings[])
    MceRendererSettings.instance = settings
  let pathManager = create(FilePathManager)
  construct(pathManager[], AppPlatform.singleton().getCurrentStoragePath() & "/", false)
  let oldPathManager = self.filePathManager
  self.filePathManager = pathManager
  if oldPathManager != nil:
    destruct(oldPathManager[])
    dealloc(oldPathManager)
  AppPlatform.singleton().setStorageDirectoryChanged(proc (path: string) {.closure, raises: [].} =
    self.filePathManager[].setRootPath(path)
    if self.resourcePackRepository != nil:
      self.resourcePackRepository.reloadUserPacks(proc (pack: ResourcePack) {.closure, raises: [].} =
        if self.resourcePackManager != nil:
          self.resourcePackManager.removePack(pack)))
  ProfilerLite.gProfilerLiteInstance.init(AppPlatform.singleton().getUserdataPath() & "minecraftpe")
  self.initMinecraftGame()

proc updateMouseGrab(self: MinecraftGame, screen: AbstractScreen) =
  let client = self.clientInstances[0]
  if (not screen.shouldStealMouse() and not client.getHoloInput().wantsToStealMouse()) or
      client.getHoloInput().neverStealMouse():
    if self.mouseGrabbed:
      if client.getLocalPlayer() != nil:
        client.getLocalPlayer().clearMovementState()
      self.mouseGrabbed = false
      AppPlatform.singleton().showMousePointer()
  elif not self.mouseGrabbed:
    self.mouseGrabbed = true
    AppPlatform.singleton().hideMousePointer()

proc sendLastPointerLocation(self: MinecraftGame, screen: AbstractScreen) =
  let client = self.clientInstances[0]
  var send = int32(self.input.getCurrentInputMode()) == 1
  if not send:
    if client.getHoloInput().holographicMode() != 0:
      if uint32(int32(self.input.getCurrentInputMode())) - 3'u32 <= 1'u32:
        send = int32(self.input.getHoloUIInputMode()) == 2
  if send:
    let location = client.getLastPointerLocation()
    let x = ftoi(location.x)
    let y = ftoi(location.y)
    let data = PointerLocationEventData(unk0: int32(self.input.getCurrentInputMode()), x: cast[int16](uint16(x and 0xffff)), y: cast[int16](uint16(y and 0xffff)), flag: true)
    discard screen.handlePointerLocation(data, FocusImpact(0))

proc onPrePushScreen(self: MinecraftGame, screen: AbstractScreen) =
  if self.clientInstances[0].isHoloRealityMode():
    if not self.screenStack[].getScreen().isShowingMenu():
      self.gameRenderer.recenterHoloUI()
  if screen != nil:
    for client in self.clientInstances:
      if client.getServerData().getGameMode() != nil:
        client.stopDestroying()

proc onPushScreen(self: MinecraftGame, screen: AbstractScreen) =
  let client = self.clientInstances[0]
  self.input.resetPlayerMovement()
  let width = ftoi(float32(client.getUIWidth()) * GuiData.getInvGuiScale())
  let height = ftoi(float32(client.getUIHeight()) * GuiData.getInvGuiScale())
  screen.init(width, height)
  let mode = self.input.getCurrentInputMode()
  var holoMode = HoloUIInputMode(1)
  if client.getHoloInput().holographicMode() != 0:
    holoMode = self.input.getHoloUIInputMode()
  screen.handleInputModeChanged(mode)
  screen.handleHoloInputModeChanged(holoMode)
  screen.onFocusGained()
  self.input.clearInputDeviceQueues()
  self.sendLastPointerLocation(screen)
  let level = client.getLevel()
  let input = self.input
  input.pushInputMapping(not screen.isShowingMenu() and level != nil)
  self.updateMouseGrab(screen)
  if level != nil:
    client.getLevel().saveGameData()
  if screen.getSendEvents():
    let props = screen.getEventProperties()
    self.eventing.fireEventScreenChanged(screen.getScreenName(), props)

proc onPopScreen(self: MinecraftGame, screen: AbstractScreen, visible: bool) =
  let client = self.clientInstances[0]
  let level = client.getLevel()
  let input = self.input
  input.popInputMapping(not screen.isShowingMenu() and level != nil)
  if visible:
    self.updateMouseGrab(screen)
    let width = ftoi(float32(client.getUIWidth()) * GuiData.getInvGuiScale())
    let height = ftoi(float32(client.getUIHeight()) * GuiData.getInvGuiScale())
    screen.setSize(width, height)
    if client.getHoloInput().holographicMode() != 0:
      self.input.updateHoloUIInputMode(self.input.getHoloUIInputMode(), true)
    screen.handleInputModeChanged(self.input.getCurrentInputMode())
    screen.onFocusGained()
    self.sendLastPointerLocation(screen)
    if screen.getSendEvents():
      let props = screen.getEventProperties()
      self.eventing.fireEventScreenChanged(screen.getScreenName(), props)
  if level != nil:
    client.getLevel().saveGameData()

proc initMinecraftGame(self: MinecraftGame) {.impl: "minecraftgame_initMinecraftGame".} =
  let self {.cursor.} = self
  self.api = MinecraftApiApi(name: AppPlatform.singleton().getApiEnvironmentPath(),
    playerInterface: MinecraftApiPlayerInterface(), networkInterface: MinecraftApiNetworkInterface())
  discard threadAtomicXchg8(addr self.unk248, 0)
  let oldLevelRenderer = self.levelRenderer
  self.levelRenderer = nil
  if oldLevelRenderer != nil:
    oldLevelRenderer.destruct()
  self.screenWidth = 1
  self.screenHeight = 1
  self.guiScaleIndex = 0
  self.unk69 = false

  self.unk78 = 0
  self.unk74 = 0
  self.unk94 = 0
  self.unk90 = 0
  self.eduMode = false
  self.launchedFromOculusApp = false
  self.generateDocumentation = false
  self.unk154 = false
  let calc = new(PixelCalc)
  construct(calc[], 1'f32)
  self.dpadScale = calc
  self.unk16c = 0
  self.unk170 = 0
  self.unk180 = -1
  self.unk184 = -1
  self.unk198 = false
  self.unk199 = false
  self.unk1ac = false
  let stack = create(ScreenStack)
  let oldStack = self.screenStack
  self.screenStack = stack
  if oldStack != nil:
    destruct(oldStack[])
    dealloc(oldStack)
  self.screenStack[].setPrePushScreenCallback(proc (screen: AbstractScreen) {.closure, raises: [].} =
    self.onPrePushScreen(screen))
  self.screenStack[].setPushScreenCallback(proc (screen: AbstractScreen) {.closure, raises: [].} =
    self.onPushScreen(screen))
  self.screenStack[].setPopCallback(proc (screen: AbstractScreen, visible: bool) {.closure, raises: [].} =
    self.onPopScreen(screen, visible))

template release(member: untyped) =
  if member != nil:
    reset(member[])
    dealloc(member)
    member = nil

template destroy(member: untyped) =
  if member != nil:
    destruct(member[])
    reset(member[])
    dealloc(member)
    member = nil

template destroyFirst(member: untyped) =
  let taken = member
  member = nil
  if taken != nil:
    destruct(taken[])
    reset(taken[])
    dealloc(taken)

template destructFirst(member: untyped) =
  let taken = member
  member = nil
  if taken != nil:
    taken.destruct()

proc destruct(self: MinecraftGame) {.impl: "minecraftgame_destruct".} =
  DevConsoleLogger.terminate()
  GlobalResourcesCrashRecovery.deleteResourceLoadLock()
  AppPlatform.singleton().unregisterUriListener(self.unk38)

  AppPlatform.singleton().unregisterUriListener(self.getAutomationClient())
  self.options.unregisterObserver(cast[pointer](self))
  self.options.unregisterLocks(cast[pointer](self))
  if self.unkb4 != nil:
    self.options.unregisterObserver(cast[pointer](self.unkb4))
  EntityRenderDispatcher.destroyInstance()
  destroyFirst(self.screenStack)
  destructFirst(self.holosceneRenderer)
  self.multiplayer = nil
  destructFirst(self.levelRenderer)
  for client in self.clientInstances:
    client.shutdown()
  if self.userAuthentication != nil:

    self.options.unregisterObserver(cast[pointer](self.userAuthentication))
  release(self.userAuthentication)
  self.realms = nil
  if self.unka4 != nil:
    let server = self.unka4
    self.unka4 = nil
    destruct(server[])
  release(self.levelLoader)
  destroyFirst(self.contentManager)
  destroyFirst(self.toastManager)
  destructFirst(self.guiData)
  destructFirst(self.font)
  destructFirst(self.gameRenderer)
  destructFirst(self.textures)
  self.terrainAtlas = nil
  MceShaderGroup.destroyInstance()
  MceRenderMaterialGroup.common.terminate()
  MceRenderMaterialGroup.switchable.terminate()
  MinecraftGame.teardownRenderer()
  MceRendererSettings.instance = nil
  destructFirst(self.api)
  self.resourcePackManager = nil
  destructFirst(self.resourcePackRepository)
  destroyFirst(self.resourceLoadManager)
  release(self.worldTemplateManager)
  destructFirst(self.eventing)
  destructFirst(self.soundEngine)
  self.userManager = nil
  DebugLog.closeLog()
  ProfilerLite.gProfilerLiteInstance.shutdown()

  self.downloadProgress.clear()
  self.downloadingPacks.clear()
  self.resourcePacksInfoData = default(ResourcePacksInfoData)
  self.unk1e8 = ""
  self.unk1c0 = @[]
  self.unk1b0 = ""
  release(self.packManifestFactory)
  self.unk18c = ""
  self.processRegistrationKey = ""
  self.unk174 = ""
  self.dpadScale = nil
  if self.automationClient != nil:
    self.automationClient.destruct()
  self.automationClient = nil
  release(self.activeDirectoryIdentity)
  if self.screenChooser != nil:
    self.screenChooser.destruct()
  self.screenChooser = nil
  self.itemAtlas = nil
  destroy(self.levelArchiver)
  release(self.entitlementManager)
  self.treatmentService = nil
  if self.skinGeometryGroup != nil:
    self.skinGeometryGroup.destruct()
  self.skinGeometryGroup = nil
  if self.geometryGroup != nil:
    self.geometryGroup.destruct()
  self.geometryGroup = nil
  release(self.devConsoleLogger)
  destroy(self.thirdPartyServerRepository)
  release(self.storeCatalog)
  release(self.contentCatalogService)
  self.offerRepository = nil
  if self.skinRepository != nil:
    self.skinRepository.destruct()
  self.skinRepository = nil
  destroy(self.downloadMonitor)
  self.oculusPlatformMessagePump = nil
  release(self.mobEffectsLayout)
  release(self.musicManager)
  destroy(self.filePathManager)
  if self.uiDefRepo != nil:
    let defs = cast[ptr UIDefRepository](self.uiDefRepo)
    reset(defs[])
    dealloc(defs)
    self.uiDefRepo = nil
  if self.input != nil:
    self.input.destruct()
  self.input = nil
  if self.unkb4 != nil:
    destruct(self.unkb4[])
  self.unkb4 = nil
  for client in self.clientInstances:
    if client != nil:
      client.destruct()
  self.clientInstances = @[]
  if self.uiMeasureStrategy != nil:
    self.uiMeasureStrategy.destruct()
  self.uiMeasureStrategy = nil
  if self.smoothFont != nil:
    self.smoothFont.destruct()
  self.smoothFont = nil
  if self.unicodeFont != nil:
    self.unicodeFont.destruct()
  self.unicodeFont = nil
  if self.runeFont != nil:
    self.runeFont.destruct()
  self.runeFont = nil
  release(self.externalServer)
  if self.unk38 != nil:
    self.unk38.destruct()
  self.unk38 = nil
  if self.keyboardManager != nil:
    self.keyboardManager.destruct()
  AppPlatformListener_destruct(self)

proc unregisterOnInitUriListeners(self: MinecraftGame) {.impl: "minecraftgame_unregisterOnInitUriListeners".} =
  AppPlatform.singleton().unregisterUriListener(self.unk38)

  AppPlatform.singleton().unregisterUriListener(self.getAutomationClient())

proc getOptions(self: MinecraftGame): Options {.impl: "minecraftgame_getOptions".} =
  self.options

proc resetGlobalConstantBuffers() =
  let buffers = MceGlobalConstantBuffers.instance
  MceGlobalConstantBuffers.instance = nil
  if buffers != nil:
    MceConstantBufferConstantsBase_destruct(buffers.textConstants)
    MceConstantBufferConstantsBase_destruct(buffers.flipbookTextureConstants)
    MceConstantBufferConstantsBase_destruct(buffers.weatherConstants)
    MceConstantBufferConstantsBase_destruct(buffers.shaderConstants)
    MceConstantBufferConstantsBase_destruct(buffers.entityConstants)
    MceConstantBufferConstantsBase_destruct(buffers.perFrameConstants)
    MceConstantBufferConstantsBase_destruct(buffers.worldConstantsHolographic)
    MceConstantBufferConstantsBase_destruct(buffers.worldConstants)
    MceConstantBufferConstantsBase_destruct(buffers.renderChunkConstants)

proc teardownRenderer(T: typedesc[MinecraftGame]) {.impl: "minecraftgame_teardownRenderer".} =
  resetGlobalConstantBuffers()
  if MceGlobalConstantBufferManager.instance != nil:
    destruct(MceGlobalConstantBufferManager.instance[])
  MceGlobalConstantBufferManager.instance = nil
  if MceConstantBufferMetaDataManager.instance != nil:
    destruct(MceConstantBufferMetaDataManager.instance[])
  MceConstantBufferMetaDataManager.instance = nil
  if MceRenderDevice.instance != nil:
    destruct(MceRenderDevice.instance[])
  MceRenderDevice.instance = nil

proc loadLastGlobalResourcePacksFromFile(self: MinecraftGame) {.impl: "minecraftgame_loadLastGlobalResourcePacksFromFile".} =
  self.resourcePackManager.setStack(self.deserializeGlobalResourcePacks(), ResourcePackStackType(3), true)

proc readPackStackFile(path: string, repository: ResourcePackRepository): ResourcePackStack =
  ResourcePackStack.deserialize(openTextInput(path, 0x18), repository)

proc writePackStackFile(stack: ResourcePackStack, path: string) =
  stack.serialize(openTextOutput(path))

proc deserializeGlobalResourcePacks(self: MinecraftGame): ResourcePackStack {.impl: "minecraftgame_deserializeGlobalResourcePacks".} =
  readPackStackFile(self.getGlobalResourcePacksPath(), self.resourcePackRepository)

proc getResourcePackManager(self: MinecraftGame): ResourcePackManager {.impl: "minecraftgame_getResourcePackManager".} =
  self.resourcePackManager

proc getGlobalResourcePacksPath(self: MinecraftGame): string {.impl: "minecraftgame_getGlobalResourcePacksPath".} =
  ResourceLocation(path: MinecraftGame.RESOURCE_PACKS_SAVE_FILENAME, fileSystem: ResourceFileSystem(3), unk8: "").getFullPath()

proc getResourcePackRepository(self: MinecraftGame): ResourcePackRepository {.impl: "minecraftgame_getResourcePackRepository".} =
  self.resourcePackRepository

proc getResourceLoadManager(self: MinecraftGame): ptr ResourceLoadManager {.impl: "minecraftgame_getResourceLoadManager".} =
  self.resourceLoadManager

proc registerUpsellScreen(self: MinecraftGame) {.impl: "minecraftgame_registerUpsellScreen".} =
  discard

proc getPrimaryClientInstance(self: MinecraftGame): ClientInstance {.impl: "minecraftgame_getPrimaryClientInstance".} =
  self.clientInstances[0]

proc handleShowUpsellScreen(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_handleShowUpsellScreen".} =
  discard

proc handleReloadUIDefinitions(self: MinecraftGame) {.impl: "minecraftgame_handleReloadUIDefinitions".} =
  var reports: seq[PackReport]
  cast[ptr UIDefRepository](self.uiDefRepo)[].loadDefsList(
    ResourceLocation(path: "ui/_ui_defs.json", fileSystem: ResourceFileSystem(0), unk8: ""),
    self.resourcePackManager.fullStack, reports)
  self.resourcePackManager.mergePackReports(reports)

proc processServerTransfer(self: MinecraftGame) {.impl: "minecraftgame_processServerTransfer".} =
  if not self.unk188:
    return
  var current = SocialGameConnectionInfo(connectionType: -1)
  if self.clientInstances[0].getLevel() != nil:
    current = cast[ptr SocialGameConnectionInfo](self.clientInstances[0].getServerData().getNetworkHandler().getConnectionInfo())[]
    self.leaveGame(false)
  if not current.thirdParty.isValid() or not current.thirdParty.isEligible(self.unk18c):
    let found = self.thirdPartyServerRepository[].findThirdPartyInfo(self.unk18c)
    let client = self.clientInstances[0]
    let target = SocialGameConnectionInfo(connectionType: -1, hostIp: self.unk18c, port: int32(self.unk190), unkc: "",
      thirdParty: found)
    client.startExternalNetworkWorld(target, "transferServer", found.xblRequired)
  else:
    let client = self.clientInstances[0]
    let target = SocialGameConnectionInfo(connectionType: -1, hostIp: self.unk18c, port: int32(self.unk190), unkc: "",
      thirdParty: current.thirdParty)
    client.startExternalNetworkWorld(target, "transferServer", false)
  self.unk18c = ""
  self.unk190 = 0
  self.unk188 = false

proc leaveGame(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_leaveGame".} =
  discard threadAtomicXchg8(addr self.unk248, 0)
  destructFirst(self.levelRenderer)
  self.gameRenderer.setLevel(nil, nil)
  for client in self.clientInstances:
    client.leaveGame(a0)

  if self.resourcePackRepository != nil:
    self.resourcePackRepository.removePacksLoadedFromCache(true)
    self.resourcePackRepository.removePacksLoadedFromWorld(true)
  if self.resourcePackManager != nil and self.unk1bd:
    self.resourcePackManager.clearStack(ResourcePackStackType(1), false)
    self.resourcePackManager.clearStack(ResourcePackStackType(2), true)

  let server = self.unka4
  self.unka4 = nil
  if server != nil:
    destruct(server[])
  if self.unkb4 != nil:
    self.options.unregisterObserver(cast[pointer](self.unkb4))
    let proxy = self.unkb4
    self.unkb4 = nil
    destruct(proxy[])

proc getThirdPartyServerRepository(self: MinecraftGame): ptr ThirdPartyServerRepository {.impl: "minecraftgame_getThirdPartyServerRepository".} =
  self.thirdPartyServerRepository

proc setServerToTransfer(self: MinecraftGame, a0: string, a1: int16) {.impl: "minecraftgame_setServerToTransfer".} =
  if not self.unk188:
    self.unk188 = true
    self.unk18c = a0
    self.unk190 = a1

proc shouldUseLastPointerLocationOnFocusChange(self: MinecraftGame): bool {.impl: "minecraftgame_shouldUseLastPointerLocationOnFocusChange".} =
  let mode = int32(self.input.getCurrentInputMode())
  if mode == 1:
    return true
  if self.clientInstances[0].holoInput.holographicMode() != 0 and uint32(mode) - 3'u32 < 2'u32:
    return int32(self.input.getHoloUIInputMode()) == 2
  false

proc getInput(self: MinecraftGame): MinecraftInputHandler {.impl: "minecraftgame_getInput".} =
  self.input

proc currentInputModeIsGamePadOrMotionController(self: MinecraftGame): bool {.impl: "minecraftgame_currentInputModeIsGamePadOrMotionController".} =
  uint32(int32(self.input.getCurrentInputMode())) - 3'u32 < 2'u32

proc vanillaBasePack(repository: ResourcePackRepository): ResourcePack =
  repository.unk20

proc readOrCreateClientId(path: string): uint64 =
  result = 0
  if McFile.exists(path):
    let size = McFile.getFileSize(path)
    var data: seq[uint8]
    if size > 0 and McFile.getFileData(path, 0'u64, uint64(size), data) > 0:
      var i = 0
      while i < data.len and data[i] in {uint8(ord(' ')), uint8(ord('\t')), uint8(ord('\n')), uint8(ord('\r'))}:
        inc i
      while i < data.len and data[i] >= uint8(ord('0')) and data[i] <= uint8(ord('9')):
        result = result * 10'u64 + uint64(data[i] - uint8(ord('0')))
        inc i
  if result == 0:
    var random: CryptoRandomRandom
    construct(random)
    random.fillType(addr result, 8'u32)
    let text = $result
    var bytes = newSeq[uint8](text.len)
    for i in 0 ..< text.len:
      bytes[i] = uint8(ord(text[i]))
    discard McFile.writeFileData(path, 0'u64, uint64(bytes.len), bytes, "w")

proc regenerateSelfSigned(self: MinecraftGame, name: string) =
  let hash = newCryptoHashHash(CryptoHashHashType(0))
  var id = self.clientRandomId
  hash.update(addr id, 8'u32)
  let device = AppPlatform.singleton().getDeviceId()
  hash.update(cstring(device), uint32(device.len))
  hash.update(cstring(name), uint32(name.len))
  let uuid = hash.getUUID()
  let now = systemClockNowNs() div 1000000000
  let publicKey = self.localKeys.getPublicKey()
  self.localCertificate = ExtendedCertificate.createIdentityCertificate(self.localKeys, now - 1, now + 0x1e13380, uuid, name, publicKey, nil)

proc init(self: MinecraftGame) {.impl: "minecraftgame_init".} =
  let self {.cursor.} = self
  let loadManager = create(ResourceLoadManager)
  let oldLoadManager = self.resourceLoadManager
  self.resourceLoadManager = loadManager
  if oldLoadManager != nil:
    destruct(oldLoadManager[])
    dealloc(oldLoadManager)

  var holo = AppPlatform.singleton().createHolographicPlatform(self.launchedFromOculusApp)
  Scheduler.singleton()[].setTargetFPS(uint32(holo.getWorkerFramerate()))
  let userdataPath = AppPlatform.singleton().getUserdataPath()
  let settingsPath = AppPlatform.singleton().getSettingsPath()
  discard McFile.createFolder(settingsPath)
  achievementsStart(settingsPath)

  self.eventing = newMinecraftEventing(nil, settingsPath)

  self.entitlementManager = create(EntitlementManager)
  let manifestFactory = create(PackManifestFactory)
  construct(manifestFactory[], self.eventing)
  let oldManifestFactory = self.packManifestFactory
  self.packManifestFactory = manifestFactory
  if oldManifestFactory != nil:
    dealloc(oldManifestFactory)
  self.filePathManager[].setPackagePath(AppPlatform.singleton().getPackagePath())
  self.filePathManager[].setDataUrl(AppPlatform.singleton().getDataUrl())
  self.filePathManager[].setTemporaryFilePath(AppPlatform.singleton().getTempPath() & "/")
  self.filePathManager[].setSettingsPath(settingsPath)
  Resource.registerLoader(ResourceFileSystem(1), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getPackagePath()))
  Resource.registerLoader(ResourceFileSystem(6), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getDataUrl()))
  Resource.registerLoader(ResourceFileSystem(7), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getUserDataPath()))
  Resource.registerLoader(ResourceFileSystem(3), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getSettingsPath()))
  Resource.registerLoader(ResourceFileSystem(4), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getExternalFilePath()))
  Resource.registerLoader(ResourceFileSystem(2), newAppResourceLoader(proc (): string {.closure, raises: [].} =
    ""))
  Resource.registerLoader(ResourceFileSystem(8), newScreenshotLoader(self))
  self.resourcePackRepository = newResourcePackRepository(self.eventing, self.packManifestFactory[], self.entitlementManager, self.filePathManager)
  var recovered = false
  GlobalResourcesCrashRecovery.createResourceLockOrResetGlobalResources(proc () {.closure, raises: [].} =
    recovered = true
    let stack = self.deserializeGlobalResourcePacks()
    if stack != nil:
      let packs = stack.getStack()
      let id = CryptoRandom.generateUUID()
      for i in 0 ..< packs.len:
        MinecraftEventing.fireGlobalResourcePackCrashRecovery(packs[i], id, int32(i)))

  let packManager = newResourcePackManager(proc (): string {.closure, raises: [].} =
    self.filePathManager[].getResourcePacksPath())
  self.resourcePackManager = packManager
  Resource.registerLoader(ResourceFileSystem(0), packManager)
  let baseStack = ResourcePackStack()
  baseStack.add(builtinResourcePack(), self.resourcePackRepository, false)
  baseStack.add(vanillaBasePack(self.resourcePackRepository), self.resourcePackRepository, false)
  self.resourcePackManager.setStack(baseStack, ResourcePackStackType(0), false)
  self.buildVanillaClientStack(false, holo.isVRMode())
  self.resourcePackManager.setStack(self.deserializeGlobalResourcePacks(), ResourcePackStackType(3), true)
  MinecraftGame.setupRenderer(holo)

  let vrMode = holo.isVRMode()
  let optionValues = newMinecraftOptionValue(self)
  self.options = newOptions(settingsPath, vrMode, optionValues, self.isEduMode())
  self.options.setPrimaryUserStatus(true)

  let logFolder = userdataPath & "minecraftpe"
  if not McFile.exists(logFolder):
    discard McFile.createFolder(logFolder)
  let flushImmediate = self.options.getDevLogFlushImmediate()
  let timestamp = self.options.getDevLogTimestamp()
  let trace = self.options.getDevLogTrace()
  let append = self.options.getDevLogAppend()
  let priorityFilter = self.options.getDevLogPriorityFilter()
  let areaFilter = self.options.getDevLogAreaFilter()
  DebugLog.createLog(logFolder, flushImmediate, timestamp, trace, append, uint32(priorityFilter), uint32(areaFilter))
  discard AppPlatform.singleton().getBuildPlatform()
  discard AppPlatform.singleton().getPlatformType()

  var guid: SoundSystemGUID
  holo.getSoundSystemOutputDevice(guid)
  self.soundEngine = newSoundEngine(self.options, guid, self.resourcePackManager, self.resourceLoadManager[])
  let logger = create(DevConsoleLogger)
  construct(logger[], self.filePathManager)
  let oldLogger = self.devConsoleLogger
  self.devConsoleLogger = logger
  if oldLogger != nil:
    dealloc(oldLogger)
  self.clientInstances.add newClientInstance(self, self.app, self.soundEngine, self.api, self.filePathManager, self.eventing)
  self.clientInstances[0].setHoloInput(holo)
  holo = self.clientInstances[0].getHoloInput()
  DebugLog.initializeLogExtensions()
  discard self.api.init(userdataPath, self.filePathManager[],
    proc (): int64 {.closure, raises: [].} = AppPlatform.singleton().getAvailableMemory(),
    proc (): int64 {.closure, raises: [].} = AppPlatform.singleton().getTotalMemory())
  self.api.discoverInstalledPlugins()
  self.api.loadSelectedPlugins()
  self.api.initializeLoadedPlugins()
  AppPlatform.singleton().calculateIfLowMemoryDevice()
  if self.options.getUseLocalServer():
    self.clientInstances[0].getServerData().getNetworkHandler().setDefaultGamePort(0)
    self.clientInstances[0].getServerData().getNetworkHandler().setDefaultGamePortv6(0)
  let clientIdPath = settingsPath & "/clientId.txt"
  discard self.options.getDevResetClientId()
  let clientId = readOrCreateClientId(clientIdPath)
  self.clientRandomId = clientId
  self.eventing.registerOptionsObserver(self.options)

  self.contentCatalogService = create(ContentCatalogService)
  self.storeCatalog = create(StoreCatalogRepository)
  let servers = create(ThirdPartyServerRepository)
  construct(servers[])
  let oldServers = self.thirdPartyServerRepository
  self.thirdPartyServerRepository = servers
  if oldServers != nil:
    destruct(oldServers[])
    dealloc(oldServers)
  self.thirdPartyServerRepository[].setup(self.eventing, nil)

  self.resourcePackManager.setStack(self.deserializeGlobalResourcePacks(), ResourcePackStackType(3), true)
  let oldTextures = self.textures
  self.textures = newMceTextureGroup(self.resourceLoadManager[])
  if oldTextures != nil:
    oldTextures.destruct()
  self.geometryGroup = newGeometryGroup(self.resourcePackManager, self.resourceLoadManager[])
  self.skinGeometryGroup = newSkinGeometryGroup(self.resourcePackManager, self.resourceLoadManager[])
  self.resourcePackManager.registerResourcePackListener(self.resourcePackListener)
  var language = self.options.getLanguage()
  if language.len == 0:
    language = AppPlatform.singleton().getSystemRegion()
  I18n.loadLanguages(self.resourcePackManager, nil, language)
  if self.options.getLanguage().len == 0:
    self.options.setLanguage(I18n.getLocaleCodeFor(language))
  I18n.chooseLanguage(language)
  self.resourcePackManager.onLanguageChanged()
  let defRepo = create(UIDefRepository)
  construct(defRepo[])
  let oldDefRepo = cast[ptr UIDefRepository](self.uiDefRepo)
  self.uiDefRepo = defRepo
  if oldDefRepo != nil:
    reset(oldDefRepo[])
    dealloc(oldDefRepo)
  self.clientInstances[0].getServerData().getNetworkHandler().setUseIPv6Only(self.options.getUseIPv6Only())
  AppPlatform.singleton().setTextToSpeechEnabled(self.options.getChatTextToSpeechEnabled())

  self.userAuthentication = create(UserAuthentication)
  self.localKeys = newPrivateKeyManager(CryptoAsymmetricSystem(5))
  self.regenerateSelfSigned(self.options.getUsername())
  Options.mOptions[OptionID.username].registerObserver(cast[pointer](self.userAuthentication), proc () {.closure, raises: [].} =
    self.regenerateSelfSigned(Options.mOptions[OptionID.username].getString()))

  self.onActiveResourcePacksChanged(self.resourcePackManager, true, cast[int64](clientId))
  holo.init(self.options)
  self.unk1be = holo.holographicMode() == 0
  let serverStack = ResourcePackStack()
  serverStack.add(self.resourcePackRepository.unk1c, self.resourcePackRepository, false)
  self.clientInstances[0].getServerData().getResourceLoader().setStack(serverStack, ResourcePackStackType(4), true)
  self.clientInstances[0].getServerData().init(false)
  self.clientInstances[0].onGameSessionReset()
  MceRenderMaterial.initContext()
  Tessellator.init()
  let serverFile = create(ExternalServerFile)
  construct(serverFile[], settingsPath)
  let oldServerFile = self.externalServer
  self.externalServer = serverFile
  if oldServerFile != nil:
    reset(oldServerFile[])
    dealloc(oldServerFile)
  self.externalServer[].load()
  ClientSkinInfoData.mTextures = self.textures
  if self.skinRepository.hasValidCustomSkin():
    discard self.textures.loadTexture(self.skinRepository.getCustomSkinLocation(), false)
  self.textures.loadList(ResourceLocation(path: "startup.images", fileSystem: ResourceFileSystem(1), unk8: ""), true)
  self.textures.loadList(ResourceLocation(path: "background.images", fileSystem: ResourceFileSystem(1), unk8: ""), true)
  when not defined(android):
    MceRendererSettings.instance.unk31 = (desktopTexelAA or Gl.isOpenGLES3()) and Options.mOptions[OptionID.texelAA].getBool()
  self.reloadShaders(false)
  ScreenRenderer.singleton()[].reloadResources(self.textures)
  self.guiData = newGuiData(self.clientInstances[0])
  self.automationClient = newAutomationAutomationClient(self.app)
  self.automationClient.setRequireEncryption(self.options.getRequireWebsocketEncryption())
  self.clientInstances[0].getServerData().getCommands()[].setOutputSender(newClientCommandOutputSender(self.automationClient, self.guiData))
  self.clientInstances[0].getServerData().getCommands()[].registerChatPermissionsCallback(proc (): bool {.closure, raises: [].} =

    true)
  discard self.getAutomationClient()

  let effectsLayout = create(MobEffectsLayout)
  construct(effectsLayout[], self)
  let oldEffectsLayout = self.mobEffectsLayout
  self.mobEffectsLayout = effectsLayout
  if oldEffectsLayout != nil:
    reset(oldEffectsLayout[])
    dealloc(oldEffectsLayout)
  self.font = newFont("font/default8", "font/glyph_", self.textures)
  self.runeFont = newFont("font/ascii_sga", "", self.textures)
  self.unicodeFont = newFont("", "font/glyph_", self.textures)
  self.smoothFont = newFont("", "font/smooth/smooth_", self.textures)
  self.setSmoothFontStyle()
  self.uiMeasureStrategy = newMinecraftUIMeasureStrategy(self.clientInstances[0])
  let oldChooser = self.screenChooser
  self.screenChooser = newScreenChooser(self, self.clientInstances[0], true)
  if oldChooser != nil:
    oldChooser.destruct()
  BlockEntityRenderDispatcher.createInstance(self, self.clientInstances[0])
  EntityRenderDispatcher.createInstance(self, self.clientInstances[0])
  self.gameRenderer = newGameRenderer(self.clientInstances[0])
  discard self.options.checkVersionUpdate()
  self.input = newMinecraftInputHandler(self.clientInstances[0])
  self.eventing.fireEventOptionsUpdated(self.options, self.input.getCurrentInputMode(), true)
  let toasts = create(ToastManager)
  construct(toasts[], self)
  let oldToasts = self.toastManager
  self.toastManager = toasts
  if oldToasts != nil:
    destruct(oldToasts[])
    dealloc(oldToasts)
  let templates = create(WorldTemplateManager)
  construct(templates[], self.entitlementManager[], self.packManifestFactory[], self.contentCatalogService[])
  let oldTemplates = self.worldTemplateManager
  self.worldTemplateManager = templates
  if oldTemplates != nil:
    reset(oldTemplates[])
    dealloc(oldTemplates)
  if recovered:
    self.toastManager[].pushToast(ToastMessageType(4), "resourcePack.crashRecovery.title", "resourcePack.crashRecovery.message", Util.EMPTY_STRING)
  let loader = create(LevelLoader)
  construct(loader[], self)
  let oldLoader = self.levelLoader
  self.levelLoader = loader
  if oldLoader != nil:
    reset(oldLoader[])
    dealloc(oldLoader)
  self.screenChooser.pushDebugScreen()
  self.screenChooser.pushToastScreen()
  if holo.holographicMode() != 0:
    self.screenChooser.pushHolographicPostRenderScreen()
    if int32(holo.getUIRenderMode()) == 2:
      self.screenChooser.pushHolographicCursorScreen()
  let music = create(MusicManager)
  construct(music[], self.soundEngine)
  let oldMusic = self.musicManager
  self.musicManager = music
  if oldMusic != nil:
    dealloc(oldMusic)
  self.initOptionObservers()
  self.eventing.fireEventHardwareInfo()
  self.eventing.fireEventStartClient()
  let archiver = create(LevelArchiver)
  construct(archiver[], self.filePathManager, self.resourcePackRepository, proc (message: string) {.closure, raises: [].} =
    if self.clientInstances[0].getServerData().getLevel() != nil:
      self.guiData.addMessage("", I18n.get(message), 200, false, false))
  self.levelArchiver = archiver

  let content = create(ExternalContentManager)
  construct(content[], self.levelLoader[], self.resourcePackRepository, self.packManifestFactory[], self.skinRepository)
  let oldContent = self.contentManager
  self.contentManager = content
  if oldContent != nil:
    reset(oldContent[])
    dealloc(oldContent)
  let monitor = create(DownloadMonitor)
  construct(monitor[], self.contentCatalogService[], self.eventing, self.resourcePackRepository, self.resourcePackManager,
    self.worldTemplateManager[], self.toastManager[], self.soundEngine, self.contentManager[])
  let oldMonitor = self.downloadMonitor
  self.downloadMonitor = monitor
  if oldMonitor != nil:
    reset(oldMonitor[])
    dealloc(oldMonitor)
  var levels: seq[LevelSummary]
  self.clientInstances[0].getServerData().getLevelSource().getLevelList(levels)
  if levels.len != 0 and self.options.getDevAutoLoadLevel():
    stdSort(levels)
    var settings: LevelSettings
    construct(settings)
    self.startLocalServer(levels[0].id, levels[0].name, "", "", settings)
  else:
    self.screenChooser.setStartMenuScreen()

    if holo.holographicMode() != 0 and holo.isVRMode():
      self.screenChooser.pushVRAlignScreen()
  self.registerOnInitUriListeners()
  self.clientInstances[0].getServerData().getNetworkHandler().getServerLocator().findServers(int32(SharedConstants.NetworkDefaultGamePort), int32(SharedConstants.NetworkDefaultGamePortv6))

proc isLaunchedFromOculusApp(self: MinecraftGame): bool {.impl: "minecraftgame_isLaunchedFromOculusApp".} =
  self.launchedFromOculusApp

proc getEventing(self: MinecraftGame): MinecraftEventing {.impl: "minecraftgame_getEventing".} =
  self.eventing

proc getUserManager(self: MinecraftGame): pointer {.impl: "minecraftgame_getUserManager".} =
  self.userManager

proc getPackManifestFactory(self: MinecraftGame): ptr PackManifestFactory {.impl: "minecraftgame_getPackManifestFactory".} =
  self.packManifestFactory

proc getEntitlementManager(self: MinecraftGame): ptr EntitlementManager {.impl: "minecraftgame_getEntitlementManager".} =
  self.entitlementManager

proc buildVanillaClientStack(self: MinecraftGame, a0: bool, a1: bool) {.impl: "minecraftgame_buildVanillaClientStack".} =
  let stack = ResourcePackStack()
  if self.resourcePackRepository.unk2c != nil:
    stack.add(self.resourcePackRepository.unk2c, self.resourcePackRepository, false)
  if a1 and self.resourcePackRepository.unk24 != nil:
    stack.add(self.resourcePackRepository.unk24, self.resourcePackRepository, false)
  if self.resourcePackRepository.unk28 != nil:
    stack.add(self.resourcePackRepository.unk28, self.resourcePackRepository, false)
  stack.add(self.resourcePackRepository.unk18, self.resourcePackRepository, false)
  self.resourcePackManager.setStack(stack, ResourcePackStackType(4), a0)

proc setupRenderer(T: typedesc[MinecraftGame], holographicPlatform: HolographicPlatform) {.impl: "minecraftgame_setupRenderer".} =
  if MceGlobalConstantBufferManager.instance == nil:
    let manager = new(MceGlobalConstantBufferManager)
    construct(manager[])
    MceGlobalConstantBufferManager.instance = manager
  let bufferManager = MceGlobalConstantBufferManager.instance
  if MceGlobalConstantBuffers.instance == nil:
    let buffers = new(MceGlobalConstantBuffers)
    construct(buffers[])
    MceGlobalConstantBuffers.instance = buffers
  let globalBuffers = MceGlobalConstantBuffers.instance
  if MceConstantBufferMetaDataManager.instance == nil:
    let meta = new(MceConstantBufferMetaDataManager)
    construct(meta[])
    MceConstantBufferMetaDataManager.instance = meta
    let path = AppPlatform.singleton().getAssetFileFullPath("uniforms.json")
    let content = AppPlatform.singleton().readAssetFile(path)
    meta[].loadJsonFile(bufferManager[], content)
  if MceRenderDevice.instance == nil:
    let device = new(MceRenderDevice)
    construct(device[])
    MceRenderDevice.instance = device
    device[].createDevice(MceRenderContextImmediate.get()[])
    MceRenderDevice.instance[].getDeviceInformation()[].findChipsetInfo()
    AppPlatform.singleton().collectGraphicsHardwareDetails()
  bufferManager[].allocateAndSetupConstantBuffersFromMetadata(MceRenderContextImmediate.get()[])
  bufferManager[].setHolographic(holographicPlatform.holographicMode() != 0)
  bufferManager[].setStereoEnabled(not holographicPlatform.useSinglePassStereo())
  globalBuffers[].init(holographicPlatform.useSinglePassStereo())

proc getTreatmentService(self: MinecraftGame): pointer {.impl: "minecraftgame_getTreatmentService".} =
  self.treatmentService

proc getOculusPlatformMessagePump(self: MinecraftGame): pointer {.impl: "minecraftgame_getOculusPlatformMessagePump".} =
  self.oculusPlatformMessagePump

proc getContentCatalogService(self: MinecraftGame): ptr ContentCatalogService {.impl: "minecraftgame_getContentCatalogService".} =
  self.contentCatalogService

proc onActiveResourcePacksChanged(self: MinecraftGame, resourcePackManager: ResourcePackManager, a1: bool, a2: int64) {.impl: "minecraftgame_onActiveResourcePacksChanged".} =
  let self {.cursor.} = self
  let resourcePackManager {.cursor.} = resourcePackManager
  self.unk1bd = false
  self.resourceLoadManager[].cancel()
  self.resourcePackManager.clearPackReports()
  self.reloadShaders(true)
  if self.unk248:
    MceRenderMaterialGroup.common.startLoadAsync()
    MceRenderMaterialGroup.switchable.startLoadAsync()
  self.geometryGroup.unloadGeometries()
  self.geometryGroup.loadModelPackFiles()
  if a1 or (self.skinRepository != nil and not self.skinRepository.hasFinishedLoading()):
    let oldSkins = self.skinRepository
    self.skinRepository = newSkinRepository(self.options, self.skinGeometryGroup, self.textures,
      ResourceLocation(path: "custom.png", fileSystem: ResourceFileSystem(3), unk8: ""), self.packManifestFactory[],
      self.entitlementManager[], self.storeCatalog[], cast[uint64](a2))
    if oldSkins != nil:
      oldSkins.destruct()
    ClientSkinInfoData.mSkinRepository = self.skinRepository
  I18n.loadLanguages(self.resourcePackManager, self.skinRepository, self.options.getLanguage())
  discard self.textures.loadTextures(resourcePackManager.findAllTexturesInUse())
  let none: proc () {.closure, raises: [].} = nil
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), @[ResourceLoadType(1), ResourceLoadType(8)], none,
    proc () {.closure, raises: [].} =
      EntityRenderDispatcher.getInstance().updateEntityRenderers())
  self.soundEngine.load(self.unk248)
  self.resourceLoadManager[].loadResource(ResourceLoadType(1), ResourceLoadType(1), none, proc () {.closure, raises: [].} =
    self.textures.reloadGroup())
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x10), ResourceLoadType(1), none, proc () {.closure, raises: [].} =
    self.terrainAtlas = newTextureAtlas(ResourceLocation(path: "textures/terrain_texture.json", fileSystem: ResourceFileSystem(0), unk8: ""),
      self.resourcePackManager, self.textures)
    self.terrainAtlas.loadMetaFile())
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x20), ResourceLoadType(1), none, proc () {.closure, raises: [].} =
    self.itemAtlas = newTextureAtlas(ResourceLocation(path: "textures/item_texture.json", fileSystem: ResourceFileSystem(0), unk8: ""),
      self.resourcePackManager, self.textures)
    self.itemAtlas.loadMetaFile())
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x80), ResourceLoadType(0x10), none, proc () {.closure, raises: [].} =
    BlockGraphics.setTextureAtlas(self.terrainAtlas)
    BlockGraphics.initBlocks(self.resourcePackManager)
    let grass = Block.mGrass
    GrassBlock(grass).initSideColorsFromAtlas(self.terrainAtlas, BlockGraphics.mBlocks[grass.blockId.value].getAtlasItem(2)))
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), ResourceLoadType(0x20), none, proc () {.closure, raises: [].} =
    Item.setTextureAtlas(self.itemAtlas)
    Item.initClientData()
    PotionBrewing.initPotionBrewing()
    FurnaceRecipes.init()
    ItemRenderer.createSingleton(EntityRenderDispatcher.getInstance(), self.textures))
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), @[ResourceLoadType(0x10), ResourceLoadType(0x20)], none,
    proc () {.closure, raises: [].} =
      self.textures.removeTickingTextures()
      self.createDynamicTextures()
      if self.gameRenderer != nil:
        self.gameRenderer.recreateTickingTextureStage())
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), @[ResourceLoadType(8), ResourceLoadType(0x10)], none,
    proc () {.closure, raises: [].} =
      let player = self.clientInstances[0].getLocalPlayer()
      if player != nil and self.levelRenderer != nil:
        self.levelRenderer.getLevelRendererPlayer().setDimension(nil, false, true)
        self.levelRenderer.reinit(self.terrainAtlas, self.geometryGroup)
        let camera = self.levelRenderer.getLevelRendererPlayer()
        let dimension = player.getDimension()
        camera.setDimension(dimension, player.isRegionValid(), true)
        self.levelRenderer.particleEngine[].clear())
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), @[ResourceLoadType(0x10), ResourceLoadType(0x20)], none,
    proc () {.closure, raises: [].} =
      Particle.initStaticResources(self.textures))
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), ResourceLoadType(1), none, proc () {.closure, raises: [].} =
    self.updateFoliageColors())
  self.initFoliageAndBlockTextureTessellator()
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), ResourceLoadType(0x40), none, proc () {.closure, raises: [].} =
    self.font.clearCache()
    self.runeFont.clearCache()
    self.unicodeFont.clearCache()
    self.smoothFont.clearCache()
    self.font.resetFontData()
    self.runeFont.resetFontData()
    self.unicodeFont.resetFontData()
    self.smoothFont.resetFontData())
  self.handleReloadUIDefinitions()
  self.resourceLoadManager[].loadResource(ResourceLoadType(4), ResourceLoadType(0), none, proc () {.closure, raises: [].} =
    I18n.chooseLanguage(self.options.getLanguage())

    )
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), ResourceLoadType(-1), none, proc () {.closure, raises: [].} =
    if self.clientInstances[0].getHoloInput().holographicMode() != 0:
      let oldHoloscene = self.holosceneRenderer
      self.holosceneRenderer = newHolosceneRenderer(self.clientInstances[0])
      if oldHoloscene != nil:
        oldHoloscene.destruct()
      self.unk1be = true
    self.unk1bd = true
    GlobalResourcesCrashRecovery.deleteResourceLoadLock())

proc reloadShaders(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_reloadShaders".} =
  MceRenderMaterialGroup.common.loadList(ResourceLocation(path: "materials/common.json", fileSystem: ResourceFileSystem(0), unk8: ""),
    self.resourcePackManager, self.resourceLoadManager[])
  if a0:
    self.reloadFancy(self.options.getFancyGraphics())

proc getGuiData(self: MinecraftGame): GuiData {.impl: "minecraftgame_getGuiData".} =
  self.guiData

proc setSmoothFontStyle(self: MinecraftGame) {.impl: "minecraftgame_setSmoothFontStyle".} =
  let language = self.options.getLanguage()
  if feq(GuiData.getGuiScale(), 1'f32) or language == "zh_TW" or language == "ja_JP" or language == "ko_KR" or language == "zh_CN":
    self.smoothFont.switchFontsource("font/default8", "font/glyph_")
  else:
    self.smoothFont.switchFontsource("", "font/smooth/smooth_")
  self.smoothFont.clearCache()

proc getCurrentInputMode(self: MinecraftGame): InputMode {.impl: "minecraftgame_getCurrentInputMode".} =
  self.input.getCurrentInputMode()

proc initOptionObservers(self: MinecraftGame) {.impl: "minecraftgame_initOptionObservers".} =
  let self {.cursor.} = self
  let owner = cast[pointer](self)
  template option(id: int): Option = Options.mOptions[OptionID(id)]
  template observe(id: int, body: untyped) =
    option(id).registerObserver(owner, proc () {.closure, raises: [].} = body)
  template lock(id: int, body: untyped) =
    option(id).registerLock(owner, proc (): bool {.closure, raises: [].} = body)
  observe 3:
    self.setDpadScale(option(3).getFloat())

  lock 68: self.options.getVROptionsComfortControls()
  lock 69: self.options.getVROptionsComfortControls()
  lock 56: self.options.getVROptionsComfortControls()
  lock 50: self.options.getVROptionsComfortControls()
  lock 52: self.options.getVROptionsComfortControls()
  lock 57: self.options.getVROptionsComfortControls()
  lock 80: MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(7))
  lock 142:

    self.clientInstances[0].getLevel() == nil
  lock 5:

    discard self.options.getMultiPlayerGame()
    false
  lock 4:
    self.options.getMultiPlayerGame() and self.clientInstances[0].getLevel() == nil
  lock 0: self.clientInstances[0].getLevel() == nil
  lock 132: self.clientInstances[0].getLevel() == nil
  lock 133: not self.getAutomationClient().isReady()
  observe 142:
    let value = option(142).getBool()
    self.screenChooser.setCanInvite(value)
    BoolOption(option(4)).set(value)
    let handler = self.clientInstances[0].getServerData().getServerNetworkHandler()
    if handler != nil:
      if not value:
        handler.disallowIncomingConnections()
      else:
        handler.allowIncomingConnections(self.options.getUsername(), self.isServerVisible())

    BoolOption(option(5)).set(false)
  observe 4:
    let handler = self.clientInstances[0].getServerData().getServerNetworkHandler()
    if handler != nil and not self.clientInstances[0].getServerData().isOnlineClient() and handler.allowIncoming:
      handler.allowIncomingConnections(self.options.getUsername(), false)
  observe 23:
    if self.levelRenderer != nil:
      self.levelRenderer.onOptionsChanged()
    EntityRenderDispatcher.getInstance().onAppSuspended()
    self.reloadFancy(option(23).getBool())
  observe 24:
    if self.levelRenderer != nil:
      self.levelRenderer.onOptionsChanged()
    EntityRenderDispatcher.getInstance().onAppSuspended()
  observe 25:
    if self.levelRenderer != nil:
      self.levelRenderer.onOptionsChanged()
    EntityRenderDispatcher.getInstance().onAppSuspended()
  observe 38:
    AppPlatform.singleton().setFullscreenMode(FullscreenMode(int32(option(38).getBool())))
  observe 34:
    self.gameRenderer.createRenderGraph()
    self.reloadShaders(true)
  observe 35:
    MceRendererSettings.instance.unk31 = option(35).getBool()
    self.reloadShaders(true)
  for id in [17, 18, 19, 136, 135, 46]:
    option(id).registerObserver(owner, proc () {.closure, raises: [].} =
      let config = createConfig(self)
      self.input.onConfigChanged(config)
      self.mobEffectsLayout[].onConfigChanged(config))
  observe 20:
    let radius = option(20).getInt()
    discard LevelChunk.trimMemoryPool()
    discard SubChunk.trimMemoryPool()
    if self.clientInstances[0].getLocalPlayer() != nil:
      self.clientInstances[0].getLocalPlayer().requestChunkRadius(uint32(radius))
  observe 54:
    let radius = option(54).getInt()
    discard LevelChunk.trimMemoryPool()
    discard SubChunk.trimMemoryPool()
    if self.clientInstances[0].getLocalPlayer() != nil:
      self.clientInstances[0].getLocalPlayer().requestChunkRadius(uint32(radius))
  observe 41:
    self.calculateGuiScale(option(41).getInt())
  observe 42:
    self.calculateGuiScale(self.options.getGuiScale())
  observe 1:
    let difficulty = option(1).getInt()
    if self.clientInstances[0].getLevel() != nil:
      let origin = newPlayerCommandOrigin(self.clientInstances[0].getLocalPlayer())
      var name = "normal"
      if difficulty == 0:
        name = "peaceful"
      elif difficulty == 1:
        name = "easy"
      elif difficulty == 3:
        name = "hard"
      var error = ""
      let commands = self.clientInstances[0].getServerData().getCommands()
      discard commands[].requestCommandExecution(origin, "/difficulty " & name, error).isSuccess()
  observe 132:
    if option(132).getBool():
      self.screenChooser.pushCellularDataWarningScreen(proc (accepted: bool) {.closure, raises: [].} =
        self.options.setCanUseCellularData(accepted))
    else:
      self.options.setCanUseCellularData(false)
  observe 133:
    if option(133).getBool():
      self.options.setRequireWebsocketEncryption(true)
      self.getAutomationClient().setRequireEncryption(self.options.getRequireWebsocketEncryption())
    else:
      self.screenChooser.pushEncryptionWarningScreen(proc (cancelled: bool) {.closure, raises: [].} =
        self.options.setRequireWebsocketEncryption(not cancelled)
        self.getAutomationClient().setRequireEncryption(self.options.getRequireWebsocketEncryption()))
  observe 134:
    let enabled = option(134).getBool()
    AppPlatform.singleton().setTextToSpeechEnabled(enabled)
    self.eventing.fireTextToSpeechToggled(enabled)
  observe 105:
    let value = option(105).getBool()
    self.clientInstances[0].getServerData().getNetworkHandler().setUseIPv6Only(value)

proc initEventing(self: MinecraftGame) {.impl: "minecraftgame_initEventing".} =
  self.eventing.fireEventHardwareInfo()
  self.eventing.fireEventStartClient()

proc getLevelLoader(self: MinecraftGame): ptr LevelLoader {.impl: "minecraftgame_getLevelLoader".} =
  self.levelLoader

proc getSkinRepository(self: MinecraftGame): SkinRepository {.impl: "minecraftgame_getSkinRepository".} =
  self.skinRepository

proc getWorldTemplateManager(self: MinecraftGame): ptr WorldTemplateManager {.impl: "minecraftgame_getWorldTemplateManager".} =
  self.worldTemplateManager

proc getToastManager(self: MinecraftGame): ptr ToastManager {.impl: "minecraftgame_getToastManager".} =
  self.toastManager

proc getSoundEngine(self: MinecraftGame): SoundEngine {.impl: "minecraftgame_getSoundEngine".} =
  self.soundEngine

proc getContentManager(self: MinecraftGame): ptr ExternalContentManager {.impl: "minecraftgame_getContentManager".} =
  self.contentManager

proc portMappingActive(mapping: pointer): bool =
  cast[ptr UncheckedArray[uint8]](mapping)[0x10c] != 0

proc portMappingPort(mapping: pointer): int32 =
  let bytes = cast[ptr UncheckedArray[uint8]](mapping)
  int32(bytes[0x104]) or (int32(bytes[0x105]) shl 8)

proc createLocalLevel(self: MinecraftGame, levelId: string, levelName: string, a2: string, a3: string, settings: LevelSettings, identity: MceUUID) =
  let mc = self.clientInstances[0].getServerData()
  self.guiData.clearMessages()
  mc.getNetworkHandler().resetLocalNetworkId()
  self.unk198 = not McFile.exists(mc.getLevelSource().getBasePath() & "/" & levelId)
  if self.unk198:

    let levelPath = McFile.cleanPath(self.clientInstances[0].getServerData().getLevelSource().getBasePath() & levelId)
    discard McFile.createFolder(mc.getLevelSource().getBasePath() & "/" & levelId)
    let resourceStack = newResourcePackStack(settings.getNewWorldResourcePackIdentities(), self.resourcePackRepository)
    let behaviorStack = newResourcePackStack(settings.getNewWorldBehaviorPackIdentities(), self.resourcePackRepository)
    writePackStackFile(resourceStack, levelPath & "/world_resource_packs.json")
    writePackStackFile(behaviorStack, levelPath & "/world_behavior_packs.json")

  let worldPath = McFile.cleanPath(mc.getLevelSource().getBasePath() & levelId)
  self.resourcePackRepository.addWorldResourcePacks(worldPath)
  let worldResources = readPackStackFile(worldPath & "/world_resource_packs.json", self.resourcePackRepository)
  self.resourcePackManager.setStack(worldResources, ResourcePackStackType(1), false)
  let worldBehaviors = readPackStackFile(worldPath & "/world_behavior_packs.json", self.resourcePackRepository)
  let serverStack = ResourcePackStack()
  let clientStack = ResourcePackStack()
  worldBehaviors.getSplitStacks(clientStack, serverStack)
  mc.getResourceLoader().setStack(serverStack, ResourcePackStackType(2), true)
  self.resourcePackManager.setStack(clientStack, ResourcePackStackType(2), true)
  let created = mc.createLevel(levelId, levelName, a2, a3, settings, self.resourcePackManager)
  if created.code != 0:
    let prefix = "\"%" & ColorFormat.ColorCodeFromColor(Color.WHITE) & "\" "
    let message = Util.simpleFormat(prefix & I18n.get(GlobalScope.storageStateMessage(created.code)), @[levelName])
    self.screenChooser.setDisconnectScreen("", message, "")
    return
  let level = created.level
  if self.unk198:
    let fullPath = level.getLevelStorage().getFullPath()
    self.resourcePackManager.copyPacksToNewLevel(fullPath, PackType(1))
    mc.getResourceLoader().copyPacksToNewLevel(fullPath, PackType(2))

  level.getLevelData().setIsEduLevel(self.eduMode)
  self.options.setDifficulty(int32(level.getDifficulty()))
  self.options.setMultiPlayerGame(level.isMultiplayerGame())
  self.options.setServerVisible(level.hasLANBroadcast())
  self.options.setXboxLiveVisible(level.hasXBLBroadcast())
  if mc.getResourceLoader().getStack(ResourcePackStackType(2)).stack.len != 0:
    level.getLevelData().disableAchievements()
  self.resourceLoadManager[].sync(ResourceLoadType(-1))
  Item.initCreativeItems()
  Recipes.getInstance().init()
  InventoryScreen.clearPopulatedItems()
  let gameMode = mc.createGameMode(level.getLevelData().getGameType(), level)
  if self.clientInstances[0].getLocalPlayer() == nil:
    let client = self.clientInstances[0]
    let username = self.options.getUsername()
    let gameType = level.getLevelData().getGameType()
    let networkId = mc.getNetworkHandler().getLocalNetworkId()
    let uuid = ExtendedCertificate.getIdentity(self.localCertificate)
    let certificate = newCertificate(self.localCertificate)
    let created = newLocalPlayer(client, level, username, gameType, networkId, uuid, certificate)
    let skin = self.skinRepository.getSelectedSkin(true)
    let skinName = skin[].getSerializable()
    created.setSkin(skinName, self.textures.skinPixels(skin[]))
    created.unk1068 = cast[int32](uint32(self.clientRandomId and 0xffffffff'u64))
    created.unk106c = cast[int32](uint32(self.clientRandomId shr 32))
    created.setPermissions(CommandPermissionLevel(3))

    self.clientInstances[0].setPlayer(created)
    level.loadPlayer(created)
  let player = self.clientInstances[0].getLocalPlayer()
  if player.getUniqueID().id == -1:
    player.setUniqueID(EntityUniqueID(id: cast[int64](player.uuid.lo xor player.uuid.hi)))
  player.setRuntimeID(level.getNextRuntimeID())
  player.unkbb8 = EntityUniqueID(id: cast[int64]((uint64(cast[uint32](player.unk106c)) shl 32) or uint64(cast[uint32](player.unk1068))))
  self.setupLevelRendering(level, player)
  gameMode.setTrialMode(false)
  let upnp = mc.getNetworkHandler().getUPnPInterface()
  var portv4 = int32(SharedConstants.NetworkDefaultGamePort)
  if portMappingActive(upnp[].getPortMappingv4()):
    portv4 = portMappingPort(upnp[].getPortMappingv4())
  var portv6 = int32(SharedConstants.NetworkDefaultGamePortv6)
  if portMappingActive(upnp[].getPortMappingv6()):
    portv6 = portMappingPort(upnp[].getPortMappingv6())
  let handler = newClientNetworkHandler(mc.getNetworkHandler(), mc.getPacketSender(), self.localKeys, self, level,
    self.clientInstances[0].getServerData().getCommands()[])
  let maxViewDistance = self.options.getMaxViewDistanceChunks()
  var maxPlayers = 1'i32
  if level.isMultiplayerGame():
    maxPlayers = self.getDefaultNetworkMaxPlayers()
  let hostName = self.options.getUsername()
  let visible = self.isServerVisible()
  var packKeys: HashMap[PackIdVersion, string]
  mc.hostMultiplayer(hostName, level, gameMode, player, identity, handler, maxViewDistance, false, visible, false,
    @[], "normal", portv4, portv6, maxPlayers, -1, packKeys)
  self.setupCommandParser()

proc startLocalServer(self: MinecraftGame, a0: string, a1: string, a2: string, a3: string, levelSettings: LevelSettings) {.impl: "minecraftgame_startLocalServer".} =
  let self {.cursor.} = self
  discard threadAtomicXchg8(addr self.unk248, 1)
  let mc = self.clientInstances[0].getServerData()
  if not portMappingActive(mc.getNetworkHandler().getUPnPInterface()[].getPortMappingv4()):
    mc.getNetworkHandler().getUPnPInterface()[].createIPv4PortMapping(SharedConstants.NetworkDefaultGamePort)
  let identity = ExtendedCertificate.getIdentity(self.localCertificate)
  if not self.options.getUseLocalServer():
    var handlers: seq[ProgressHandler]
    handlers.add newWorldGenerationProgressHandler(true, proc () {.closure, raises: [].} =
      self.createLocalLevel(a0, a1, a2, a3, levelSettings, identity))
    handlers.add newResourceLoadProgressHandler()
    self.screenChooser.pushProgressScreen("local_world_load", handlers, true)
  else:
    var handlers: seq[ProgressHandler]
    handlers.add newGameServerConnectProgressHandler(proc () {.closure, raises: [].} =
      self.joinMultiplayer(SocialGameConnectionInfo(connectionType: 0, hostIp: "127.0.0.1",
        port: int32(SharedConstants.NetworkDefaultGamePort), unkc: "", thirdParty: MinecraftGame.emptyThirdPartyInfo), true))
    handlers.add newResourcePackProgressHandler()
    handlers.add newWorldGenerationProgressHandler(true, nil)
    handlers.add newResourceLoadProgressHandler()
    self.screenChooser.pushProgressScreen("local_world_load", handlers, true)
    self.unk198 = not McFile.exists(mc.getLevelSource().getBasePath() & "/" & a0)
    let serverLoader = mc.getResourceLoader()
    let clientManager = self.resourcePackManager
    if self.unk198:
      let levelPath = McFile.cleanPath(mc.getLevelSource().getBasePath() & "/" & a0)
      discard McFile.createFolder(levelPath)
      discard McFile.createFolder(levelPath & "/" & ResourcePackRepository.RESOURCE_PACKS_PATH)
      discard McFile.createFolder(levelPath & "/" & ResourcePackRepository.BEHAVIOR_PACK_PATH)
      let resourceStack = newResourcePackStack(levelSettings.getNewWorldResourcePackIdentities(), self.resourcePackRepository)
      let behaviorStack = newResourcePackStack(levelSettings.getNewWorldBehaviorPackIdentities(), self.resourcePackRepository)
      writePackStackFile(resourceStack, levelPath & "/world_resource_packs.json")
      writePackStackFile(behaviorStack, levelPath & "/world_behavior_packs.json")

    block:

      let worldPath = McFile.cleanPath(mc.getLevelSource().getBasePath() & a0)
      self.resourcePackRepository.addWorldResourcePacks(worldPath)
      let worldResources = readPackStackFile(worldPath & "/world_resource_packs.json", self.resourcePackRepository)
      clientManager.setStack(worldResources, ResourcePackStackType(1), false)
      let worldBehaviors = readPackStackFile(worldPath & "/world_behavior_packs.json", self.resourcePackRepository)
      let serverStack = ResourcePackStack()
      let clientStack = ResourcePackStack()
      worldBehaviors.getSplitStacks(clientStack, serverStack)
      serverLoader.setStack(serverStack, ResourcePackStackType(2), true)
      clientManager.setStack(clientStack, ResourcePackStackType(2), false)
      if self.unk198:
        clientManager.copyPacksToNewLevel(worldPath, PackType(1))
        serverLoader.copyPacksToNewLevel(worldPath, PackType(2))
    if not MinecraftGame.localServerOpsReady:
      MinecraftGame.localServerOps = initOpsList(true)
      MinecraftGame.localServerOpsReady = true
    var settings = levelSettings
    settings.setGenerateDocs(self.generateDocumentation)

    let username = self.options.getUsername()
    let maxViewDistance = self.options.getMaxViewDistanceChunks()
    let visible = self.isServerVisible()
    let maxPlayers = self.getDefaultNetworkMaxPlayers()
    let server = new ServerInstance
    construct(server[], self.app, MinecraftGame.localServerWhitelist, MinecraftGame.localServerOps, self.filePathManager,
      0'i64, a0, a1, a2, a3, username, settings, self.api, maxViewDistance, visible,
      int32(SharedConstants.NetworkDefaultGamePort), int32(SharedConstants.NetworkDefaultGamePortv6), maxPlayers, false,
      @[], "normal", false, identity, self.eventing, self.resourcePackRepository, clientManager, serverLoader)
    let previous = self.unka4
    self.unka4 = server
    if previous != nil:
      destruct(previous[])
    self.unka4.minecraft.getServerNetworkHandler().setIsTrial(false)

    let level = self.unka4.minecraft.getLevel()
    level.getLevelData().setIsEduLevel(self.isEduMode())

    if serverLoader.getStack(ResourcePackStackType(2)).stack.len != 0:
      level.getLevelData().disableAchievements()

proc registerOnInitUriListeners(self: MinecraftGame) {.impl: "minecraftgame_registerOnInitUriListeners".} =
  self.unk38 = newGameArguments(self)
  AppPlatform.singleton().registerUriListener(self.unk38)

  if self.automationClient != nil:
    AppPlatform.singleton().registerUriListener(self.getAutomationClient())
  AppPlatform.singleton().notifyUriListenerRegistrationDone()

proc update(self: MinecraftGame) {.impl: "minecraftgame_update".} =
  discard getTimeS()
  discard self.resourceLoadManager[].update()
  for client in self.clientInstances:
    client.getHoloInput().update(self.clientInstances[0])
    client.getVoiceSystem().update()
  if AppPlatform.singleton().areThreadsFrozen():
    return
  let settings = MceRendererSettings.instance
  var profile = self.options.getDevBenchmarkModeTime() == 0
  if not profile:
    if self.clientInstances[0].getLevel() != nil:
      let player = self.clientInstances[0].getLocalPlayer()
      if player != nil:
        profile = player.getLoadingState() == 0x10
  if profile:
    let flag = settings.unk30
    let output = self.options.getDevEnableProfilerOutput()
    if ProfilerLite.gProfilerLiteInstance.tick(flag, output, self.options.getDevBenchmarkModeTime()):
      self.eventing.fireEventPerformanceMetrics(ProfilerLiteTelemetry())
      if self.options.getDevBenchmarkModeTime() != 0 and ProfilerLite.gProfilerLiteInstance.isBenchmarkModeDone():
        self.quit()
      DevConsoleLogger.update()
  var scope: ProfilerScopeTimer
  scope.beginScope(0)
  self.startFrame()
  var ticked = false
  for client in self.clientInstances:
    let updated = client.update()
    if client.isPrimaryClient():
      ticked = updated
  if ticked:
    self.onTick()
  if self.unka4 != nil:
    self.unka4[].update()
  self.clientInstances[0].getServerData().postServerUpdate()
  let timer = self.clientInstances[0].getServerData().getTimer()
  self.forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
    screen.applyInput(timer[].getAlpha()), false)
  self.updateGraphics(timer[])
  self.unk1bc = ticked
  if self.clientInstances[0].getHoloInput().processHoloUITimeout():
    self.gameRenderer.recenterHoloUI()

  if not self.unk154:
    Scheduler.singleton()[].processCoroutines(getTimeS() - self.lastFrameTime)
  self.endFrame()
  self.screenStack[].resetScreenChangeDirtyFlag()
  let maxFramerate = Options.mOptions[OptionID.maxFramerate].getInt()
  if maxFramerate > 0:
    let period = 1.0 / float64(maxFramerate)
    let now = getTimeS()
    # compensate for sleep granularity without catching up after stalls
    let deadline = self.frameDeadline + period
    if deadline > now and deadline <= now + period:
      nanosleepPort(0, int32((deadline - now) * 1e9))
      self.frameDeadline = deadline
    else:
      self.frameDeadline = now
  else:
    self.frameDeadline = 0
  self.lastFrameTime = getTimeS()
  scope.endScope()

proc getPrimaryLocalPlayer(self: MinecraftGame): LocalPlayer {.impl: "minecraftgame_getPrimaryLocalPlayer".} =
  self.clientInstances[0].getLocalPlayer()

proc startFrame(self: MinecraftGame) {.impl: "minecraftgame_startFrame".} =
  var scope: ProfilerScopeTimer
  scope.beginScope(10)
  self.tickInput()
  PerfTimer.mEnabled = int32(self.options.getRenderDebug()) != 0
  if not self.unk154:
    MceRenderContextImmediate.get()[].beginFrame()
  scope.endScope()

proc onTick(self: MinecraftGame) {.impl: "minecraftgame_onTick".} =
  self.processServerTransfer()

  self.automationClient.tick()
  self.thirdPartyServerRepository[].update()

  self.screenStack[].onGameEventNotification(UiGameEventNotification(0))
  self.downloadMonitor[].update()
  self.eventing.tick()

  self.levelLoader[].checkForPendingLevelImport()
  self.levelLoader[].checkForPendingLevelLoad()

proc forEachVisibleScreen(self: MinecraftGame, a0: proc (a0: AbstractScreen) {.closure, raises: [].}, a1: bool) {.impl: "minecraftgame_forEachVisibleScreen".} =
  var lowFrequency = false
  if a1:
    if self.clientInstances[0].holoInput.getVRLowFrequencyHUD():
      if self.clientInstances[0].isRealityFullVRMode():
        if not self.screenStack[].getScreen().isShowingMenu():
          lowFrequency = not self.screenStack[].hasChangedThisFrame()
  self.screenStack[].forEachVisibleScreen(a0, self.unk1bc, lowFrequency)

proc updateGraphics(self: MinecraftGame, timer: Timer) {.impl: "minecraftgame_updateGraphics".} =
  if self.clientInstances[0].getHoloInput().permitRendering():
    if not self.unk154:
      self.gameRenderer.render(timer.getAlpha())
    else:
      nanosleepPort(0, 1000000)
  if self.clientInstances[0].getHoloInput().permitAudio():
    self.musicManager[].update(self.getSituationalMusic()[])
    self.soundEngine.update(self.clientInstances[0].getCameraEntity(), timer.getAlpha())

proc getGameRenderer(self: MinecraftGame): GameRenderer {.impl: "minecraftgame_getGameRenderer".} =
  self.gameRenderer

proc endFrame(self: MinecraftGame) {.impl: "minecraftgame_endFrame".} =
  var scope: ProfilerScopeTimer
  scope.beginScope(0x15)
  if not self.unk154:
    let platform = AppPlatform.singleton()
    var presentScope: ProfilerScopeTimer
    presentScope.beginScope(0x16)
    var full: RectangleArea
    construct(full, 0'f32, 0'f32, 1'f32, 1'f32, true)
    if self.screenStack[].getScreen().isShowingMenu() or self.toastManager[].getCurrentToast() != nil:
      self.clientInstances[0].getHoloInput().setUIClipRect(full)
    else:
      var area = self.screenStack[].getScreen().getRenderingAABB()
      if area.isEmpty():
        self.clientInstances[0].getHoloInput().setUIClipRect(area)
      else:
        let growPixels = self.clientInstances[0].getHoloInput().getUIClipGrowPixels()
        let height = self.clientInstances[0].getUIHeight()
        let inv = GuiData.getInvGuiScale()
        area = area.grow(growPixels / (float32(height) * inv))
        area = area.clampToNorm()
        self.clientInstances[0].getHoloInput().setUIClipRect(area)
    if not self.clientInstances[0].getHoloInput().present():
      platform.swapBuffers()
    presentScope.endScope()
    if MceRenderDevice.instance[].deviceWasLostOnPresent():
      AppPlatform_fireAppSuspended(AppPlatform.singleton())
      MinecraftGame.teardownRenderer()
      MinecraftGame.setupRenderer(self.clientInstances[0].getHoloInput())
      AppPlatform_fireAppResumed(AppPlatform.singleton())
      MceRenderContextImmediate.get()[].createWindowSizeDependentResources()
    else:
      platform.discardBackbuffer()
    MceRenderContextImmediate.get()[].endFrame()
  scope.endScope()

proc reloadFancy(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_reloadFancy".} =
  var path = "materials/fancy.json"
  if not a0:
    if self.clientInstances[0].getHoloInput().holographicMode() == 0:
      path = "materials/sad.json"
  MceRenderMaterialGroup.switchable.loadList(ResourceLocation(path: path, fileSystem: ResourceFileSystem(0), unk8: ""),
    self.resourcePackManager, self.resourceLoadManager[])
  RopeSystem.sEnabled = a0

proc tickInput(self: MinecraftGame) {.impl: "minecraftgame_tickInput".} =
  self.screenStack[].setScreenTickingFlag(true)
  self.input.tick(self.clientInstances[0])
  self.screenStack[].getScreen().updateEvents()
  self.screenStack[].setScreenTickingFlag(false)
  if not self.screenStack[].updateScheduledScreen():
    self.clientInstances[0].tickBuildAction()
  self.input.clearInputDeviceQueues()

proc getSituationalMusic(self: MinecraftGame): ptr Music {.impl: "minecraftgame_getSituationalMusic".} =
  let player = self.clientInstances[0].getLocalPlayer()
  if player == nil:
    return addr MusicManager.MENU
  if self.screenStack[].getScreen().getScreenName() == "credits_screen":
    return addr MusicManager.CREDITS
  if int32(player.getRegion().getDimensionId()) == 1:
    return addr MusicManager.NETHER
  if int32(player.getRegion().getDimensionId()) == 2:
    for id in player.getTrackedBosses():
      let boss = player.getLevel().fetchEntity(id, false)
      if boss != nil and boss.hasType(EntityType(0xb35)):
        return addr MusicManager.ENDBOSS
    return addr MusicManager.END
  if player.abilities.getBool(Abilities.INSTABUILD) and player.abilities.getBool(Abilities.MAYFLY):
    return addr MusicManager.CREATIVE
  addr MusicManager.GAME

proc getPrimaryCameraEntity(self: MinecraftGame): Entity {.impl: "minecraftgame_getPrimaryCameraEntity".} =
  self.clientInstances[0].getCameraEntity()

proc isHoloCursorNeeded(self: MinecraftGame): bool {.impl: "minecraftgame_isHoloCursorNeeded".} =
  self.screenStack[].getScreen().isShowingMenu()

proc getScreen(self: MinecraftGame): AbstractScreen {.impl: "minecraftgame_getScreen".} =
  self.screenStack[].getScreen()

proc getUIHeight(self: MinecraftGame): int32 {.impl: "minecraftgame_getUIHeight".} =
  self.clientInstances[0].getUIHeight()

proc updateStats(T: typedesc[MinecraftGame]) {.impl: "minecraftgame_updateStats".} =
  discard

proc handleBack(self: MinecraftGame, a0: bool): bool {.impl: "minecraftgame_handleBack".} =
  let player = self.clientInstances[0].getLocalPlayer()
  let server = self.clientInstances[0].getServerData()
  if server.getLevel() == nil:
    return self.screenStack[].getScreen().handleBackEvent(a0)
  if not a0:
    if not self.screenStack[].getScreen().isShowingMenu():
      self.screenChooser.pushPauseScreen()
      return false
    if not self.screenStack[].getScreen().handleBackEvent(false):
      if player.getHealth() >= 1:
        self.screenChooser.schedulePopScreen(1)
  true

proc isShowingMenu(self: MinecraftGame): bool {.impl: "minecraftgame_isShowingMenu".} =
  self.screenStack[].getScreen().isShowingMenu()

proc onLowMemory(self: MinecraftGame) {.impl: "minecraftgame_onLowMemory".} =
  discard LevelChunk.trimMemoryPool()
  discard SubChunk.trimMemoryPool()

proc onAppResumed(self: MinecraftGame) {.impl: "minecraftgame_onAppResumed".} =
  self.eventing.fireEventAppResumed()
  MceTextureGroup.mCanLoadTextures = false
  let level = self.clientInstances[0].getServerData().getLevel()
  if level != nil:
    if level.hasLevelStorage():
      level.getLevelStorage().resumeStorage()
  self.audioEngineOn()
  MceRenderMaterial.initContext()
  Tessellator.init()
  self.clientInstances[0].getHoloInput().onAppResumed()
  self.gameRenderer.unk275 = true
  self.gameRenderer.unk276 = false
  MceRenderContextImmediate.get()[].clearContextState()
  self.gameRenderer.createRenderGraph()
  self.textures.reloadAll()
  if self.terrainAtlas != nil and self.itemAtlas != nil:
    self.terrainAtlas.onAppResumed()
    self.itemAtlas.onAppResumed()
  self.unk154 = false

  self.clientInstances[0].getServerData().getNetworkHandler().getConnector().onAppResumed()
  if self.unka4 != nil:
    self.unka4.minecraft.getNetworkHandler().getConnector().onAppResumed()

proc checkForPiracy(self: MinecraftGame) {.impl: "minecraftgame_checkForPiracy".} =
  discard

proc play(self: MinecraftGame, a0: string, vec3: Vec3, a2: float32, a3: float32) {.impl: "minecraftgame_play".} =
  self.soundEngine.play(a0, vec3, a2, a3)

proc playUI(self: MinecraftGame, a0: string, a1: float32, a2: float32) {.impl: "minecraftgame_playUI".} =
  self.soundEngine.playUI(a0, a1, a2)

proc stopSound(self: MinecraftGame, a0: string) {.impl: "minecraftgame_stopSound".} =
  self.soundEngine.stop(a0)

proc stopSounds(self: MinecraftGame) {.impl: "minecraftgame_stopSounds".} =
  self.soundEngine.stopAllSounds()

proc audioEngineOn(self: MinecraftGame) {.impl: "minecraftgame_audioEngineOn".} =
  if self.soundEngine != nil:
    self.soundEngine.enable(true)

proc audioEngineOff(self: MinecraftGame) {.impl: "minecraftgame_audioEngineOff".} =
  if self.soundEngine != nil:
    self.soundEngine.enable(false)

proc muteAudio(self: MinecraftGame) {.impl: "minecraftgame_muteAudio".} =
  if self.soundEngine != nil:
    self.soundEngine.mute()

proc unMuteAudio(self: MinecraftGame) {.impl: "minecraftgame_unMuteAudio".} =
  if self.soundEngine != nil:
    self.soundEngine.unMute()

proc eraseKnownPack(packs: var seq[ResourcePackInfoData], id: MceUUID, version: SemVersion) =
  for i in 0 ..< packs.len:
    if packs[i].identity.id == id and packs[i].identity.version == version:
      packs.delete(i)
      return

proc setResourcePacksInfoData(self: MinecraftGame, resourcePacksInfoData: ResourcePacksInfoData) {.impl: "minecraftgame_setResourcePacksInfoData".} =
  self.resourcePacksInfoData.mustAccept = resourcePacksInfoData.mustAccept
  self.resourcePacksInfoData.unk4 = resourcePacksInfoData.unk4
  self.resourcePacksInfoData.unk10 = resourcePacksInfoData.unk10
  var keys = self.resourcePacksInfoData.collectKeys()
  self.resourcePackRepository.addCachedResourcePacks(addr keys)
  var identities: seq[PackIdVersion]
  for info in self.resourcePacksInfoData.unk10:
    identities.add info.identity
  for info in self.resourcePacksInfoData.unk4:
    identities.add info.identity
  var known: seq[ResourcePack]
  self.resourcePackRepository.getResourcePacksByPackId(identities, known)
  while known.len != 0:
    let pack = known[^1]
    let id = pack.getPackId()
    let version = pack.getVersion()
    eraseKnownPack(self.resourcePacksInfoData.unk10, id, version)
    eraseKnownPack(self.resourcePacksInfoData.unk4, id, version)
    known.setLen(known.len - 1)

proc getResourcePacksInfoData(self: MinecraftGame): var ResourcePacksInfoData {.impl: "minecraftgame_getResourcePacksInfoData".} =
  self.resourcePacksInfoData

proc handleResourcePackConfirmation(self: MinecraftGame, resourcePackResponse: ResourcePackResponse, a1: bool) {.impl: "minecraftgame_handleResourcePackConfirmation".} =
  let response = uint8(int32(resourcePackResponse) and 0xff)
  if uint8(response - 1'u8) < 2'u8:
    self.eventing.fireEventRespondedToAcceptContent(self.resourcePacksInfoData, response == 2'u8)
  let packet = ResourcePackClientResponsePacket(unk4: 2, unk8: 1, response: response)
  if response == 2'u8:
    var ids: SortedSet[string]
    for info in self.resourcePacksInfoData.unk4:
      ids.incl info.identity.id.asString()
    if a1:
      for info in self.resourcePacksInfoData.unk10:
        ids.incl info.identity.id.asString()
    packet.packIds = ids
  self.clientInstances[0].getServerData().getPacketSender().send(packet)
  self.downloadTotalSize = 0
  self.downloadingPacks.clear()
  self.downloadProgress.clear()

proc addDownloadingPack(self: MinecraftGame, a0: string, a1: uint64) {.impl: "minecraftgame_addDownloadingPack".} =
  self.downloadTotalSize = self.downloadTotalSize + a1
  self.downloadingPacks.incl a0
  self.downloadProgress.emplace(a0, 0'u64)

proc updateDownloadingPack(self: MinecraftGame, a0: string, a1: uint64, a2: bool) {.impl: "minecraftgame_updateDownloadingPack".} =
  if a2:
    self.downloadingPacks.excl a0
    if self.downloadingPacks.len == 0:
      self.screenStack[].onGameEventNotification(UiGameEventNotification(7))
  self.downloadProgress[a0] = a1

proc onGameEventNotification(self: MinecraftGame, uiGameEventNotification: UiGameEventNotification) {.impl: "minecraftgame_onGameEventNotification".} =
  self.screenStack[].onGameEventNotification(uiGameEventNotification)

proc getResourcePackProgress(self: MinecraftGame): string {.impl: "minecraftgame_getResourcePackProgress".} =
  let total = int32(self.downloadProgress.len)
  Util.format("[%d / %d]", [fmtArg(total - int32(self.downloadingPacks.len)), fmtArg(total)])

proc getResourcePackDownloadingProgress(self: MinecraftGame, a0: var string): float32 {.impl: "minecraftgame_getResourcePackDownloadingProgress".} =
  result = 0'f32
  if self.downloadTotalSize != 0:
    var sum = 0'u64
    for name, size in self.downloadProgress.pairs:
      sum = sum + size
    let done = Util.getFilesizeString(sum)
    a0 = done & " / " & Util.getFilesizeString(self.downloadTotalSize)
    result = float32(sum) / float32(self.downloadTotalSize)

proc isHostingLocalDedicatedServer(self: MinecraftGame): bool {.impl: "minecraftgame_isHostingLocalDedicatedServer".} =
  self.unka4 != nil

proc linkToOffer(self: MinecraftGame, a0: string, a1: bool) {.impl: "minecraftgame_linkToOffer".} =
  discard

proc schedulePopScreen(self: MinecraftGame, a0: int32) {.impl: "minecraftgame_schedulePopScreen".} =
  self.screenStack[].schedulePopScreen(a0)

proc getScreenChooser(self: MinecraftGame): ScreenChooser {.impl: "minecraftgame_getScreenChooser".} =
  self.screenChooser

proc isSRPlacementMode(self: MinecraftGame): bool {.impl: "minecraftgame_isSRPlacementMode".} =
  int32(self.clientInstances[0].getClientPlayMode()) == 5

proc setHoloscreenHalfWidth(self: MinecraftGame, a0: float32) {.impl: "minecraftgame_setHoloscreenHalfWidth".} =
  if self.holosceneRenderer != nil:
    self.holosceneRenderer.unk8 = a0

proc getHoloscreenHalfWidth(self: MinecraftGame): float32 {.impl: "minecraftgame_getHoloscreenHalfWidth".} =
  if self.holosceneRenderer == nil:
    return 1'f32
  self.holosceneRenderer.unk8

proc getMultiplayer(self: MinecraftGame): pointer {.impl: "minecraftgame_getMultiplayer".} =
  self.multiplayer

proc handleInvite(self: MinecraftGame) {.impl: "minecraftgame_handleInvite".} =
  discard

proc forEachScreen(self: MinecraftGame, a0: proc (a0: AbstractScreen): bool {.closure, raises: [].}, a1: bool) {.impl: "minecraftgame_forEachScreen".} =
  self.screenStack[].forEachScreen(a0, a1)

proc hasNetworkPrivileges(self: MinecraftGame, a0: bool): bool {.impl: "minecraftgame_hasNetworkPrivileges".} =
  let cellular = self.options.getCanUseCellularData()
  AppPlatform.singleton().isNetworkEnabled(a0 and not cellular)

proc joinLiveGame(self: MinecraftGame, a0: string) {.impl: "minecraftgame_joinLiveGame".} =
  discard

proc pushScreen(self: MinecraftGame, abstractScreen: AbstractScreen, a1: bool) {.impl: "minecraftgame_pushScreen".} =
  self.screenStack[].pushScreen(abstractScreen, a1)
  if a1:
    self.unk1c0.setLen(0)

proc hasPendingScreenPop(self: MinecraftGame): bool {.impl: "minecraftgame_hasPendingScreenPop".} =
  self.screenStack[].hasPendingScreenPop()

proc getRealms(self: MinecraftGame): pointer {.impl: "minecraftgame_getRealms".} =
  self.realms

proc getAutomationClient(self: MinecraftGame): AutomationAutomationClient {.impl: "minecraftgame_getAutomationClient".} =
  self.automationClient

proc isIPv4Supported(self: MinecraftGame): bool {.impl: "minecraftgame_isIPv4Supported".} =
  self.clientInstances[0].getServerDataConst().getServerLocatorConst().isIPv4Supported()

proc getPrimaryClientInstanceConst(self: MinecraftGame): ClientInstance {.impl: "minecraftgame_getPrimaryClientInstanceConst".} =
  self.clientInstances[0]

proc isIPv6Supported(self: MinecraftGame): bool {.impl: "minecraftgame_isIPv6Supported".} =
  self.clientInstances[0].getServerDataConst().getServerLocatorConst().isIPv6Supported()

proc getScreenConst(self: MinecraftGame): AbstractScreen {.impl: "minecraftgame_getScreenConst".} =
  self.screenStack[].getScreen()

proc setInhibitInputDueToTextBoxMode(self: MinecraftGame) {.impl: "minecraftgame_setInhibitInputDueToTextBoxMode".} =
  self.unk69 = true

proc resetInhibitInputDueToTextBoxMode(self: MinecraftGame) {.impl: "minecraftgame_resetInhibitInputDueToTextBoxMode".} =
  self.unk69 = false

proc getUIWidth(self: MinecraftGame): int32 {.impl: "minecraftgame_getUIWidth".} =
  self.clientInstances[0].getUIWidth()

proc getScreenWidth(self: MinecraftGame): int32 {.impl: "minecraftgame_getScreenWidth".} =
  self.screenWidth

proc getScreenHeight(self: MinecraftGame): int32 {.impl: "minecraftgame_getScreenHeight".} =
  self.screenHeight

proc setLaunchedFromOculusApp(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_setLaunchedFromOculusApp".} =
  self.launchedFromOculusApp = a0
  if a0:
    MceRendererSettings.instance.unk8 = false
    MceRendererSettings.instance.unk30 = false

proc setGenerateDocumentation(self: MinecraftGame, value: bool) {.impl: "minecraftgame_setGenerateDocumentation".} =
  self.generateDocumentation = value

proc shouldGenerateDocs(self: MinecraftGame): bool {.impl: "minecraftgame_shouldGenerateDocs".} =
  self.generateDocumentation

proc setProcessRegistrationKey(self: MinecraftGame, a0: string) {.impl: "minecraftgame_setProcessRegistrationKey".} =
  self.processRegistrationKey = a0

proc isEduMode(self: MinecraftGame): bool {.impl: "minecraftgame_isEduMode".} =
  self.eduMode

proc isDedicatedServer(self: MinecraftGame): bool {.impl: "minecraftgame_isDedicatedServer".} =
  false

proc getDefaultNetworkMaxPlayers(self: MinecraftGame): int32 {.impl: "minecraftgame_getDefaultNetworkMaxPlayers".} =
  if self.isEduMode(): 30 else: 5

proc onNetworkMaxPlayersChanged(self: MinecraftGame, a0: uint32) {.impl: "minecraftgame_onNetworkMaxPlayersChanged".} =
  discard

proc getLevelArchiver(self: MinecraftGame): ptr LevelArchiver {.impl: "minecraftgame_getLevelArchiver".} =
  self.levelArchiver

proc getLevelRenderer(self: MinecraftGame): LevelRenderer {.impl: "minecraftgame_getLevelRenderer".} =
  self.levelRenderer

proc getHolosceneRenderer(self: MinecraftGame): HolosceneRenderer {.impl: "minecraftgame_getHolosceneRenderer".} =
  self.holosceneRenderer

proc getExternalServer(self: MinecraftGame): ptr ExternalServerFile {.impl: "minecraftgame_getExternalServer".} =
  self.externalServer

proc getTextures(self: MinecraftGame): MceTextureGroup {.impl: "minecraftgame_getTextures".} =
  self.textures

proc getUserAuthentication(self: MinecraftGame): ptr UserAuthentication {.impl: "minecraftgame_getUserAuthentication".} =
  self.userAuthentication

proc getFilePathManager(self: MinecraftGame): ptr FilePathManager {.impl: "minecraftgame_getFilePathManager".} =
  self.filePathManager

proc getFont(self: MinecraftGame): Font {.impl: "minecraftgame_getFont".} =
  self.font

proc getRuneFont(self: MinecraftGame): Font {.impl: "minecraftgame_getRuneFont".} =
  self.runeFont

proc getUnicodeFont(self: MinecraftGame): Font {.impl: "minecraftgame_getUnicodeFont".} =
  self.unicodeFont

proc getSmoothFont(self: MinecraftGame): Font {.impl: "minecraftgame_getSmoothFont".} =
  self.smoothFont

proc getMouseGrabbed(self: MinecraftGame): bool {.impl: "minecraftgame_getMouseGrabbed".} =
  self.mouseGrabbed

proc getScreenStack(self: MinecraftGame): ptr ScreenStack {.impl: "minecraftgame_getScreenStack".} =
  self.screenStack

proc updateScheduledScreen(self: MinecraftGame): bool {.impl: "minecraftgame_updateScheduledScreen".} =
  self.screenStack[].updateScheduledScreen()

proc onClientLevelExit(self: MinecraftGame, clientInstance: ClientInstance) {.impl: "minecraftgame_onClientLevelExit".} =
  if self.clientInstances.len != 0:
    var allReady = true
    for client in self.clientInstances:
      if client.readyForShutdown():
        discard
      else:
        allReady = false
    if not allReady:
      return
  self.clientInstances[0].getServerData().getNetworkHandler().getServerLocator().findServers(int32(SharedConstants.NetworkDefaultGamePort), int32(SharedConstants.NetworkDefaultGamePortv6))

proc useTouchscreen(self: MinecraftGame): bool {.impl: "minecraftgame_useTouchscreen".} =
  if self.input == nil:
    return false
  int32(self.input.getCurrentInputMode()) == 2

proc getGuiScaleIndexForSmallScreen(self: MinecraftGame, a0: int32, a1: int32): uint8 {.impl: "minecraftgame_getGuiScaleIndexForSmallScreen".} =
  var v = a1 div 320
  if a0 div 210 <= a1 div 320:
    v = a0 div 210
  guiScaleLadder(v)

proc getGuiScaleIndex(self: MinecraftGame, a0: float32): int32 {.impl: "minecraftgame_getGuiScaleIndex".} =
  result = 0
  if not (1'f32 > a0) and 2'f32 <= a0:
    result = 1
    if 3'f32 <= a0:
      result = 2
      if 4'f32 <= a0:
        result = 3
        if 5'f32 <= a0:
          result = 4
          if 6'f32 <= a0:
            result = 5
            if 7'f32 <= a0:
              result = 6
              if 8'f32 <= a0:
                result = 7

proc getGuiScaleIndexForLargeScreen(self: MinecraftGame, a0: int32, a1: int32): uint8 {.impl: "minecraftgame_getGuiScaleIndexForLargeScreen".} =
  var v = a1 div 376
  if a0 div 250 <= a1 div 376:
    v = a0 div 250
  guiScaleLadder(v)

proc getGuiScale(self: MinecraftGame, a0: int32): float32 {.impl: "minecraftgame_getGuiScale".} =
  let low = if -1 < a0: a0 else: 0
  let index = if a0 < 8: low else: 7
  MinecraftGame.GUI_SCALE_VALUES[index]

proc repopulatePlayScreenWorlds(self: MinecraftGame) {.impl: "minecraftgame_repopulatePlayScreenWorlds".} =
  let screen = self.screenChooser.getPlayScreen().lock()
  if screen != nil:
    PlayScreenController(ScreenView(screen).getController()).repopulateLevels()

proc navigateToPlayScreenFriendsTab(self: MinecraftGame) {.impl: "minecraftgame_navigateToPlayScreenFriendsTab".} =
  if self.clientInstances[0].getLevel() == nil:
    self.screenChooser.pushPlayScreen(PlayScreenDefaultTab(1))

proc primaryLevelExists(self: MinecraftGame): bool {.impl: "minecraftgame_primaryLevelExists".} =
  self.clientInstances[0].getLevel() != nil

proc setUISizeAndScale(self: MinecraftGame, a0: int32, a1: int32, a2: float32) {.impl: "minecraftgame_setUISizeAndScale".} =
  var height = if self.isKindleFire(1): 0x244'i32 else: a1
  if uint32(a1) - 0x230'u32 > 0x3c'u32:
    height = a1
  let width = if a0 != 0: a0 else: 0xf0'i32
  let heightOrDefault = if height != 0: height else: 0x8c'i32
  self.screenWidth = width
  self.screenHeight = heightOrDefault
  self.clientInstances[0].setUIWidth(a0)
  self.clientInstances[0].setUIHeight(a1)
  if feq(a2, 0'f32):

    self.calculateGuiScale(self.options.getGuiScale())
  else:
    GuiData.setGuiScale(a2)
    self.setSmoothFontStyle()
  discard GuiData.getGuiScale()
  let guiW = GuiData.ceilToGuiScale(width)
  let guiH = GuiData.ceilToGuiScale(heightOrDefault)
  let invW = GuiData.getInvGuiScale()
  let invH = GuiData.getInvGuiScale()
  self.options.onScreenSizeChanged(guiW, guiH)
  self.setDpadScale(Options.mOptions[OptionID.dpadScale].getFloat())
  let setW = ftoi(float32(guiW) * invW)
  let setH = ftoi(float32(guiH) * invH)
  self.forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
    screen.setSize(setW, setH), false)

proc transformResolution(self: MinecraftGame, a0: ptr int32, a1: ptr int32): int32 {.impl: "minecraftgame_transformResolution".} =
  if not self.isKindleFire(1):
    return 0
  if uint32(a1[]) - 0x230'u32 < 0x3d'u32:
    a1[] = 0x244
    return 1
  0

proc calculateGuiScale(self: MinecraftGame, a0: int32) {.impl: "minecraftgame_calculateGuiScale".} =
  var shift = a0
  let safe = Options.mOptions[OptionID.safeZone].getFloat()
  let platformSafe = AppPlatform.singleton().getDefaultSafeZoneScale()
  var factor = safe
  factor = minss(safe, platformSafe)
  let uiHeight = self.clientInstances[0].getUIHeight()
  let uiWidth = self.clientInstances[0].getUIWidth()
  var ladder: int32
  if ord(AppPlatform.singleton().getUIScalingRules()) == 0:
    let width = ftoi(float32(uiWidth) * factor)
    let height = ftoi(float32(uiHeight) * factor)
    var v = min(width div 376, height div 250)

    if v < 2 and width >= 640 and height >= 420:
      v = 2
    ladder = int32(guiScaleLadder(v))
    self.guiScaleIndex = ladder
  else:
    let a = ftoi(float32(uiHeight) * factor) div 210
    var v = ftoi(float32(uiWidth) * factor) div 320
    if a <= v:
      v = a
    ladder = int32(guiScaleLadder(v))
    self.guiScaleIndex = ladder
    if 0 < shift:
      if ord(AppPlatform.singleton().getUIScalingRules()) == 1:
        shift = 0
      ladder = self.guiScaleIndex
  let sum = ladder + shift
  let low = if -1 < sum: sum else: 0
  let index = if sum < 8: low else: 7
  GuiData.setGuiScale(MinecraftGame.GUI_SCALE_VALUES[index])
  self.setSmoothFontStyle()
  let w = self.clientInstances[0].getUIWidth()
  let invW = GuiData.getInvGuiScale()
  let h = self.clientInstances[0].getUIHeight()
  let invH = GuiData.getInvGuiScale()
  let width = ftoi(float32(w) * invW)
  let height = ftoi(float32(h) * invH)
  self.forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
    screen.setSize(width, height), false)

proc setDpadScale(self: MinecraftGame, a0: float32) {.impl: "minecraftgame_setDpadScale".} =
  self.dpadScale[].setPixelsPerMillimeter((float32(self.clientInstances[0].getUIHeight()) * 0.010416667'f32 + -3.0'f32) * a0 + 3'f32)
  let config = createConfig(self)
  if self.guiData != nil:
    self.guiData.onConfigChanged(config)
  if self.input != nil:
    self.input.onConfigChanged(config)
  if self.mobEffectsLayout != nil:
    self.mobEffectsLayout[].onConfigChanged(config)

proc setRenderingSize(self: MinecraftGame, a0: int32, a1: int32) {.impl: "minecraftgame_setRenderingSize".} =
  var height = if self.isKindleFire(1): 580'f32 else: float32(a1)
  let settings = MceRendererSettings.instance
  settings.unk14 = float32(a0)
  if uint32(a1) - 0x230'u32 > 0x3c'u32:
    height = float32(a1)
  settings.unk18 = height
  self.gameRenderer.createRenderGraph()

proc validateLocalLevel(self: MinecraftGame, a0: string, a1: string, levelSettings: LevelSettings): bool {.impl: "minecraftgame_validateLocalLevel".} =
  self.clientInstances[0].getServerData().validateLevel(a0, a1, levelSettings)

proc isServerVisible(self: MinecraftGame): bool {.impl: "minecraftgame_isServerVisible".} =
  if self.clientInstances[0].getLevel() == nil:

    return self.options.getServerVisible()
  self.clientInstances[0].getServerData().getLevel().hasLANBroadcast()

proc setTextboxText(self: MinecraftGame, a0: string) {.impl: "minecraftgame_setTextboxText".} =
  self.screenStack[].getScreen().setTextboxText(a0)

proc isKindleFire(self: MinecraftGame, a0: int32): bool {.impl: "minecraftgame_isKindleFire".} =
  if a0 != 1:
    return false
  let name = Util.toLower(AppPlatform.singleton().getPlatformStringVar(0))
  if name.find("kindle") == -1:
    return false
  name.find("fire") != -1

proc onAppFocusLost(self: MinecraftGame) {.impl: "minecraftgame_onAppFocusLost".} =
  discard AppPlatform.singleton().isKeyboardVisible()
  self.eventing.fireEventFocusLost()
  if not AppPlatform.singleton().isKeyboardVisible():
    discard AppPlatform.singleton().isKeyboardVisible()
  self.clientInstances[0].holoInput.onAppFocusLost()
  self.screenStack[].getScreen().onFocusLost()
  if not self.clientInstances[0].holoInput.isFeatureEnabled(0x200):
    if self.screenStack[].isScreenReplaceable():
      if self.clientInstances[0].getServerData().getLevel() != nil:
        if self.automationClient == nil or not self.automationClient.isReady():
          self.screenChooser.pushPauseScreen()
  if self.mouseGrabbed:
    if self.clientInstances[0].getLocalPlayer() != nil:
      self.clientInstances[0].getLocalPlayer().clearMovementState()
    self.mouseGrabbed = false
    AppPlatform.singleton().showMousePointer()

proc isScreenReplaceable(self: MinecraftGame): bool {.impl: "minecraftgame_isScreenReplaceable".} =
  self.screenStack[].isScreenReplaceable()

proc releaseMouse(self: MinecraftGame) {.impl: "minecraftgame_releaseMouse".} =
  if self.mouseGrabbed:
    if self.clientInstances[0].getLocalPlayer() != nil:
      self.clientInstances[0].getLocalPlayer().clearMovementState()
    self.mouseGrabbed = false
    AppPlatform.singleton().showMousePointer()

proc onAppFocusGained(self: MinecraftGame) {.impl: "minecraftgame_onAppFocusGained".} =
  if self.screenStack[].getScheduledPopCount() < 1:
    self.unk154 = false
    self.eventing.fireEventFocusGained()
    self.clientInstances[0].holoInput.onAppFocusGained()
    self.screenStack[].getScreen().onFocusGained()
    if self.screenStack[].getScreen().shouldStealMouse() and not self.mouseGrabbed:
      self.mouseGrabbed = true
      AppPlatform.singleton().hideMousePointer()

proc currentScreenShouldStealMouse(self: MinecraftGame): bool {.impl: "minecraftgame_currentScreenShouldStealMouse".} =
  self.screenStack[].getScreen().shouldStealMouse()

proc grabMouse(self: MinecraftGame) {.impl: "minecraftgame_grabMouse".} =
  if not self.mouseGrabbed:
    self.mouseGrabbed = true
    AppPlatform.singleton().hideMousePointer()

proc waitAsyncSuspendWork(self: MinecraftGame) {.impl: "minecraftgame_waitAsyncSuspendWork".} =
  let level = self.clientInstances[0].getServerData().getLevel()
  if level != nil:
    level.waitAsyncSuspendWork()

proc onAppPaused(self: MinecraftGame) {.impl: "minecraftgame_onAppPaused".} =
  self.eventing.fireEventAppPaused()
  self.unk154 = true

proc onAppSuspended(self: MinecraftGame) {.impl: "minecraftgame_onAppSuspended".} =
  self.eventing.fireEventAppSuspended()
  self.audioEngineOff()
  self.eventing.forceSendEvents()
  self.gameRenderer.renderGraph.clearRenderGraph()
  self.textures.unloadAll(true)
  self.clientInstances[0].getHoloInput().onAppSuspended()
  MceMesh.clearGlobalBuffers()
  self.clientInstances[0].getServerData().getNetworkHandler().getConnector().onAppSuspended()
  if self.unka4 != nil:
    self.unka4.minecraft.getNetworkHandler().getConnector().onAppSuspended()
  self.unk154 = true
  MceTextureGroup.mCanLoadTextures = true

proc onPlayerLoaded(self: MinecraftGame, player: Player) {.impl: "minecraftgame_onPlayerLoaded".} =
  if not player.isLocalPlayer():
    if not self.unka4.minecraft.getLevel().isClientSide():
      let handler = self.unka4.minecraft.getServerNetworkHandler()
      if handler != nil:
        handler.onReady_ClientGeneration(player, player.clientId)
    return
  self.clientInstances[0].getServerData().getNetEventCallback().onPlayerReady(player)
  if not self.clientInstances[0].getServerData().getLevel().isClientSide():
    let handler = self.clientInstances[0].getServerData().getServerNetworkHandler()
    if handler != nil:
      if not self.clientInstances[0].getServerData().getLevel().isMultiplayerGame():
        handler.disallowIncomingConnections()
      else:
        let cellular = self.options.getCanUseCellularData()
        if not AppPlatform.singleton().isNetworkEnabled(not cellular):
          handler.disallowIncomingConnections()
          self.guiData.displayLocalizableMessage(ColorFormat.YELLOW & I18n.get("disconnectionScreen.nowifi"), @[], false)
        else:
          handler.allowIncomingConnections(self.options.getUsername(), self.isServerVisible())
  self.guiData.onLevelGenerated()

proc setEduMode(self: MinecraftGame, value: bool) {.impl: "minecraftgame_setEduMode".} =
  self.eduMode = value

proc setClientGameMode(self: MinecraftGame, gameType: GameType) {.impl: "minecraftgame_setClientGameMode".} =
  self.clientInstances[0].getServerData().setGameModeReal(gameType)

proc onDimensionChanged(self: MinecraftGame) {.impl: "minecraftgame_onDimensionChanged".} =
  discard

proc playerListChanged(self: MinecraftGame) {.impl: "minecraftgame_playerListChanged".} =
  self.screenStack[].onGameEventNotification(UiGameEventNotification(2))

proc displayActiveDirectoryLoginDialog(self: MinecraftGame) {.impl: "minecraftgame_displayActiveDirectoryLoginDialog".} =
  discard

proc handleControllerTypeChanged(self: MinecraftGame) {.impl: "minecraftgame_handleControllerTypeChanged".} =
  self.input.onControllerTypeChanged(createConfig(self))

proc getUIMeasureStrategy(self: MinecraftGame): UIMeasureStrategy {.impl: "minecraftgame_getUIMeasureStrategy".} =
  self.uiMeasureStrategy

proc getCurrentLevelSummary(self: MinecraftGame): LevelSummary {.impl: "minecraftgame_getCurrentLevelSummary".} =
  var summaries: seq[LevelSummary]
  var level: Level
  if self.unka4 == nil:
    level = self.clientInstances[0].getServerDataConst().getLevel()
  else:
    level = self.unka4.minecraft.getLevel()
  if level != nil and level.hasLevelStorage():
    let path = level.getLevelStorageConst().getFullPath()
    ExternalFileLevelStorageSource.addLevelSummaryIfExists(summaries, path)
  if summaries.len == 0:
    summaries.setLen(1)
    construct(summaries[0])
  summaries[0]

proc getLocalServerLevel(self: MinecraftGame): Level {.impl: "minecraftgame_getLocalServerLevel".} =
  if self.unka4 == nil:
    return self.clientInstances[0].getServerDataConst().getLevel()
  self.unka4.minecraft.getLevel()

proc runRegionalOfferChecks(self: MinecraftGame) {.impl: "minecraftgame_runRegionalOfferChecks".} =
  discard

proc copyInternalSettingsFolderToExternalLocation(self: MinecraftGame) {.impl: "minecraftgame_copyInternalSettingsFolderToExternalLocation".} =
  discard

proc setupCommandParser(self: MinecraftGame) {.impl: "minecraftgame_setupCommandParser".} =
  var host = true
  if self.unka4 == nil:
    host = not self.clientInstances[0].getServerData().getLevel().isClientSide()
  let commands = self.clientInstances[0].getServerData().getCommands()
  ClientCommands.setupStandard(commands[], self, self.textures, self.levelArchiver[], self.clientInstances[0].getServerData().getGameMode(), host, self.activeDirectoryIdentity)
  self.clientInstances[0].holoInput.resetBaseFrameOfReference(1'f32, false)

proc onClientCreatedLevel(self: MinecraftGame, level: Level, localPlayer: LocalPlayer) {.impl: "minecraftgame_onClientCreatedLevel".} =
  level.addPlayer(localPlayer)
  self.clientInstances[0].getServerData().onClientCreatedLevel(level)

  self.clientInstances[0].getServerData().getNetworkHandler().getServerLocator().stopFindingServers()

proc getScreenNames(self: MinecraftGame): seq[string] {.impl: "minecraftgame_getScreenNames".} =
  self.screenStack[].getScreenNames()

proc getScreenName(self: MinecraftGame): string {.impl: "minecraftgame_getScreenName".} =
  self.screenStack[].getScreenName()

proc isInBedScreen(self: MinecraftGame): bool {.impl: "minecraftgame_isInBedScreen".} =
  if not self.screenChooser.isInBedScreen(self.screenStack[].getScreen()):
    return false
  self.screenStack[].getScheduledPopCount() == 0

proc getMobEffectsLayout(self: MinecraftGame): ptr MobEffectsLayout {.impl: "minecraftgame_getMobEffectsLayout".} =
  self.mobEffectsLayout

proc getUIDefRepo(self: MinecraftGame): pointer {.impl: "minecraftgame_getUIDefRepo".} =
  self.uiDefRepo

proc joinRealmFromInvite(self: MinecraftGame, a0: pointer) {.impl: "minecraftgame_joinRealmFromInvite".} =
  discard

proc joinRealmsGame(self: MinecraftGame, realmsWorld: RealmsWorld, a1: pointer) {.impl: "minecraftgame_joinRealmsGame".} =
  discard

proc joinMultiplayer(self: MinecraftGame, a0: SocialGameConnectionInfo, a1: bool) {.impl: "minecraftgame_joinMultiplayer".} =
  let self {.cursor.} = self
  var info = a0
  if int32(self.options.getDevConnectionQuality()) != 0:
    if info.connectionType == 0:
      info = SocialGameConnectionInfo(connectionType: 1, hostIp: info.hostIp, port: info.port, unkc: "",
        thirdParty: MinecraftGame.emptyThirdPartyInfo)
    let proxy = new(DebugUdpProxy)
    construct(proxy[], info.hostIp, uint16(info.port and 0xffff))
    let old = self.unkb4
    self.unkb4 = proxy
    if old != nil:
      destruct(old[])
    Options.mOptions[OptionID(0x61)].registerObserver(cast[pointer](self.unkb4), proc () {.closure, raises: [].} =
      self.unkb4[].setQuality(DevConnectionQuality(self.options.getDevConnectionQuality())))
    self.unkb4[].setQuality(DevConnectionQuality(self.options.getDevConnectionQuality()))
    info = SocialGameConnectionInfo(connectionType: info.connectionType, hostIp: self.unkb4[].getHost(),
      port: int32(self.unkb4[].getPort()), unkc: "", thirdParty: MinecraftGame.emptyThirdPartyInfo)
  let target = info
  self.setupClientGame(proc (ok: bool) {.closure, raises: [].} =
    if ok:
      var server = target
      var relay = MinecraftGame.noConnectionInfo
      discard self.clientInstances[0].getServerData().getNetworkHandler().connect(server, relay)
    else:

      self.screenChooser.setDisconnectScreen("disconnectionScreen.cantConnect", "", ""), a1)

proc returnJoinLobbyResultBasedOnPendingRealmsInvites(self: MinecraftGame) {.impl: "minecraftgame_returnJoinLobbyResultBasedOnPendingRealmsInvites".} =
  discard

proc setupClientGame(self: MinecraftGame, a0: proc (a0: bool) {.closure, raises: [].}, a1: bool) {.impl: "minecraftgame_setupClientGame".} =
  discard threadAtomicXchg8(addr self.unk248, 1)

  let mc = self.clientInstances[0].getServerData()
  let client = self.clientInstances[0]
  let serverId = client.getServerData().getNetworkHandler().getLocalNetworkId()
  let network = self.clientInstances[0].getServerData().getNetworkHandler()
  let sender = self.clientInstances[0].getServerData().getPacketSender()
  let handler = newLegacyClientNetworkHandler(client, serverId, network, sender, self.localKeys, self.soundEngine,
    self.localCertificate, self.clientInstances[0].getServerData().getCommands()[])
  mc.startClientGame(handler)
  a0(true)

proc refreshEntitlements(self: MinecraftGame) {.impl: "minecraftgame_refreshEntitlements".} =
  self.resourcePackRepository.refreshPacks()

proc getDevConsoleLogger(self: MinecraftGame): ptr DevConsoleLogger {.impl: "minecraftgame_getDevConsoleLogger".} =
  self.devConsoleLogger

proc setupLevelRendering(self: MinecraftGame, level: Level, entity: Entity) {.impl: "minecraftgame_setupLevelRendering".} =
  for client in self.clientInstances:
    client.setCameraTargetEntity(entity)
  self.gameRenderer.setLevel(level, entity.getDimension())
  level.addListener(self.levelListener)
  let player = self.clientInstances[0].getLocalPlayer()
  let client = self.clientInstances[0]
  let oldRenderer = self.levelRenderer
  self.levelRenderer = newLevelRenderer(client, level, self.options, self.textures, self.terrainAtlas, player,
    self.clientInstances[0].getHoloInput(), self.gameRenderer, self.font, self.soundEngine, self.geometryGroup,
    self.soundEngine.getSounds())
  if oldRenderer != nil:
    oldRenderer.destruct()
  self.gameRenderer.setLevelRenderer(level, self.levelRenderer, entity.getDimension())

proc onMobEffectsChange(self: MinecraftGame) {.impl: "minecraftgame_onMobEffectsChange".} =
  self.input.onMobEffectsChanged(self.mobEffectsLayout[])

proc getGeometryGroup(self: MinecraftGame): GeometryGroup {.impl: "minecraftgame_getGeometryGroup".} =
  self.geometryGroup

proc getSkinGeometryGroup(self: MinecraftGame): SkinGeometryGroup {.impl: "minecraftgame_getSkinGeometryGroup".} =
  self.skinGeometryGroup

proc getDownloadMonitor(self: MinecraftGame): ptr DownloadMonitor {.impl: "minecraftgame_getDownloadMonitor".} =
  self.downloadMonitor

proc getOfferRepository(self: MinecraftGame): pointer {.impl: "minecraftgame_getOfferRepository".} =
  self.offerRepository

proc getStoreCatalog(self: MinecraftGame): pointer {.impl: "minecraftgame_getStoreCatalog".} =
  self.storeCatalog

proc getResourcePackDownloadManager(self: MinecraftGame, a0: string): ResourcePackFileDownloaderManager {.impl: "minecraftgame_getResourcePackDownloadManager".} =
  self.clientInstances[0].getServerDataConst().getNetworkHandlerConst().getResourcePackDownloadManager(a0)

proc getClientRandomId(self: MinecraftGame): int64 {.impl: "minecraftgame_getClientRandomId".} =
  cast[int64](self.clientRandomId)

proc sendLocalMessage(self: MinecraftGame, a0: string, a1: string) {.impl: "minecraftgame_sendLocalMessage".} =
  self.guiData.addMessage(a0, a1, 200, false, false)

proc getPrimaryLocalPlayerConst(self: MinecraftGame): LocalPlayer {.impl: "minecraftgame_getPrimaryLocalPlayerConst".} =
  self.clientInstances[0].getLocalPlayer()

proc setPrimaryLocalPlayer(self: MinecraftGame, localPlayer: LocalPlayer) {.impl: "minecraftgame_setPrimaryLocalPlayer".} =
  self.clientInstances[0].setPlayer(localPlayer)

proc getMinecraft(self: MinecraftGame): Minecraft {.impl: "minecraftgame_getMinecraft".} =
  self.clientInstances[0].getServerData()

proc setPrimaryCameraEntity(self: MinecraftGame, entity: Entity) {.impl: "minecraftgame_setPrimaryCameraEntity".} =
  self.clientInstances[0].setCameraEntity(entity)

proc getPrimaryCameraTargetEntity(self: MinecraftGame): Entity {.impl: "minecraftgame_getPrimaryCameraTargetEntity".} =
  self.clientInstances[0].getCameraTargetEntity()

proc setPrimaryCameraTargetEntity(self: MinecraftGame, entity: Entity) {.impl: "minecraftgame_setPrimaryCameraTargetEntity".} =
  self.clientInstances[0].setCameraTargetEntity(entity)

proc setSuspendInput(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_setSuspendInput".} =
  self.input.setSuspendInput(a0)

proc setDisableInput(self: MinecraftGame, a0: bool) {.impl: "minecraftgame_setDisableInput".} =
  self.input.setDisableInput(a0)

proc resetInput(self: MinecraftGame) {.impl: "minecraftgame_resetInput".} =
  self.input.clearInputDeviceQueues()

proc refocusMouse(T: typedesc[MinecraftGame]) {.impl: "minecraftgame_refocusMouse".} =
  if not AppPlatform.singleton().getPointerFocus():
    AppPlatform.singleton().setPointerFocus(true)
    AppPlatform.singleton().hideMousePointer()

proc useController(self: MinecraftGame): bool {.impl: "minecraftgame_useController".} =
  let mode = int32(self.input.getCurrentInputMode())
  if uint32(mode) - 3'u32 < 2'u32:
    return true
  self.clientInstances[0].holoInput.forceControllerUsage()

proc getDpadScale(self: MinecraftGame): ref PixelCalc {.impl: "minecraftgame_getDpadScale".} =
  self.dpadScale

proc initFoliageAndBlockTextureTessellator(self: MinecraftGame) {.impl: "minecraftgame_initFoliageAndBlockTextureTessellator".} =
  let none: proc () {.closure, raises: [].} = nil
  let images = new HashMap[ResourceLocation, ptr MceImageBuffer]
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x100), @[ResourceLoadType(0x80), ResourceLoadType(0x10)], none,
    proc () {.closure, raises: [].} =
      BlockTextureTessellator.clearRegisteredUVs()
      for id in 0 ..< 256:
        let graphics = BlockGraphics.mBlocks[id]
        if graphics == nil:
          continue
        let shape = int32(graphics.getBlockShape())
        if shape notin [7'i32, 14, 28, 0x28, 0x41, 0x42]:
          continue
        for face in Facing.ALL_FACES:
          let variants = int32(graphics.getAtlasItem(face).uvs.len)
          var variant = 0'i32
          while variant < variants:
            let variations = graphics.getTextureVariations(face, variant)
            for uv in variations:
              if uv.sourceFile notin images[]:
                let image = self.textures.getTexturePair(uv.sourceFile).textureData.getImage(0)
                images[].emplace(uv.sourceFile, image)
            inc variant)
  self.resourceLoadManager[].loadResource(ResourceLoadType(0x40000000), ResourceLoadType(0x100),
    proc () {.closure, raises: [].} =
      for location, image in images[].pairs:
        BlockTextureTessellator.generateUV(location, image[]), none)

proc createDynamicTextures(self: MinecraftGame) {.impl: "minecraftgame_createDynamicTextures".} =
  TickingTextureFactory.createDynamicTextures(self.terrainAtlas, self.textures)
  const sizes = [(0x10'i32, 0x10'i32), (0x40'i32, 0x40'i32), (0x10'i32, 0x100'i32)]
  for index in 0 ..< 3:
    if not self.textures.isLoaded(MceTextureGroup.getLocationFor(DynamicTexture(index))):
      self.textures.addEmptyTexture(MceTextureGroup.getLocationFor(DynamicTexture(index)), sizes[index][0], sizes[index][1])

proc destroyDynamicTextures(self: MinecraftGame) {.impl: "minecraftgame_destroyDynamicTextures".} =
  self.textures.removeTickingTextures()

proc setKeyboardForcedHeight(self: MinecraftGame, a0: float32) {.impl: "minecraftgame_setKeyboardForcedHeight".} =
  self.keyboardManager.setForcedHeight(GuiData.getInvGuiScale() * a0)
  let screen = self.screenStack[].getScreen()
  screen.onSetKeyboardHeight(self.keyboardManager.getKeyboardHeight())

proc canActivateKeyboard(self: MinecraftGame): bool {.impl: "minecraftgame_canActivateKeyboard".} =
  if self.keyboardManager.isFullScreenKeyboard():
    if self.unka4 == nil:
      if self.clientInstances[0].getLevel() != nil:
        return false
    else:
      let level = self.unka4.minecraft.getLevel()
      if level != nil and level.getNumRemotePlayers() > 1:
        return false
  MinecraftKeyboardManager_canActivateKeyboard(self.keyboardManager)

proc allowPicking(self: MinecraftGame): bool {.impl: "minecraftgame_allowPicking".} =
  self.input.allowPicking()

proc getForceMonoscopic(self: MinecraftGame): int32 {.impl: "minecraftgame_getForceMonoscopic".} =
  if self.clientInstances[0].getLevelConst() != nil:
    if self.screenStack[].getScreen().isShowingMenu() and self.clientInstances[0].isRealityFullVRMode():
      return 1
  0

proc getServerNetworkHandler(self: MinecraftGame): ServerNetworkHandler {.impl: "minecraftgame_getServerNetworkHandler".} =
  result = self.clientInstances[0].getServerData().getServerNetworkHandler()
  if result == nil:
    if self.unka4 != nil:
      let server = self.unka4.minecraft
      if server != nil:
        result = server.getServerNetworkHandler()

proc getActiveDirectoryIdentity(self: MinecraftGame): ptr ActiveDirectoryIdentity {.impl: "minecraftgame_getActiveDirectoryIdentity".} =
  self.activeDirectoryIdentity

proc isInGame(self: MinecraftGame): bool {.impl: "minecraftgame_isInGame".} =
  if self.screenStack[].isEmpty():
    return false
  not self.screenStack[].getScreen().isShowingMenu()

proc isStartingGame(self: MinecraftGame): bool {.impl: "minecraftgame_isStartingGame".} =
  self.unk248

proc initializeTrialWorld(self: MinecraftGame, player: Player) {.impl: "minecraftgame_initializeTrialWorld".} =
  discard

proc onUserSignin(self: MinecraftGame) {.impl: "minecraftgame_onUserSignin".} =
  discard

proc onUserSignout(self: MinecraftGame) {.impl: "minecraftgame_onUserSignout".} =
  discard

proc isUserSignedIn(self: MinecraftGame): bool {.impl: "minecraftgame_isUserSignedIn".} =
  false

proc onPushNotificationReceived(self: MinecraftGame, pushNotificationMessage: PushNotificationMessage) {.impl: "minecraftgame_onPushNotificationReceived".} =
  self.toastManager[].pushNotificationReceived(pushNotificationMessage)

proc colormapLocation(name: string): ResourceLocation =
  ResourceLocation(path: "textures/colormap/" & name, fileSystem: ResourceFileSystem(0), unk8: "")

proc updateFoliageColors(self: MinecraftGame) {.impl: "minecraftgame_updateFoliageColors".} =
  let foliage = self.textures.getTexturePair(colormapLocation("foliage"))
  let evergreen = self.textures.getTexturePair(colormapLocation("evergreen"))
  let birch = self.textures.getTexturePair(colormapLocation("birch"))
  let swampFoliage = self.textures.getTexturePair(colormapLocation("swamp_foliage"))
  let swampGrass = self.textures.getTexturePair(colormapLocation("swamp_grass"))
  let grass = self.textures.getTexturePair(colormapLocation("grass"))
  FoliageColor.setFoliageColorPalette(foliage.textureData)
  FoliageColor.setFoliageEvergreenColorPalette(evergreen.textureData)
  FoliageColor.setFoliageBirchColorPalette(birch.textureData)
  FoliageColor.setFoliageSwampColorPalette(swampFoliage.textureData)
  FoliageColor.setSwampGrassColorPalette(swampGrass.textureData)
  FoliageColor.setGrassColorPalette(grass.textureData)
  self.textures.unloadTexture(colormapLocation("foliage"))
  self.textures.unloadTexture(colormapLocation("evergreen"))
  self.textures.unloadTexture(colormapLocation("birch"))
  self.textures.unloadTexture(colormapLocation("swamp_foliage"))
  self.textures.unloadTexture(colormapLocation("swamp_grass"))
  self.textures.unloadTexture(colormapLocation("grass"))

proc onActiveResourcePacksChanged(self: MinecraftGame, resourcePackManager: ResourcePackManager) {.impl: "minecraftgame_onActiveResourcePacksChangedV2".} =
  self.onActiveResourcePacksChanged(resourcePackManager, false, 0'i64)

proc onLanguageSubpacksChanged(self: MinecraftGame) {.impl: "minecraftgame_onLanguageSubpacksChanged".} =
  var loaded: seq[ResourceLocation]
  let glyphs = Font.getGlyphLocations()
  for location in glyphs[]:
    if self.textures.isLoaded(location):
      loaded.add location
  self.textures.loadListAsync(ResourceLoadType(0x40), loaded, true)

proc onVanillaPackDownloadComplete(self: MinecraftGame) {.impl: "minecraftgame_onVanillaPackDownloadComplete".} =
  self.resourcePackRepository.updateVanillaPacks()
  let vr = self.clientInstances[0].holoInput.isVRMode()
  self.buildVanillaClientStack(true, vr)

proc handleLicenseChanged(self: MinecraftGame) {.impl: "minecraftgame_handleLicenseChanged".} =
  self.screenStack[].handleLicenseChanged()
  if self.clientInstances[0].getLevel() != nil:
    MinecraftEventing.fireEventSetValidForAchievements(self.clientInstances[0].getLocalPlayer(), true)

proc requestScreenshot(self: MinecraftGame, screenshotOptions: ScreenshotOptions) {.impl: "minecraftgame_requestScreenshot".} =
  if not self.clientInstances[0].holoInput.isVRMode():
    let player = self.clientInstances[0].getLocalPlayer()
    if player != nil:
      var buffer = MceImageBuffer(description: initMceImageDescription(0'u32, 0'u32, MceTextureFormat(0), 1'u32, false))
      player.getLevel().takePicture(buffer, player, player, screenshotOptions)

proc handleIdentityGained(self: MinecraftGame) {.impl: "minecraftgame_handleIdentityGained".} =
  self.screenStack[].getScreen().handleIdentityGained()

proc handleIdentityLost(self: MinecraftGame) {.impl: "minecraftgame_handleIdentityLost".} =
  self.screenStack[].getScreen().handleIdentityLost()

proc composeScreenshot(self: MinecraftGame, mceImageBuffer: var MceImageBuffer, screenshotOptions: ScreenshotOptions): int32 {.impl: "minecraftgame_composeScreenshot".} =
  var path = ""
  if self.clientInstances[0].getLevel() != nil and screenshotOptions.unk15:
    path = self.clientInstances[0].getLevel().getScreenshotsFolder()
    if not McFile.exists(path):
      if not McFile.createFolder(path):
        return 0
  if screenshotOptions.unk10.len == 0:
    var tm: LibcTm
    discard libcLocaltime(libcTime(), tm)
    MinecraftGame.screenshotStampCounter = MinecraftGame.screenshotStampCounter + 1

    path.add Util.format("%d-%02d-%02d_%02d.%02d[%02d]", [fmtArg(tm.year + 0x76c), fmtArg(tm.mon + 1), fmtArg(tm.mday),
      fmtArg(tm.hour), fmtArg(tm.min), fmtArg(tm.sec), fmtArg(MinecraftGame.screenshotStampCounter)])
  else:
    path.add screenshotOptions.unk10
  if not screenshotOptions.unk14:
    var taken = McFile.exists(path & ".png")
    if not taken:
      taken = McFile.exists(path & ".jpeg")
    if taken:
      MinecraftGame.screenshotNameCounter = MinecraftGame.screenshotNameCounter + 1
      path.add Util.format("_%d", [fmtArg(MinecraftGame.screenshotNameCounter)])
  if not screenshotOptions.unkc:
    var saved: bool
    if not screenshotOptions.unk0:
      path.add ".png"
      saved = ImageUtils.savePNG(mceImageBuffer, path)
    else:
      let aspect = float32(screenshotOptions.unk4) / float32(screenshotOptions.unk8)
      let width = mceImageBuffer.getImageDescription().width
      let height = mceImageBuffer.getImageDescription().height
      let difference = float32(-float64(width)) / float32(float64(height)) + aspect
      if abs(difference) > 1.1920928955078125e-07'f32:
        var cropWidth = mceImageBuffer.getImageDescription().width
        var cropHeight = mceImageBuffer.getImageDescription().height
        if difference > 0'f32:
          cropHeight = uint32(ftoi64(ceil(float32(float64(cropWidth)) / aspect)) and 0xffffffff'i64)
        else:
          cropWidth = uint32(ftoi64(ceil(float32(float64(cropHeight)) * aspect)) and 0xffffffff'i64)
        if not ImageUtils.cropImage(mceImageBuffer, cropWidth, cropHeight, true):
          return 0
      path.add ".jpeg"
      saved = ImageUtils.saveJPEG(mceImageBuffer, path, 0x5a'i32)
    if not saved:
      return 0
  else:
    var side = mceImageBuffer.getImageDescription().width
    let height = mceImageBuffer.getImageDescription().height
    if height < side:
      side = height
    if not ImageUtils.cropImage(mceImageBuffer, side, side, true):
      return 0
    var frame = Resource.loadTexture(ResourceLocation(path: "textures/gui/newgui/portfolio/screenshot_frame",
      fileSystem: ResourceFileSystem(0), unk8: ""))
    let frameImage = frame.getImage(0'u32)
    var failed = true
    var framed = true
    if not frameImage[].isEmpty():
      framed = false
      if ImageUtils.scaleImage(frameImage[], mceImageBuffer.getImageDescription().width,
          mceImageBuffer.getImageDescription().height):
        framed = ImageUtils.overlayImage(mceImageBuffer, frameImage[], nil)
    if framed:
      path.add ".jpeg"
      failed = not ImageUtils.saveJPEG(mceImageBuffer, path, 0x5a'i32)
    if failed:
      return 0

  1

proc captureScreenAsImage(self: MinecraftGame, mceImageBuffer: var MceImageBuffer): bool {.impl: "minecraftgame_captureScreenAsImage".} =
  var pixels: seq[uint8]
  var width, height: int32
  result = MceRenderContextImmediate.get()[].captureScreenAsRGB(pixels, width, height)
  if result:
    var description: MceImageDescription
    construct(description, cast[uint32](width), cast[uint32](height), MceTextureFormat(0x74), 1'u32, false)
    mceImageBuffer.allocateStorage(description)
    let target = cast[ptr UncheckedArray[uint8]](mceImageBuffer.get(0'u32))
    let size = int(description.getStorageSize())

    let count = min(size, pixels.len)
    if count > 0:
      copyMem(target, unsafeAddr pixels[0], count)
