import api

proc construct(self: var ServerInstance, app: IMinecraftApp, whitelist: var Whitelist, opsList: var OpsList, filePathManager: ptr FilePathManager, maxPlayerIdleTime: int64, a5: string, a6: string, a7: string, a8: string, a9: string, settings: LevelSettings, api: MinecraftApiApi, a12: int32, a13: bool, a14: int32, a15: int32, a16: int32, a17: bool, a18: seq[string], a19: string, a20: bool, uuid: MceUUID, eventing: MinecraftEventing, resourcePackRepository: ResourcePackRepository, resourcePackManager: ResourcePackManager, clientResourcePackManager: ResourcePackManager) {.impl: "serverinstance_construct".} =
  self.whitelist = addr whitelist
  self.api = api
  self.app = app
  self.minecraft = nil
  if ServerInstance.nullSkinInfoFactory.createSkin == nil:

    ServerInstance.nullSkinInfoFactory.createSkin = proc (): SkinInfoData {.closure, raises: [].} =
      newServerSkinInfoData()
  self.minecraft = newMinecraft(app, ServerInstance.nullGameCallbacks, ServerInstance.nullSkinInfoFactory, ServerInstance.nullSoundPlayer, api, whitelist, opsList, filePathManager, maxPlayerIdleTime, eventing)
  let report = resourcePackRepository.getPackLoadingReport()
  if report != nil:
    self.minecraft.getResourceLoader().setPackSourceReport(report[])
  if clientResourcePackManager != nil:
    for i in 0'i32 .. 4'i32:
      let source = clientResourcePackManager.getStack(ResourcePackStackType(i))
      let copy = ResourcePackStack()
      copy.stack = source.stack
      self.minecraft.getResourceLoader().setStack(copy, ResourcePackStackType(i), false)
    self.minecraft.getResourceLoader().handlePendingStackChanges()
  if a20:
    let path = McFile.cleanPath(self.minecraft.getLevelSource().getBasePath() & "/" & a5)
    var file = path & "/world_resource_packs.json"
    let resourceStream = fstreamOpen(file, 0x18)
    let resourceStack = ResourcePackStack.deserialize(resourceStream, resourcePackRepository)
    resourcePackManager.setStack(resourceStack, ResourcePackStackType(1), true)
    file = path & "/world_behavior_packs.json"
    let behaviorStream = fstreamOpen(file, 0x18)
    let behaviorStack = ResourcePackStack.deserialize(behaviorStream, resourcePackRepository)
    self.minecraft.getResourceLoader().setStack(behaviorStack, ResourcePackStackType(2), true)
    let vanillaStack = ResourcePackStack()
    vanillaStack.add(resourcePackRepository.unk1c, resourcePackRepository, false)
    self.minecraft.getResourceLoader().setStack(vanillaStack, ResourcePackStackType(4), true)
    self.minecraft.initAsDedicatedServer()
    fstreamDestroy(behaviorStream)
    fstreamDestroy(resourceStream)
  else:
    self.minecraft.init(true)
  Biome.refreshBiomes(settings.getSeed())
  let storage = self.minecraft.getLevelSource().createLevelStorage(a5, a7, a8)
  self.levelStorage = storage
  var state: LevelStorageState
  if storage != nil:
    state = storage.getState()
  else:
    state = LevelStorageState(code: 6, message: "")
  eventing.fireEventStorage(state.code, state.message)
  discard self.api.restart(true, a5)
  self.api.discoverInstalledPlugins()
  self.api.loadSelectedPlugins()
  self.api.initializeLoadedPlugins()

  let level = newServerLevel(ServerInstance.nullSoundPlayer, storage, a6, settings, eventing, self.minecraft.getResourceLoader(), resourcePackManager, self.minecraft.getStructureManager()[], self.minecraft.getCommands()[])
  level.getLevelData().setIsEduLevel(self.app.isEduMode())
  let gameMode = self.minecraft.createGameMode(settings.getGameType(), level)
  var packKeys: HashMap[PackIdVersion, string]

  var maxConnections = SharedConstants.NetworkDefaultMaxConnections -% a16
  if maxConnections <= 0:
    maxConnections = 1
  # the client has no level when it starts the embedded server
  let advertise = if a20: a13 else: level.isMultiplayerGame() and level.hasLANBroadcast()
  self.minecraft.hostMultiplayer(a9, level, gameMode, nil, uuid, nil, a12, true, advertise, a17, a18, a19, a14, a15, a16, maxConnections, packKeys)

proc stop(self: var ServerInstance) {.impl: "serverinstance_stop".} =
  discard self.api.restart(false, "")
  self.api.discoverInstalledPlugins()
  self.api.loadSelectedPlugins()
  self.api.initializeLoadedPlugins()

proc destruct(self: var ServerInstance) {.impl: "serverinstance_destruct".} =
  self.stop()
  if self.minecraft != nil:
    self.minecraft.destruct()
  self.minecraft = nil

proc update(self: var ServerInstance) {.impl: "serverinstance_update".} =
  discard self.minecraft.update()
