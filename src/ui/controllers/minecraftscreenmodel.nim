import api
from std/strutils import find
import core/util/jsontext
import game/components/componentstypes

proc construct(self: MinecraftScreenModel, game: MinecraftGame, client: ClientInstance) {.impl: "minecraftscreenmodel_construct".} =
  self.game = game
  self.client = client
  self.dirty = false
  self.emptySkinPackModel = initSkinPackModel()

  self.patchNotesModel = nil
  self.worldSeedCatalogModel = nil
  self.skinPackCollections = @[]
  self.skinPreviewIndex = -1
  self.resourcePackDownloadingState = 0x100
  self.worldTemplateManager = game.getWorldTemplateManager()
  self.clientModel = newClientInstanceModel(client)

  self.worldFileDownloadManager = nil
  self.worldFileUploadManager = nil

proc destruct(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_destruct".} = discard

proc handleHideGuiButtonPress(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_handleHideGuiButtonPress".} =
  let options = self.client.getOptions()
  options.setHideGui(not self.game.getOptions().getHideGui())

proc getNameRegistry(self: MinecraftScreenModel): ref NameRegistry {.impl: "minecraftscreenmodel_getNameRegistry".} =
  self.client.getInput().getNameRegistry()

proc cancelJoinGame(self: MinecraftScreenModel, state: LoadingState) {.impl: "minecraftscreenmodel_cancelJoinGame".} =
  self.game.getEventing().fireEventJoinCanceled(state)
  self.game.leaveGame(true)

proc leaveScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_leaveScreen".} = self.client.getScreenChooser().schedulePopScreen(1)

proc navigateToCoinPurchaseScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToCoinPurchaseScreen".} = discard

proc navigateToCreateNewWorldFromTemplateScreen(self: MinecraftScreenModel, summary: LevelSummary) {.impl: "minecraftscreenmodel_navigateToCreateNewWorldFromTemplateScreen".} =
  self.client.getScreenChooser().pushCreateWorldFromTemplateScreen(summary)

proc navigateToWorldTemplateScreen(self: MinecraftScreenModel, a0: WorldTemplateInfo) {.impl: "minecraftscreenmodel_navigateToWorldTemplateScreen".} =
  if a0 == nil:
    self.client.getScreenChooser().schedulePopScreen(1)
    return
  let basePath = self.client.getServerData().getLevelSource().getBasePath()
  let uniquePath = McFile.createUniquePathFromSeed(basePath, proc (seed: int32): string {.closure, raises: [].} =
    Level.createUniqueLevelID(seed))
  let premium = a0.getPackManifest().isPremium()
  let name = I18n.get(a0.getPackManifest().getName())
  let packId = a0.getPackManifest().getIdentity().id.asString()
  let weakSelf = weak(self)
  let chooser = self.game.getScreenChooser()
  let location = a0.getPackManifest().getLocation()
  let fromArchive = int8(a0.getPackManifest().getManifestOrigin()) == 1
  chooser.pushFileCopyProgressScreen("progressScreen.message.initiatingTemplate", location, fromArchive, uniquePath, false, proc (success: bool) {.closure, raises: [].} =
    let model = weakSelf.lock()
    if model == nil:
      return
    if not success:
      model.client.getScreenChooser().schedulePopScreen(1)
      return

    discard McFile.deleteFile(uniquePath & "/" & PackManifestFactory.MANIFEST_PATH)
    var summaries: seq[LevelSummary]
    ExternalFileLevelStorageSource.addLevelSummaryIfExists(summaries, uniquePath)
    if summaries.len != 0:
      let levelData = model.client.getServerData().getLevelSource().getLevelData(summaries[0].id)
      if premium:
        levelData.setPremiumTemplatePackId(packId)
      levelData.setLevelName(name)
      model.saveLevelData(summaries[0].id, levelData)
      model.client.getScreenChooser().schedulePopScreen(1)
      model.client.getScreenChooser().pushCreateWorldFromTemplateScreen(summaries[0]))

proc navigateToCreateWorldScreen(self: MinecraftScreenModel, fromTemplate: bool) {.impl: "minecraftscreenmodel_navigateToCreateWorldScreen".} =
  self.client.getScreenChooser().pushWorldTemplateScreen(fromTemplate)

proc navigateToCreateNewWorldFromScratchScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToCreateNewWorldFromScratchScreen".} =
  self.client.getScreenChooser().pushCreateWorldScreen()

proc navigateToCreateWorldUpsellScreen(self: MinecraftScreenModel, a0: bool, a1: string) {.impl: "minecraftscreenmodel_navigateToCreateWorldUpsellScreen".} =
  discard

proc navigateToCreateRealmUpsellScreen(self: MinecraftScreenModel, a0: bool, a1: string) {.impl: "minecraftscreenmodel_navigateToCreateRealmUpsellScreen".} =
  discard

proc navigateToDisconnectScreen(self: MinecraftScreenModel, title: string, message: string) {.impl: "minecraftscreenmodel_navigateToDisconnectScreen".} =
  self.client.getScreenChooser().setDisconnectScreen(title, message, "")

proc navigateToGamePlayScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToGamePlayScreen".} = self.client.getScreenChooser().setGameplayScreen()

proc navigateToInventoryScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToInventoryScreen".} = ClientInputCallbacks.handleInventoryButtonPress(self.client)

proc navigateToStartScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToStartScreen".} = self.client.getScreenChooser().setStartMenuScreen()

proc navigateToPlayScreen(self: MinecraftScreenModel, tab: PlayScreenDefaultTab) {.impl: "minecraftscreenmodel_navigateToPlayScreen".} =
  self.client.getScreenChooser().pushPlayScreen(tab)

proc navigateToOptionsScreen(self: MinecraftScreenModel, tab: SettingsTabIndex, a1: bool) {.impl: "minecraftscreenmodel_navigateToOptionsScreen".} =
  self.client.getScreenChooser().pushOptionsScreen(tab, a1)

proc navigateToLeaveLevelScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToLeaveLevelScreen".} =
  if self.client.getLocalServerLevel().hasLevelStorage():
    var options = ScreenshotOptions(unk0: true, unk4: 0x10, unk8: 9, unkc: false, unk14: false, unk15: true, unk16: true)
    options.unk10 = self.client.getLocalServerLevel().getLevelStorage().getFullPath() & "/world_icon"
    options.unk14 = true
    options.unk15 = false
    self.client.requestScreenshot(options)
  self.client.getScreenChooser().setLeaveLevelScreen()

proc navigateToPurchaseOfferScreen(self: MinecraftScreenModel, item: var StoreCatalogItemModel, origin: StoreNavigationOrigin) {.impl: "minecraftscreenmodel_navigateToPurchaseOfferScreen".} =
  discard

proc getSkinPackModelByUUID(self: MinecraftScreenModel, ids: seq[MceUUID]): ptr SkinPackModel {.impl: "minecraftscreenmodel_getSkinPackModelByUUID".} =
  self.buildSkinPackCollection()
  for info in self.skinPackCollections.mitems:
    for id in ids:
      let index = info.idToIndex.getPtr(id.asString())
      if index != nil:
        return addr info.packs[index[]]
  addr self.emptySkinPackModel

proc navigateToPurchaseOfferScreen(self: MinecraftScreenModel, productId: string, origin: StoreNavigationOrigin) {.impl: "minecraftscreenmodel_navigateToPurchaseOfferScreenV2".} =
  discard

proc navigateToModalProgressScreen(self: MinecraftScreenModel, title: string, handler: ProgressHandler, a2: bool) {.impl: "minecraftscreenmodel_navigateToModalProgressScreen".} =
  self.client.getScreenChooser().pushModalProgressScreen(title, handler, false, a2)

proc navigateToPurchaseOfferScreen(self: MinecraftScreenModel, packId: MceUUID, origin: StoreNavigationOrigin) {.impl: "minecraftscreenmodel_navigateToPurchaseOfferScreenV3".} =
  discard

proc navigateToSkinPackUpsellScreen(self: MinecraftScreenModel, packName: string, skinIndex: int32, origin: StoreNavigationOrigin) {.impl: "minecraftscreenmodel_navigateToSkinPackUpsellScreen".} =
  discard

proc navigateToSkinPickerScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToSkinPickerScreen".} = self.client.getScreenChooser().pushSkinPickerScreen()

proc navigateToStoreHomeScreen(self: MinecraftScreenModel, a0: string) {.impl: "minecraftscreenmodel_navigateToStoreHomeScreen".} =
  discard

proc navigateToStoreItemListScreen(self: MinecraftScreenModel, a0: string, a1: string, a2: string) {.impl: "minecraftscreenmodel_navigateToStoreItemListScreen".} =
  discard

proc navigateToThirdPartyStoreScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToThirdPartyStoreScreen".} = discard

proc navigateToInviteScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToInviteScreen".} = discard

proc navigateToXblFirstLaunchScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToXblFirstLaunchScreen".} = discard

proc navigateToConvertPurchasesToXBLScreen(self: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_navigateToConvertPurchasesToXBLScreen".} =
  discard

proc navigateToXblOptionalSignInScreen(self: MinecraftScreenModel, a0: string, a1: string, a2: string, a3: string, callback: proc () {.closure, raises: [].}) {.impl: "minecraftscreenmodel_navigateToXblOptionalSignInScreen".} =
  discard

proc navigateToLanguageScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToLanguageScreen".} = self.client.getScreenChooser().pushLanguageScreen()

proc navigateToPortfolioScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToPortfolioScreen".} = self.client.getScreenChooser().pushPortfolioScreen()

proc openUriLink(self: MinecraftScreenModel, uri: string) {.impl: "minecraftscreenmodel_openUriLink".} =
  AppPlatform.singleton().launchUri(uri)

proc navigateToMakeInfiniteScreen(self: MinecraftScreenModel, summary: LevelSummary, version: StorageVersion) {.impl: "minecraftscreenmodel_navigateToMakeInfiniteScreen".} =
  self.client.getScreenChooser().pushMakeInfiniteScreen(summary, version)

proc navigateToManifestValidationScreen(self: MinecraftScreenModel, location: ResourceLocation, item: PackContentItem) {.impl: "minecraftscreenmodel_navigateToManifestValidationScreen".} =
  let chooser = self.client.getScreenChooser()
  chooser.pushManifestValidationScreen(self.game.getPackManifestFactory()[], location, location.path, true, item)

proc navigateToMashupScreen(self: MinecraftScreenModel, data: var MashupData, origin: StoreNavigationOrigin) {.impl: "minecraftscreenmodel_navigateToMashupScreen".} =
  discard

proc navigateToDevConsole(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToDevConsole".} =
  if not self.client.getScreenStack()[].isOnScreenStack("dev_console_screen"):
    self.client.getScreenChooser().pushDevConsole()

proc navigateToPatchNotesScreen(self: MinecraftScreenModel, model: ref PatchNotesModel) {.impl: "minecraftscreenmodel_navigateToPatchNotesScreen".} =
  discard

proc getPatchNotesModel(self: MinecraftScreenModel): ptr PatchNotesModel {.impl: "minecraftscreenmodel_getPatchNotesModel".} = self.patchNotesModel

proc navigateToSafeZoneScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToSafeZoneScreen".} = self.game.getScreenChooser().pushSafeZoneScreen()

proc hasPendingScreenPop(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_hasPendingScreenPop".} = self.game.hasPendingScreenPop()

proc startLocalServer(self: MinecraftScreenModel, summary: LevelSummary) {.impl: "minecraftscreenmodel_startLocalServer".} =
  if not summary.isNetworkCompatible():
    self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.futureVersion")
  elif not summary.isEditionCompatible():
    self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.editionMismatch")
  else:
    self.game.getEventing().fireEventStartWorld(MinecraftEventingNetworkType(0), "")
    let contentId = summary.unk34
    var key = ""
    if contentId.len == 0 or self.getContentKey(contentId, key):
      self.game.startLocalServer(summary.id, summary.name, contentId, key, initLevelSettings())

proc fireEventStartWorld(self: MinecraftScreenModel, networkType: MinecraftEventingNetworkType, a1: string) {.impl: "minecraftscreenmodel_fireEventStartWorld".} =
  self.game.getEventing().fireEventStartWorld(networkType, a1)

proc getContentKey(self: MinecraftScreenModel, contentId: string, key: var string): bool {.impl: "minecraftscreenmodel_getContentKey".} =
  key = ""
  true

proc startLocalServer(self: MinecraftScreenModel, levelName: string, settings: LevelSettings) {.impl: "minecraftscreenmodel_startLocalServerV2".} =
  var name = Util.stringTrim(levelName)
  if name.len == 0:
    name = I18n.get("createWorldScreen.defaultName")
  let levelId = Level.createUniqueLevelID(0)
  self.game.getEventing().fireEventWorldGenerated(levelId, settings, false)
  self.game.startLocalServer(levelId, name, "", "", settings)

proc getWorldLoadingState(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getWorldLoadingState".} =
  let player = self.client.getLocalPlayer()
  if player == nil: 0'i32 else: player.getLoadingState()

proc getLoadingProgress(self: MinecraftScreenModel): float32 {.impl: "minecraftscreenmodel_getLoadingProgress".} =
  let player = self.client.getLocalPlayer()
  result = 0'f32
  if player != nil:
    let f = player.getPreloadingProgress() * 100'f32

    result = if 100'f32 < f: 100'f32 else: maxss(0'f32, f)

proc getLevelData(self: MinecraftScreenModel): LevelData {.impl: "minecraftscreenmodel_getLevelData".} =
  let id = self.client.getLevel().getLevelId()
  self.client.getServerData().getLevelSource().getLevelData(id)

proc getLevelData(self: MinecraftScreenModel, levelId: string): LevelData {.impl: "minecraftscreenmodel_getLevelDataV2".} =
  self.client.getServerData().getLevelSource().getLevelData(levelId)

proc getEntitlementManager(self: MinecraftScreenModel): ptr EntitlementManager {.impl: "minecraftscreenmodel_getEntitlementManager".} =
  self.game.getEntitlementManager()

proc saveLevelData(self: MinecraftScreenModel, a0: string, a1: LevelData) {.impl: "minecraftscreenmodel_saveLevelData".} =
  let oldData = self.client.getServerData().getLevelSource().getLevelData(a0)
  let oldGameType = oldData.getGameType()
  let newGameType = a1.getGameType()
  self.client.getServerData().getLevelSource().setLevelData(a0, a1)
  var contentKey = ""
  discard self.getContentKey(a1.getPremiumTemplatePackId(), contentKey)
  let source = self.client.getServerData().getLevelSource()
  let storage = source.createLevelStorage(a0, a1.getPremiumTemplatePackId(), contentKey)
  let state = storage.getState()
  if state.code == 0:
    let creativeMode = int32(a1.getGameType()) == 1
    let keys = storage.loadAllPlayerIDs()
    for key in keys:
      let tag = storage.loadPlayerData(key, Util.EMPTY_STRING)

      discard self.client.getOptions().getUseLocalServer()
      if tag == nil:
        continue
      let abilities = tag.getCompound("abilities")
      var permissionsLevel = 0'i32
      if abilities != nil and abilities.contains("permissionsLevel"):
        permissionsLevel = abilities.getInt("permissionsLevel")
      var creative = creativeMode
      var fromTag = false
      if a1.hasCommandsEnabled():
        let hasMode = tag.contains("PlayerGameMode")
        if (permissionsLevel and 0xff) != 0 and hasMode:
          creative = tag.getInt("PlayerGameMode") == 1
          fromTag = true
      if not fromTag and int32(oldGameType) != int32(newGameType):
        tag.putInt("PlayerGameMode", int32(a1.getGameType()))
      let newAbilities = newCompoundTag()
      newAbilities.putBoolean("invulnerable", creative)
      newAbilities.putBoolean("flying", false)
      newAbilities.putBoolean("mayfly", creative)
      newAbilities.putBoolean("instabuild", creative)
      newAbilities.putInt("permissionsLevel", permissionsLevel and 0xff)
      tag.put("abilities", newAbilities)
      storage.savePlayerData(key, tag)
    TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  storage.destruct()

proc renameLevel(self: MinecraftScreenModel, levelId: string, name: string): bool {.impl: "minecraftscreenmodel_renameLevel".} =
  self.client.getServerData().getLevelSource().renameLevel(levelId, name)

proc deleteLevel(self: MinecraftScreenModel, levelId: string) {.impl: "minecraftscreenmodel_deleteLevel".} =
  self.client.getServerData().getLevelSource().deleteLevel(levelId)

proc isPreGame(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isPreGame".} = self.client.getLevel() == nil

proc isMultiPlayerGame(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isMultiPlayerGame".} =
  if self.client.getLevel() == nil: false
  else: self.client.getLevel().isMultiplayerGame()

proc isMultiPlayerHost(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isMultiPlayerHost".} =
  if self.client.getLevel() == nil: return false
  if self.client.getLevel() == nil: return false
  if not self.client.getLevel().isMultiplayerGame(): return false
  not self.client.getLevel().isClientSide()

proc isMultiPlayerClient(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isMultiPlayerClient".} =
  if self.client.getLevel() == nil: return false
  if self.client.getLevel() == nil: return false
  if not self.client.getLevel().isMultiplayerGame(): return false
  result = true
  if self.client.isPrimaryClient():
    result = not self.game.isHostingLocalDedicatedServer()

proc isTrial(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isTrial".} = false

proc isGearVR(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isGearVR".} =
  if (self.client.getHoloInput().holographicMode() and 0xff) == 0:
    return false
  AppPlatform.singleton().getEdition() == "pocket"

proc isHolographic(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isHolographic".} = (self.client.getHoloInput().holographicMode() and 0xff) != 0

proc isDesktopScalingRules(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isDesktopScalingRules".} =
  AppPlatform.singleton().getUIScalingRules() == UIScalingRules.Desktop

proc isCreative(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isCreative".} = self.client.getLocalPlayer().isCreative()

proc isEduMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isEduMode".} = self.game.isEduMode()

proc isOnlineClient(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isOnlineClient".} = self.client.getServerData().isOnlineClient()

proc supportsMSAA(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_supportsMSAA".} = AppPlatform.singleton().supportsMSAA()

proc getIpAddress(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getIpAddress".} =
  self.client.getServerData().getNetworkHandler().getConnector().getLocalIp()

proc isRealmLevel(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealmLevel".} = false

proc isRealmOwner(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealmOwner".} = false

proc getCurrentXUID(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getCurrentXUID".} =
  ""

proc isVRMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isVRMode".} = self.client.isVRClient()

proc setVRControlMode(self: MinecraftScreenModel, comfort: bool) {.impl: "minecraftscreenmodel_setVRControlMode".} =
  self.client.getOptions().setVROptionsComfortControls(comfort)

proc isVRComfortControlMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isVRComfortControlMode".} = self.client.getOptions().getVROptionsComfortControls()

proc shouldPushVRControlScreen(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_shouldPushVRControlScreen".} =
  if not self.client.isVRClient(): false
  else: self.client.getOptions().getVRShowComfortSelectScreen()

proc navigateToPauseScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToPauseScreen".} = self.client.getScreenChooser().pushPauseScreen()

proc setScreenFadeAlpha(self: MinecraftScreenModel, a0: float32, a1: float32) {.impl: "minecraftscreenmodel_setScreenFadeAlpha".} =
  self.client.getGameRenderer().unk264 = a0
  self.client.getGameRenderer().unk268 = a1

proc recenterVRAlignment(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_recenterVRAlignment".} =
  let holo = self.client.getHoloInput()
  if holo.isFeatureEnabled(0x2000):
    holo.resetBaseFrameOfReference(1.0'f32, false)
    self.client.getGameRenderer().unk276 = true
    holo.holoUITimeout = 2

proc getArchiverState(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getArchiverState".} =
  self.game.getLevelArchiver()[].getCurrentState()

proc getLevelArchiver(self: MinecraftScreenModel): ptr LevelArchiver {.impl: "minecraftscreenmodel_getLevelArchiver".} =
  self.game.getLevelArchiver()

proc exportPickedLevel(model: MinecraftScreenModel, levelId: string, path: string, settings: FilePickerSettings) {.raises: [].} =
  let model {.cursor.} = model
  let archiver = model.game.getLevelArchiver()
  let picked = settings
  discard archiver[].archiveLevel(levelId, false, path, proc (outcome: var LevelArchiverResult) {.closure, raises: [].} =
    picked.onOperationComplete(outcome.code == 0)
    model.client.getScreenChooser().schedulePopScreen(1))

proc generateFilePickerSettingsForExport(self: MinecraftScreenModel, a0: string, a1: string, a2: bool): FilePickerSettings {.impl: "minecraftscreenmodel_generateFilePickerSettingsForExport".} =
  let archiver = self.game.getLevelArchiver()
  result = archiver[].generateFilePickerSettings(LevelArchiverExportType(int32(a2)), a0)
  result.setDefaultFileName(a1)
  result.setPickerType(FilePickerSettingsPickerType(2))
  let model {.cursor.} = self
  let levelId = a0
  let name = a1
  let isTemplate = a2
  result.onFilePicked = proc (settings: FilePickerSettings, path: string) {.closure, raises: [].} =
    model.client.getScreenChooser().pushImportExportProgressScreen("progressScreen.message.exporting", "export")
    if not isTemplate:
      exportPickedLevel(model, levelId, path, settings)
      return
    let picked = settings
    model.processWorldTemplate(levelId, name, proc (success: bool) {.closure, raises: [].} =
      if success:
        exportPickedLevel(model, levelId, path, picked)
      else:
        picked.onOperationComplete(false)
        model.client.getScreenChooser().schedulePopScreen(1))

proc processWorldTemplate(self: MinecraftScreenModel, a0: string, a1: string, a2: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_processWorldTemplate".} =
  let levelData = self.client.getServerData().getLevelSource().getLevelData(a0)
  var contentKey = ""
  discard self.getContentKey(levelData.getPremiumTemplatePackId(), contentKey)
  let storage = self.client.getServerData().getLevelSource().createLevelStorage(a0, levelData.getPremiumTemplatePackId(),
    contentKey)
  let state = storage.getState()
  if state.code != 0:
    a2(false)
    return
  let tag = storage.loadLocalPlayerData()
  if tag.contains("PlayerGameMode"):
    tag.remove("PlayerGameMode")
    storage.saveData(LevelStorage.LOCAL_PLAYER_TAG, tag)
  let name = a1
  let done = a2
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    let path = storage.getFullPath()
    storage.compactStorage()
    let manifest = newPackManifest(ManifestType(0))
    manifest.setName(name)
    let uuid = MceUUID.seedFromString(name & path)
    var version: SemVersion
    construct(version, 1'u16, 0'u16, 0'u16, "", "", false)
    manifest.setIdentity(initPackIdVersion(uuid, version))
    var moduleVersion: SemVersion
    construct(moduleVersion, 1'u16, 0'u16, 0'u16, "", "", false)
    let moduleUuid = MceUUID.seedFromString(name & path & "module")
    manifest.addModule(initResourceInformation("", moduleVersion, moduleUuid, ResourceInformationResourceType(6), ""))
    var json = newJsonValue(jvNull)
    manifest.serialize(1, json)
    discard fstreamWriteText(path & "/" & PackManifestFactory.MANIFEST_PATH, jsonWriteStyledStream(json, "\t"))
    true,
    proc () {.closure, raises: [].} =
      done(true),
    1, -1)

proc generateFilePickerSettingsForExport(self: MinecraftScreenModel): FilePickerSettings {.impl: "minecraftscreenmodel_generateFilePickerSettingsForExportV2".} =
  let archiver = self.game.getLevelArchiver()
  result = archiver[].generateFilePickerSettings(LevelArchiverExportType(0), self.client.getLevel().getLevelId())
  result.setDefaultFileName(self.client.getLevel().getLevelData().getLevelName())
  result.setPickerType(FilePickerSettingsPickerType(2))
  let model {.cursor.} = self
  result.onFilePicked = proc (settings: FilePickerSettings, path: string) {.closure, raises: [].} =
    if model.client.getLevel() == nil:
      return
    let archiver = model.game.getLevelArchiver()
    let level = model.client.getLevel()
    let picked = settings
    discard archiver[].archiveLevel(level, false, path, proc (outcome: var LevelArchiverResult) {.closure, raises: [].} =
      picked.onOperationComplete(outcome.code == 0)
      model.client.getScreenChooser().schedulePopScreen(1))
    model.client.getScreenChooser().pushImportExportProgressScreen("progressScreen.message.exporting", "export")

proc pushVRSchemeScreen(self: MinecraftScreenModel, a0: bool) {.impl: "minecraftscreenmodel_pushVRSchemeScreen".} =
  self.client.getScreenChooser().pushVRControlScreen(a0)

proc pushVRInformationScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_pushVRInformationScreen".} = self.client.getScreenChooser().pushVRInformationScreen()

proc quit(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_quit".} = self.game.quit()

proc leaveGame(self: MinecraftScreenModel, a0: bool) {.impl: "minecraftscreenmodel_leaveGame".} =
  self.game.leaveGame(a0)

proc respawnPlayer(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_respawnPlayer".} = self.client.getLocalPlayer().respawn()

proc purchaseGame(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_purchaseGame".} = discard

proc getStoreId(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getStoreId".} =
  ""

proc sendTrialWelcomeMessage(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_sendTrialWelcomeMessage".} =
  let packet = TextPacket.createRaw(I18n.get("trial.survival.welcome"))
  self.client.getServerData().getPacketSender().send(packet)

proc navigateToRealmsPendingInvitesScreen(self: MinecraftScreenModel, a0: bool) {.impl: "minecraftscreenmodel_navigateToRealmsPendingInvitesScreen".} =
  discard

proc navigateToFileDownloadFile(self: MinecraftScreenModel, a0: string, a1: string) {.impl: "minecraftscreenmodel_navigateToFileDownloadFile".} =
  discard

proc navigateToDlcProgressScreen(self: MinecraftScreenModel, ids: seq[string], callback: proc (a0: bool) {.closure, raises: [].}, a2: bool) {.impl: "minecraftscreenmodel_navigateToDlcProgressScreen".} =
  discard

proc navigateToRealmsCreateScreen(self: MinecraftScreenModel, params: RealmsCreateParams) {.impl: "minecraftscreenmodel_navigateToRealmsCreateScreen".} =
  discard

proc navigateToRealmsSettingsScreen(self: MinecraftScreenModel, world: RealmsWorld) {.impl: "minecraftscreenmodel_navigateToRealmsSettingsScreen".} =
  discard

proc navigateToRealmsWhitelistScreen(self: MinecraftScreenModel, world: RealmsWorld) {.impl: "minecraftscreenmodel_navigateToRealmsWhitelistScreen".} =
  discard

proc navigateToRealmsWarningScreen(self: MinecraftScreenModel, world: RealmsWorld, a1: string, a2: int32) {.impl: "minecraftscreenmodel_navigateToRealmsWarningScreen".} =
  discard

proc navigateToRealmsPurchaseInfoScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToRealmsPurchaseInfoScreen".} = discard

proc navigateToAchievementScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToAchievementScreen".} = self.client.getScreenChooser().pushAchievementScreen()

proc deviceNeedsToBeRemovedForXblSignin(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_deviceNeedsToBeRemovedForXblSignin".} = false

proc getVersionString(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getVersionString".} = "v" & Common.getGameVersionStringNet()

proc getBuildDateISOString(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getBuildDateISOString".} =
  let date = Common.getBuildDateISOString()
  if date.len == 0:
    return ""
  var pos = -1
  for i in 0 ..< date.len:
    if date[i] == 'T':
      pos = i
      break
  let day = if pos < 0: date else: date[0 ..< pos]
  I18n.get("options.builddate.format", @[day])

proc getDevelopmentVersionString(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getDevelopmentVersionString".} =
  Common.getGameDevVersionString()

proc getPlayerName(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getPlayerName".} =
  discard self.client.getOptions()
  result = self.client.getOptions().getUsername()
  let player = self.client.getLocalPlayer()
  if player != nil:
    result = player.getNameTag()
  if result.len == 0:
    result = self.game.getSkinRepository().getSelectedSkin(false)[].getName()

proc getOptions(self: MinecraftScreenModel): Options {.impl: "minecraftscreenmodel_getOptions".} =
  self.game.getOptions()

proc getPrimaryUserOptions(self: MinecraftScreenModel): Options {.impl: "minecraftscreenmodel_getPrimaryUserOptions".} =
  self.client.getOptions()

proc dropItemsFromPlayer(self: MinecraftScreenModel, item: ItemInstance, count: int32) {.impl: "minecraftscreenmodel_dropItemsFromPlayer".} =
  if item.valid and item.item != nil:
    if not item.isNull():
      var copy = initItemInstance(item)
      var n = count
      if n < 0:
        n = int32(item.count)
      let maxStack = copy.getMaxStackSize()
      copy.count = maxStack
      if uint8(n and 0xff) <= maxStack:
        copy.count = uint8(n and 0xff)
      self.client.getLocalPlayer().drop(copy, false)

proc getLinkedSlotCount(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getLinkedSlotCount".} =
  self.client.getLocalPlayer().getSupplies().getLinkedSlotsCount()

proc getHotbarSlotCount(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getHotbarSlotCount".} =
  self.client.getGuiData().getNumSlots()

proc getInventorySlotCount(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getInventorySlotCount".} =
  27

proc getHoloInput(self: MinecraftScreenModel): HolographicPlatform {.impl: "minecraftscreenmodel_getHoloInput".} =
  self.client.getHoloInput()

proc isNotVLRMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isNotVLRMode".} = self.client.isNotVLRMode()

proc handControlsHud(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_handControlsHud".} =
  let fullVr = self.client.isRealityFullVRMode()
  let handHud = self.client.getOptions().getVRHandControlsHUD()
  let holo = self.client.getHoloInput()
  if not fullVr:
    return false
  handHud and (holo.unk294 and 0xff) != 0

proc getTipText(self: MinecraftScreenModel, text: var string): bool {.impl: "minecraftscreenmodel_getTipText".} =
  self.client.getGuiData().getTipMessage(text)

proc getNewPopupItemText(self: MinecraftScreenModel, text: var string, creative: var bool, interact: var bool): bool {.impl: "minecraftscreenmodel_getNewPopupItemText".} =
  var title = ""
  var subtitle = ""
  if not self.client.getGuiData().getNewPopupNotice(title, subtitle):
    return false
  text = title & "\n" & subtitle
  creative = self.client.getLocalPlayer().isCreative()
  if self.client.getCurrentInputMode() == InputMode.touch:
    let input = self.client.getInput()
    interact = true
    if not input.canInteract():
      interact = input.showBoatExit()
  else:
    interact = false
  true

proc getGuiMessageList(self: MinecraftScreenModel): var seq[GuiMessage] {.impl: "minecraftscreenmodel_getGuiMessageList".} =
  self.client.getGuiData().getMessageList()

proc getPreexistingChatMessages(self: MinecraftScreenModel): seq[GuiMessage] {.impl: "minecraftscreenmodel_getPreexistingChatMessages".} =
  self.client.getGuiData().getPreexistingMessages()

proc getLastChatMessage(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getLastChatMessage".} =
  self.game.getGuiData().getLastChatMessage()

proc getTitleMessage(self: MinecraftScreenModel): var TitleMessage {.impl: "minecraftscreenmodel_getTitleMessage".} =
  self.game.getGuiData().getTitleMessage()

proc clearTitleMessages(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_clearTitleMessages".} = self.game.getGuiData().clearTitleMessages()

proc getNextToast(self: MinecraftScreenModel): ToastMessage {.impl: "minecraftscreenmodel_getNextToast".} =
  self.game.getToastManager()[].getNextToast()

proc getCurrentToast(self: MinecraftScreenModel): ToastMessage {.impl: "minecraftscreenmodel_getCurrentToast".} =
  self.game.getToastManager()[].getCurrentToast()

proc pushToast(self: MinecraftScreenModel, kind: ToastMessageType, title: string, subtitle: string, data: string) {.impl: "minecraftscreenmodel_pushToast".} =
  self.game.getToastManager()[].pushToast(kind, title, subtitle, data)

proc getPlayerPosition(self: MinecraftScreenModel): Vec3 {.impl: "minecraftscreenmodel_getPlayerPosition".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    result = Vec3(x: 0, y: 0, z: 0)
  else:
    result = player.getPos()
    result.y = player.aabb.min.y

proc shouldDisplayPlayerPosition(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_shouldDisplayPlayerPosition".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return false
  if self.client.getOptions().getHideGui():
    return false
  if Options.mOptions[OptionID.showCoordinates].getBool():
    return true
  if self.client.getLevel() == nil or not self.client.getLevel().getLevelData().isEduLevel():
    return false
  if self.client.getDisplayPosition():
    return true
  let item = player.getCarriedItem()
  if not item[].valid:
    return false
  if item[].item == nil:
    return false
  if item[].isNull():
    return false
  item[].item == Item.mFilledMap

proc isEnabledTouchOrHolographic(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isEnabledTouchOrHolographic".} = self.client.getCurrentInputMode() == InputMode.touch

proc isLeftHanded(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isLeftHanded".} = self.client.getOptions().isLeftHanded()

proc isRealityFullVRMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealityFullVRMode".} = self.client.isRealityFullVRMode()

proc isLivingRoomMode(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isLivingRoomMode".} = self.client.isLivingroomMode()

proc isRiding(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRiding".} = self.client.getLocalPlayer().isRiding()

proc getBossHealthPercentage(self: MinecraftScreenModel, index: int32): float32 {.impl: "minecraftscreenmodel_getBossHealthPercentage".} =
  let bosses = self.client.getLocalPlayer().getTrackedBosses()
  result = 0'f32
  if uint32(index) < uint32(bosses.len):
    let e = self.client.getLocalPlayer().getLevel().fetchEntity(bosses[index], false)
    result = 0'f32
    if e != nil:
      if e.getBossComponent() == nil:
        let h = Mob(e).getHealth()
        let m = Mob(e).getMaxHealth()
        let f = minss(float32(h) / float32(m), 1'f32)
        result = 1'f32 - f
      else:
        result = 1'f32 - e.getBossComponent()[].getHealthPercent()

proc getBossCount(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getBossCount".} = int32(self.client.getLocalPlayer().getTrackedBosses().len)

proc getBossName(self: MinecraftScreenModel, a0: int32): string {.impl: "minecraftscreenmodel_getBossName".} =
  let bosses = addr self.client.getLocalPlayer().getTrackedBosses()
  if cast[uint32](a0) < uint32(bosses[].len):
    let level = self.client.getLocalPlayer().getLevel()
    let boss = level.fetchEntity(bosses[][a0], false)
    if boss != nil:
      let tag = boss.getNameTag()
      if tag.len == 0:
        return "entity." & GlobalScope.entityTypeToString(EntityType(boss.getEntityTypeId()), EntityTypeNamespaceRules(0)) & ".name"
      return tag
  Util.EMPTY_STRING

proc getBlockEntity(self: MinecraftScreenModel, pos: BlockPos, kind: BlockEntityType): BlockEntity {.impl: "minecraftscreenmodel_getBlockEntity".} =
  let player = self.client.getLocalPlayer()
  if player != nil:
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and be.getType() == kind:
      return be
  nil

proc sendBlockEntityUpdatePacket(self: MinecraftScreenModel, a0: BlockPos) {.impl: "minecraftscreenmodel_sendBlockEntityUpdatePacket".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return
  let blockEntity = player.getRegion().getBlockEntity(a0)
  if blockEntity == nil:
    return
  blockEntity.setChanged()
  let packet = blockEntity.getUpdatePacket(player.getRegion())
  self.client.getServerData().getPacketSender().send(packet)

proc sendCommandBlockUpdatePacket(self: MinecraftScreenModel, a0: BlockPos) {.impl: "minecraftscreenmodel_sendCommandBlockUpdatePacket".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return
  let other = self.client.getLocalPlayer()
  if other == nil:
    return
  let blockEntity = other.getRegion().getBlockEntity(a0)
  if blockEntity == nil:
    return
  if int32(blockEntity.getType()) != 0x1a:
    return
  let packet = newCommandBlockUpdatePacket(player.getRegion(), CommandBlockEntity(blockEntity))
  self.client.getServerData().getPacketSender().send(packet)

proc sendCommandBlockUpdatePacket(self: MinecraftScreenModel, a0: EntityUniqueID) {.impl: "minecraftscreenmodel_sendCommandBlockUpdatePacketV2".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return
  let entity = player.getLevel().fetchEntity(a0, false)
  if entity == nil:
    return
  if entity.getEntityTypeId() != 0x80064:
    return
  if entity.getCommandBlockComponent() == nil:
    return
  let runtimeId = entity.getRuntimeID()
  let commandBlock = entity.getCommandBlockComponent().getBaseCommandBlock2()
  let packet = newCommandBlockUpdatePacket(runtimeId, commandBlock[])
  self.client.getServerData().getPacketSender().send(packet)

proc sendSetDifficultyPacket(self: MinecraftScreenModel, a0: Difficulty) {.impl: "minecraftscreenmodel_sendSetDifficultyPacket".} =
  let packet = SetDifficultyPacket(unk4: 2, unk8: 1, difficulty: cast[uint32](int32(a0)))
  self.client.getServerData().getPacketSender().send(packet)

proc getChalkboardType(self: MinecraftScreenModel, pos: BlockPos): ChalkboardSize {.impl: "minecraftscreenmodel_getChalkboardType".} =
  result = ChalkboardSize(3)
  if self.client.getLocalPlayer() != nil:
    let player = self.client.getLocalPlayer()
    if player != nil:
      let be = player.getRegion().getBlockEntity(pos)
      if be != nil and ord(be.getType()) == 0x14:
        result = ChalkboardBlockEntity(be).getChalkboardSize()

proc sendStructureBlockUpdatePacket(self: MinecraftScreenModel, a0: BlockPos, a1: bool) {.impl: "minecraftscreenmodel_sendStructureBlockUpdatePacket".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return
  let blockEntity = player.getRegion().getBlockEntity(a0)
  if blockEntity == nil:
    return
  if int32(blockEntity.getType()) != 0x20:
    return
  let structure = StructureBlockEntity(blockEntity)
  let structureType = structure.getStructureType()
  let data = structure.getStructureData()
  let showBoundingBox = structure.getShowBoundingBox()
  let packet = StructureBlockUpdatePacket(unk4: 2, unk8: 1, pos: a0, structureType: cast[uint32](int32(structureType)), data: data, unk74: showBoundingBox, unk75: a1)
  self.client.getServerData().getPacketSender().send(packet)

proc detectStructureBlockCorners(self: MinecraftScreenModel, pos: BlockPos) {.impl: "minecraftscreenmodel_detectStructureBlockCorners".} =
  let player = self.client.getLocalPlayer()
  let player2 = self.client.getLocalPlayer()
  if player2 != nil:
    let be = player2.getRegion().getBlockEntity(pos)
    if be != nil:
      let kind = be.getType()
      if player != nil and ord(kind) == 0x20:
        discard StructureBlockEntity(be).detectSize(player.getRegion())

proc getPickRange(self: MinecraftScreenModel): float32 {.impl: "minecraftscreenmodel_getPickRange".} =
  let gameMode = self.client.getServerData().getGameMode()
  let player = self.client.getLocalPlayer()
  let inputMode = self.client.getInput().getCurrentInputMode()
  let vr = self.client.getHoloInput().isVRMode()
  gameMode.getPickRange(player, inputMode, vr)

proc addBossEventListener(self: MinecraftScreenModel, listener: ptr BossEventListener) {.impl: "minecraftscreenmodel_addBossEventListener".} =
  self.client.getLevel().addBossEventListener(listener)

proc removeBossEventListener(self: MinecraftScreenModel, listener: ptr BossEventListener) {.impl: "minecraftscreenmodel_removeBossEventListener".} =
  let level = self.client.getLevel()
  if level != nil:
    level.removeBossEventListener(listener)

proc getFont(self: MinecraftScreenModel): Font {.impl: "minecraftscreenmodel_getFont".} =
  self.client.getFont()

proc getVRShowComfortSelectScreen(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getVRShowComfortSelectScreen".} = self.client.getOptions().getVRShowComfortSelectScreen()

proc linkScreenToPlayer(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_linkScreenToPlayer".} =
  if self.client.getOptions().getUIProfile() == 0:
    let supplies = self.client.getLocalPlayer().getSupplies()
    let count = self.client.getLocalPlayer().getSupplies().getLinkedSlotsCount()
    for i in 0'i32 ..< count:
      discard supplies.linkSlot(i, count + i)

proc linkPlayerToScreen(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_linkPlayerToScreen".} =
  let supplies = self.client.getLocalPlayer().getSupplies()
  let count = self.client.getLocalPlayer().getSupplies().getLinkedSlotsCount()
  var i = 0'i32
  while i < count:
    let linked = supplies.getLinkedSlot(i)
    let item = addr supplies.getItem(linked, ContainerID(0))
    if item[].valid and item[].item != nil:
      let target = i + count
      let isNull = item[].isNull()
      if linked != target and not isNull:
        let copy = initItemInstance(item[])
        supplies.setItem(linked, supplies.getItem(target, ContainerID(0)), ContainerID(0))
        supplies.setItem(target, copy, ContainerID(0))
        for slot in supplies.getLinkedSlots().mitems:
          if slot == target:
            slot = linked
        discard supplies.linkSlot(i, target)
    inc i

proc setLastSelectedSlot(self: MinecraftScreenModel, slot: int32, containerId: ContainerID) {.impl: "minecraftscreenmodel_setLastSelectedSlot".} =
  self.client.getGuiData().setLastSelectedSlot(slot, containerId)

proc getBlockAt(self: MinecraftScreenModel, pos: BlockPos): BlockID {.impl: "minecraftscreenmodel_getBlockAt".} =
  self.client.getLocalPlayer().getRegion().getBlockID(pos)

proc setSuspendInput(self: MinecraftScreenModel, suspend: bool) {.impl: "minecraftscreenmodel_setSuspendInput".} =
  self.game.setSuspendInput(suspend)

proc getAchievementData(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getAchievementData".} = nil

proc isAchievementDataCached(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isAchievementDataCached".} = false

proc isAddFriendAllowed(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isAddFriendAllowed".} = false

proc isLiveMultiplayerAllowed(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isLiveMultiplayerAllowed".} = false

proc signIn(self: MinecraftScreenModel, callback: proc (a0: pointer, a1: bool) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_signIn".} =
  discard

proc isInputModeGamepad(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isInputModeGamepad".} = self.client.getCurrentInputMode() == InputMode.gamePad

proc isInputModeTouch(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isInputModeTouch".} = self.client.getCurrentInputMode() == InputMode.touch

proc isInputModeMouse(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isInputModeMouse".} = self.client.getCurrentInputMode() == InputMode.mouse

proc isInputModeMotionController(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isInputModeMotionController".} =
  self.client.getCurrentInputMode() == InputMode.motionController

proc newDictationDataAvailable(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_newDictationDataAvailable".} = self.client.newDictationDataAvailable()

proc clearDictationDataAvailable(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_clearDictationDataAvailable".} = self.client.clearDictationDataAvailable()

proc getDictationText(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getDictationText".} = self.client.getDictationText()

proc setLanguage(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_setLanguage".} =
  let code = I18n.getCurrentLanguage().getFullLanguageCode()
  let options = self.client.getOptions()
  options.setLanguage(code)
  Options.save()

  self.client.getFont().onLanguageChanged(code)
  self.game.getResourcePackManager().onLanguageChanged()
  self.game.onGameEventNotification(UiGameEventNotification(0xc))
  self.game.setSmoothFontStyle()

proc setInputBindingMode(self: MinecraftScreenModel, mode: InputBindingMode) {.impl: "minecraftscreenmodel_setInputBindingMode".} =
  self.client.getInput().setInputBindingMode(mode)

proc getPlayerGameType(self: MinecraftScreenModel): GameType {.impl: "minecraftscreenmodel_getPlayerGameType".} =
  result = GameType(-1)
  if self.client.getLevel() != nil:
    if self.client.getLocalPlayer() != nil:
      result = self.client.getLocalPlayer().gameType

proc setPlayerGameType(self: MinecraftScreenModel, gameType: GameType) {.impl: "minecraftscreenmodel_setPlayerGameType".} =
  let player = self.client.getLocalPlayer()
  if player != nil:
    player.setPlayerGameType(gameType)
    if player.isCreative():
      self.clientModel.disableAchievements()

proc getPlayer(self: MinecraftScreenModel): LocalPlayer {.impl: "minecraftscreenmodel_getPlayer".} =
  self.client.getLocalPlayer()

proc getClientModel(self: MinecraftScreenModel): ClientInstanceModel {.impl: "minecraftscreenmodel_getClientModel".} =
  self.clientModel

proc isPlayerValid(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isPlayerValid".} =
  if self.client.getLocalPlayer() != nil:
    if self.client.getLocalPlayer().isAlive():
      return not self.client.getLocalPlayer().isRemoved()
  false

proc hasLocalPlayer(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_hasLocalPlayer".} =
  let player = self.client.getLocalPlayer()
  if player == nil: false else: not player.isRemoved()

proc distanceSqrFromPlayerToBlockCenter(self: MinecraftScreenModel, pos: Vec3): float32 {.impl: "minecraftscreenmodel_distanceSqrFromPlayerToBlockCenter".} =
  let player = self.client.getLocalPlayer()
  player.distanceSqrToBlockPosCenter(initBlockPos(pos))

proc deleteContainerManager(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_deleteContainerManager".} = self.client.getLocalPlayer().deleteContainerManager()

proc getRealmsShowFriendInvitesOnly(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getRealmsShowFriendInvitesOnly".} =
  self.client.getOptions().getRealmsInviteShowFriendsOption()

proc setRealmsShowFriendInvitesOnly(self: MinecraftScreenModel, value: bool) {.impl: "minecraftscreenmodel_setRealmsShowFriendInvitesOnly".} =
  self.client.getOptions().setRealmsInviteShowFriendsOption(value)
  discard self.client.getOptions()
  Options.save()

proc getNumberOfOwnedRealms(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getNumberOfOwnedRealms".} =
  self.client.getOptions().getNumberOfOwnedRealms()

proc setNumberOfOwnedRealms(self: MinecraftScreenModel, value: int32) {.impl: "minecraftscreenmodel_setNumberOfOwnedRealms".} =
  self.client.getOptions().setNumberOfOwnedRealms(value)
  discard self.client.getOptions()
  Options.save()

proc getNumberOfFriendsRealms(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getNumberOfFriendsRealms".} =
  self.client.getOptions().getNumberOfFriendsRealms()

proc setNumberOfFriendsRealms(self: MinecraftScreenModel, value: int32) {.impl: "minecraftscreenmodel_setNumberOfFriendsRealms".} =
  self.client.getOptions().setNumberOfFriendsRealms(value)
  discard self.client.getOptions()
  Options.save()

proc getLevelPlayerList(self: MinecraftScreenModel): var HashMap[MceUUID, PlayerListEntry] {.impl: "minecraftscreenmodel_getLevelPlayerList".} =
  self.client.getLevel().getPlayerList()

proc isPlayerOnXboxLive(self: MinecraftScreenModel, xuid: string): bool {.impl: "minecraftscreenmodel_isPlayerOnXboxLive".} =
  false

proc getPrimaryLocalPlayerUUID(self: MinecraftScreenModel): MceUUID {.impl: "minecraftscreenmodel_getPrimaryLocalPlayerUUID".} = self.client.getLocalPlayer().uuid

proc savePlayerInventoryOptions(self: MinecraftScreenModel, options: InventoryOptions) {.impl: "minecraftscreenmodel_savePlayerInventoryOptions".} =
  self.client.getLocalPlayer().setInventoryOptions(options)

proc savePlayerInventoryOptions(self: MinecraftScreenModel, tab: string, a1: int32) {.impl: "minecraftscreenmodel_savePlayerInventoryOptionsV2".} =
  self.client.getLocalPlayer().setInventoryOptions(InventoryOptions(searchString: tab, tab: a1))

proc getPlayerInventoryOptions(self: MinecraftScreenModel): var InventoryOptions {.impl: "minecraftscreenmodel_getPlayerInventoryOptions".} =
  self.client.getLocalPlayer().getInventoryOptions()

proc isNetworkEnabled(self: MinecraftScreenModel, a0: bool): bool {.impl: "minecraftscreenmodel_isNetworkEnabled".} =
  self.game.hasNetworkPrivileges(a0)

proc copyInternalSettingsFolderToExternalLocation(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_copyInternalSettingsFolderToExternalLocation".} =
  self.game.copyInternalSettingsFolderToExternalLocation()

proc getKeyboardRemappingLayout(self: MinecraftScreenModel): KeyboardRemappingLayout {.impl: "minecraftscreenmodel_getKeyboardRemappingLayout".} =
  discard self.client.getOptions()
  Options.getKeyboardRemapping()

proc getGamepadRemappingLayout(self: MinecraftScreenModel, controllerType: ControllerType): GamePadRemappingLayout {.impl: "minecraftscreenmodel_getGamepadRemappingLayout".} =
  self.client.getOptions().getGamePadRemappingByType(controllerType)

proc rebindKeys(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_rebindKeys".} = self.client.getInput().onConfigChanged(createConfig(self.game))

proc getSelectedSlot(self: MinecraftScreenModel): PlayerInventorySlot {.impl: "minecraftscreenmodel_getSelectedSlot".} =
  self.client.getLocalPlayer().getSupplies().getSelectedSlot()

proc selectSlot(self: MinecraftScreenModel, slot: int32, containerId: ContainerID) {.impl: "minecraftscreenmodel_selectSlot".} =
  self.client.getLocalPlayer().getSupplies().selectSlot(slot, containerId)

proc getResourcePacksInfoData(self: MinecraftScreenModel): var ResourcePacksInfoData {.impl: "minecraftscreenmodel_getResourcePacksInfoData".} =
  self.game.getResourcePacksInfoData()

proc waitingResourcePackConfimation(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_waitingResourcePackConfimation".} =
  self.resourcePackDownloadingState = 0x100

proc confirmResourcePackDownload(self: MinecraftScreenModel, response: ResourcePackResponse, a1: bool) {.impl: "minecraftscreenmodel_confirmResourcePackDownload".} =
  self.game.handleResourcePackConfirmation(response, a1)
  self.resourcePackDownloadingState = if int32(response) == 3: 0x10 else: 0x200

proc getResourcePackDownloadingState(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getResourcePackDownloadingState".} =
  self.resourcePackDownloadingState

proc getResourcePackProgress(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getResourcePackProgress".} =
  self.game.getResourcePackProgress()

proc isResourceLoadingFinished(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isResourceLoadingFinished".} =
  self.game.getResourceLoadManager()[].allComplete(ResourceLoadType(-1))

proc getResourcePackDownloadingProgress(self: MinecraftScreenModel, name: var string): float32 {.impl: "minecraftscreenmodel_getResourcePackDownloadingProgress".} =
  self.game.getResourcePackDownloadingProgress(name)

proc isHostingLocalDedicatedServer(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isHostingLocalDedicatedServer".} = self.game.isHostingLocalDedicatedServer()

proc collectDlcDependenciesForWorld(self: MinecraftScreenModel, levelId: string, a1: bool): seq[DlcDependency] {.impl: "minecraftscreenmodel_collectDlcDependenciesForWorld".} =
  @[]

proc getLevelBasePath(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getLevelBasePath".} =
  self.client.getServerData().getLevelSource().getBasePath()

proc getGlobalResourcePacksPath(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getGlobalResourcePacksPath".} =
  self.game.getGlobalResourcePacksPath()

proc getFirstUnownedDlcDependencyFromList(self: MinecraftScreenModel, list: seq[DlcDependency], dependency: var DlcDependency): bool {.impl: "minecraftscreenmodel_getFirstUnownedDlcDependencyFromList".} =
  false

proc getMissingOwnedPackIdsFromDlcDependencies(self: MinecraftScreenModel, list: seq[DlcDependency]): seq[PackIdVersion] {.impl: "minecraftscreenmodel_getMissingOwnedPackIdsFromDlcDependencies".} =
  @[]

proc getResourcePackRepository(self: MinecraftScreenModel): ResourcePackRepository {.impl: "minecraftscreenmodel_getResourcePackRepository".} =
  self.game.getResourcePackRepository()

proc hasUnownedDlcDependencies(self: MinecraftScreenModel, list: seq[DlcDependency]): bool {.impl: "minecraftscreenmodel_hasUnownedDlcDependencies".} =
  false

proc hasOwnedMissingDlcDependencies(self: MinecraftScreenModel, list: seq[DlcDependency]): bool {.impl: "minecraftscreenmodel_hasOwnedMissingDlcDependencies".} =
  false

proc isDlcDependencyOwned(self: MinecraftScreenModel, identity: PackIdVersion): bool {.impl: "minecraftscreenmodel_isDlcDependencyOwned".} =
  true

proc addDownloadCallback(self: MinecraftScreenModel, alive: ref bool, callback: proc (a0: DownloadState) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_addDownloadCallback".} =
  self.game.getDownloadMonitor()[].addDownloadCallback(alive, callback)

proc getWorldFileDownloadManager(self: MinecraftScreenModel): WorldFileDownloadManager {.impl: "minecraftscreenmodel_getWorldFileDownloadManager".} =
  self.worldFileDownloadManager

proc getWorldFileUploadManager(self: MinecraftScreenModel): WorldFileUploadManager {.impl: "minecraftscreenmodel_getWorldFileUploadManager".} =
  self.worldFileUploadManager

proc createContentManager(self: MinecraftScreenModel): ref ContentManager {.impl: "minecraftscreenmodel_createContentManager".} =
  new(result)

  construct(result[], self, cast[ptr StoreCatalogRepository](self.game.getStoreCatalog())[], self.game.getContentCatalogService()[])

proc getDlcBatchModel(self: MinecraftScreenModel, ids: seq[string]): pointer {.impl: "minecraftscreenmodel_getDlcBatchModel".} =
  nil

proc getDlcBatchModel(self: MinecraftScreenModel, identities: seq[PackIdVersion]): pointer {.impl: "minecraftscreenmodel_getDlcBatchModelV2".} =
  nil

proc getStoreQueries(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getStoreQueries".} =
  nil

proc getStoreCatalogItemByProductId(self: MinecraftScreenModel, productId: string): StoreCatalogItemModel {.impl: "minecraftscreenmodel_getStoreCatalogItemByProductId".} =
  self.emptyStoreCatalogItem

proc getStoreCatalogItem(self: MinecraftScreenModel, row: int32, index: int32): StoreCatalogItemModel {.impl: "minecraftscreenmodel_getStoreCatalogItem".} =
  self.emptyStoreCatalogItem

proc refreshUserInventory(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_refreshUserInventory".} = discard

proc getUserCoinBalance(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getUserCoinBalance".} = 0

proc getUserCoinBalanceAsString(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getUserCoinBalanceAsString".} =
  "0"

proc getCatalogReady(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getCatalogReady".} = true

proc getStoreSupportsSubscriptions(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getStoreSupportsSubscriptions".} = false

proc getRealmsProductDescription(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getRealmsProductDescription".} =
  ""

proc getRealmsEulaText(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getRealmsEulaText".} =
  ""

proc getStoreHasRealmsProducts(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getStoreHasRealmsProducts".} = false

proc getStoreRequiresRestoreButton(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getStoreRequiresRestoreButton".} = false

proc isRealmsTrialStoreOfferAvailable(self: MinecraftScreenModel, offerType: RealmsOfferType, period: RealmsOfferPeriod, tier: RealmsOfferTier): bool {.impl: "minecraftscreenmodel_isRealmsTrialStoreOfferAvailable".} =
  false

proc checkNewStoreOffersAvailable(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_checkNewStoreOffersAvailable".} = false

proc getNumStoreCatalogCategoryRows(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getNumStoreCatalogCategoryRows".} = 0

proc getNumStoreCatalogInCategoryRow(self: MinecraftScreenModel, row: int32): int32 {.impl: "minecraftscreenmodel_getNumStoreCatalogInCategoryRow".} =
  0

proc getStoreCatelogCategoryRowName(self: MinecraftScreenModel, row: int32): string {.impl: "minecraftscreenmodel_getStoreCatelogCategoryRowName".} =
  ""

proc getRealmsOfferPrice(self: MinecraftScreenModel, offerType: RealmsOfferType, period: RealmsOfferPeriod, tier: RealmsOfferTier): string {.impl: "minecraftscreenmodel_getRealmsOfferPrice".} =
  ""

proc getUnfulfilledMinecoinPurchase(self: MinecraftScreenModel, details: var MinecoinPurchaseDetails): bool {.impl: "minecraftscreenmodel_getUnfulfilledMinecoinPurchase".} =
  false

proc getUnfulfilledRealmsPurchase(self: MinecraftScreenModel, details: var RealmsPurchaseDetails): bool {.impl: "minecraftscreenmodel_getUnfulfilledRealmsPurchase".} =
  false

proc fulfillPriorMinecoinPurchase(self: MinecraftScreenModel, purchase: ref Purchase, context: ref MinecoinTransactionContext): bool {.impl: "minecraftscreenmodel_fulfillPriorMinecoinPurchase".} =
  false

proc fulfillPriorRealmsPurchase(self: MinecraftScreenModel, purchase: ref Purchase, context: ref RealmsTransactionContext): bool {.impl: "minecraftscreenmodel_fulfillPriorRealmsPurchase".} =
  false

proc purchaseMinecoinOffer(self: MinecraftScreenModel, model: MinecoinModel, context: ref TransactionContext): bool {.impl: "minecraftscreenmodel_purchaseMinecoinOffer".} =
  false

proc purchaseCatalogOffer(self: MinecraftScreenModel, productId: string, callback: proc (a0: TransactionStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_purchaseCatalogOffer".} =
  discard

proc purchaseSkinPack(self: MinecraftScreenModel, name: string, callback: proc (a0: TransactionStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_purchaseSkinPack".} =
  discard

proc restorePurchases(self: MinecraftScreenModel, callback: proc (a0: QueryResult) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_restorePurchases".} =
  discard

proc getOfferRepository(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getOfferRepository".} =
  nil

proc sendPurchaseReceiptsToServer(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_sendPurchaseReceiptsToServer".} = discard

proc getSkinPackModelByName(self: MinecraftScreenModel, name: string): ptr SkinPackModel {.impl: "minecraftscreenmodel_getSkinPackModelByName".} =
  self.buildSkinPackCollection()
  for info in self.skinPackCollections.mitems:
    let index = info.nameToIndex.getPtr(name)
    if index != nil:
      return addr info.packs[index[]]
  addr self.emptySkinPackModel

proc buildSkinPackCollection(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_buildSkinPackCollection".} =
  if self.skinPackCollections.len == 0:
    self.skinPackCollections.setLen(2)
    for kind in 0'i32 ..< 2'i32:
      if self.skinPackCollections[kind].packs.len == 0:
        let packs = self.game.getSkinRepository().getSkinPacksByType(SkinPackSkinPackType(kind))
        var index = 0'i32
        for pack in packs:

          var model = initSkinPackModel()
          model.setup(pack, self.game.getSkinRepository(), nil)
          self.skinPackCollections[kind].packs.add model
          self.skinPackCollections[kind].nameToIndex[pack.getName()] = index
          self.skinPackCollections[kind].idToIndex[model.getPackId().asString()] = index
          inc index

proc getStoreCatalogItemByPackIdentity(self: MinecraftScreenModel, packId: MceUUID): StoreCatalogItemModel {.impl: "minecraftscreenmodel_getStoreCatalogItemByPackIdentity".} =
  self.emptyStoreCatalogItem

proc getStoreCatalogFeaturedItems(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getStoreCatalogFeaturedItems".} =
  nil

proc getStoreCatalogFeaturedItem(self: MinecraftScreenModel, index: int32): StoreCatalogItemModel {.impl: "minecraftscreenmodel_getStoreCatalogFeaturedItem".} =
  self.emptyStoreCatalogItem

proc isSkinPackNew(self: MinecraftScreenModel, model: SkinPackModel): bool {.impl: "minecraftscreenmodel_isSkinPackNew".} =
  false

proc setSkinPackViewed(self: MinecraftScreenModel, model: SkinPackModel) {.impl: "minecraftscreenmodel_setSkinPackViewed".} =
  discard

proc isStoreCatalogItemNew(self: MinecraftScreenModel, model: StoreCatalogItemModel): bool {.impl: "minecraftscreenmodel_isStoreCatalogItemNew".} =
  false

proc setStoreCatalogItemViewed(self: MinecraftScreenModel, model: StoreCatalogItemModel) {.impl: "minecraftscreenmodel_setStoreCatalogItemViewed".} =
  discard

proc getStoreCatalogStringFromDictionary(self: MinecraftScreenModel, key: string): string {.impl: "minecraftscreenmodel_getStoreCatalogStringFromDictionary".} =
  ""

proc getSkinPackModel(self: MinecraftScreenModel, packType: SkinPackSkinPackType, index: int32): ptr SkinPackModel {.impl: "minecraftscreenmodel_getSkinPackModel".} =
  self.buildSkinPackCollection()
  if index < 0 or int32(self.skinPackCollections[int32(packType)].packs.len) <= index:
    addr self.emptySkinPackModel
  else:
    addr self.skinPackCollections[int32(packType)].packs[index]

proc getSkinModel(self: MinecraftScreenModel, a0: SkinLookupInfo): ptr SkinModel {.impl: "minecraftscreenmodel_getSkinModel".} =
  self.buildSkinPackCollection()
  self.buildSkinPackCollection()
  var pack = addr self.emptySkinPackModel
  for collection in self.skinPackCollections.mitems:
    if collection.nameToIndex.contains(a0.packId):
      pack = addr collection.packs[collection.nameToIndex.getOrDefault(a0.packId)]
      break
  addr pack[].getSkinModel(a0.skinIndex)

proc getNumSkinPacks(self: MinecraftScreenModel, packType: SkinPackSkinPackType): int32 {.impl: "minecraftscreenmodel_getNumSkinPacks".} =
  self.buildSkinPackCollection()
  int32(self.skinPackCollections[int32(packType)].packs.len)

proc getSkinPackCount(self: MinecraftScreenModel, packType: SkinPackSkinPackType): int32 {.impl: "minecraftscreenmodel_getSkinPackCount".} =
  self.buildSkinPackCollection()
  int32(self.skinPackCollections[int32(packType)].packs.len)

proc getDefaultSkinIndexByType(self: MinecraftScreenModel, defaultSkin: SkinRepositoryDefaultSkin): int32 {.impl: "minecraftscreenmodel_getDefaultSkinIndexByType".} =
  self.game.getSkinRepository().getDefaultSkin(defaultSkin)[].getSkinIndex()

proc getCustomSkinIndex(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getCustomSkinIndex".} =
  self.game.getSkinRepository().getLastCustomSkinId()[].getSkinIndex()

proc pickCustomSkin(self: MinecraftScreenModel, callback: proc (a0: SkinRepositoryPickCustomSkinResult) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_pickCustomSkin".} =
  let game {.cursor.} = self.game
  AppPlatform.singleton().openStoragePermissionRequest(PermissionRequestReason(0), proc () {.closure, raises: [].} =
    game.getSkinRepository().pickCustomSkin(callback))

proc pickFile(self: MinecraftScreenModel, settings: var FilePickerSettings) {.impl: "minecraftscreenmodel_pickFile".} =
  AppPlatform.singleton().pickFile(settings)

proc getSelectedSkinInfo(self: MinecraftScreenModel): MinecraftScreenModelSkinInfo {.impl: "minecraftscreenmodel_getSelectedSkinInfo".} =
  let skin = self.game.getSkinRepository().getSelectedSkin(true)
  result.packType = int32(skin[].skinPack.getSkinPackType())
  result.name = skin[].skinPack.getName()
  result.skinIndex = skin[].getSkinIndex()

proc getCustomSkinInfo(self: MinecraftScreenModel, defaultSkin: SkinRepositoryDefaultSkin): MinecraftScreenModelSkinInfo {.impl: "minecraftscreenmodel_getCustomSkinInfo".} =
  if not self.game.getSkinRepository().hasDefaultSkin(defaultSkin):
    result.packType = -1
    result.name = ""
    result.skinIndex = -1
  else:
    let skin = self.game.getSkinRepository().getDefaultSkin(defaultSkin)
    result.packType = int32(skin[].skinPack.getSkinPackType())
    result.name = skin[].skinPack.getName()
    result.skinIndex = skin[].getSkinIndex()

proc getNumRecentSkins(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getNumRecentSkins".} =
  self.game.getSkinRepository().getNumRecentSkins()

proc getRecentSkinInfoByIndex(self: MinecraftScreenModel, index: int32): MinecraftScreenModelSkinInfo {.impl: "minecraftscreenmodel_getRecentSkinInfoByIndex".} =
  let recent = self.game.getSkinRepository().getRecentSkins()
  if index < 0 or index >= recent.len or recent[index] == nil:
    result.packType = -1
    result.name = ""
    result.skinIndex = -1
  else:
    let skin = recent[index]
    result.packType = int32(skin[].skinPack.getSkinPackType())
    result.name = skin[].skinPack.getName()
    result.skinIndex = skin[].getSkinIndex()

proc shouldAllowCustomSkins(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_shouldAllowCustomSkins".} =
  self.buildSkinPackCollection()
  self.skinPackCollections[0].packs[0].getNumSkins() > 2

proc getMinecoinCatalogModel(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getMinecoinCatalogModel".} = nil

proc getWorldSeedCatalogModel(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getWorldSeedCatalogModel".} =
  self.worldSeedCatalogModel

proc getThirdPartyServerRepository(self: MinecraftScreenModel): ptr ThirdPartyServerRepository {.impl: "minecraftscreenmodel_getThirdPartyServerRepository".} =
  self.game.getThirdPartyServerRepository()

proc setSkinPreviewIndex(self: MinecraftScreenModel, index: int32) {.impl: "minecraftscreenmodel_setSkinPreviewIndex".} =
  self.skinPreviewIndex = index

proc getSkinPreviewIndex(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getSkinPreviewIndex".} =
  self.skinPreviewIndex

proc foundNewWorldTemplates(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_foundNewWorldTemplates".} = self.worldTemplateManager[].foundNewWorldTemplates()

proc repopulateWorldTemplates(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_repopulateWorldTemplates".} = self.worldTemplateManager[].populateWorldTemplates()

proc isWorldTemplateInstalled(self: MinecraftScreenModel, identity: PackIdVersion): bool {.impl: "minecraftscreenmodel_isWorldTemplateInstalled".} =
  self.worldTemplateManager[].isWorldTemplateInstalled(identity)

proc findWorldTemplateByPackId(self: MinecraftScreenModel, identities: seq[PackIdVersion]): WorldTemplateInfo {.impl: "minecraftscreenmodel_findWorldTemplateByPackId".} =
  self.worldTemplateManager[].findInstalledWorldTemplateByPackId(identities)

proc getXboxLiveFriends(self: MinecraftScreenModel): seq[pointer] {.impl: "minecraftscreenmodel_getXboxLiveFriends".} =
  @[]

proc refreshFriends(self: MinecraftScreenModel, callback: proc () {.closure, raises: [].}) {.impl: "minecraftscreenmodel_refreshFriends".} =
  discard

proc signinInProgress(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_signinInProgress".} = false

proc getProfiles(self: MinecraftScreenModel, xuids: seq[string], callback: proc (a0: HashMap[string, pointer]) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getProfiles".} =
  discard

proc getProfile(self: MinecraftScreenModel, xuid: string, callback: proc (a0: pointer) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getProfile".} =
  discard

proc invitePlayers(self: MinecraftScreenModel, xuids: seq[string]) {.impl: "minecraftscreenmodel_invitePlayers".} =
  discard

proc showPlayerProfile(self: MinecraftScreenModel, xuid: string) {.impl: "minecraftscreenmodel_showPlayerProfile".} =
  discard

proc getXuidsInLobby(self: MinecraftScreenModel): seq[string] {.impl: "minecraftscreenmodel_getXuidsInLobby".} =
  @[]

proc isDirty(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isDirty".} =
  self.dirty

proc setIsDirty(self: MinecraftScreenModel, dirty: bool) {.impl: "minecraftscreenmodel_setIsDirty".} =
  self.dirty = dirty

proc needToRefreshPendingInvites(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_needToRefreshPendingInvites".} = self.game.getToastManager()[].getRefreshPendingInvites()

proc setRefreshPendingInvites(self: MinecraftScreenModel, refresh: bool) {.impl: "minecraftscreenmodel_setRefreshPendingInvites".} =
  self.game.getToastManager()[].setRefreshPendingInvites(refresh)

proc createHudContainerManagerController(self: MinecraftScreenModel): HudContainerManagerController {.impl: "minecraftscreenmodel_createHudContainerManagerController".} =
  newHudContainerManagerController(self.client.getLocalPlayer().getHudContainerManagerModel().lock())

proc getPlayerExp(self: MinecraftScreenModel): float32 {.impl: "minecraftscreenmodel_getPlayerExp".} =
  let f = self.client.getLocalPlayer().getLevelProgress()

  result = if 1'f32 < f: 1'f32 else: maxss(0'f32, f)

proc getPlayerLevel(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getPlayerLevel".} =
  self.client.getLocalPlayer().getPlayerLevel()

proc getAllPlayerEffects(self: MinecraftScreenModel): var seq[MobEffectInstance] {.impl: "minecraftscreenmodel_getAllPlayerEffects".} =
  self.client.getLocalPlayer().getAllEffects()

proc setPatchNotesModel(self: MinecraftScreenModel, model: ref PatchNotesModel) {.impl: "minecraftscreenmodel_setPatchNotesModel".} =
  discard

proc joinRealmsGame(self: MinecraftScreenModel, world: RealmsWorld, connection: pointer) {.impl: "minecraftscreenmodel_joinRealmsGame".} =
  discard

proc abortAllRealmsRequests(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_abortAllRealmsRequests".} = discard

proc isLevelLoadingProgressScreen(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isLevelLoadingProgressScreen".} =
  let chooser = self.client.getScreenChooser()
  chooser.isLevelLoadingProgressScreen(self.client.getScreen())

proc navigateToProgressScreen(self: MinecraftScreenModel, title: string, handler: ProgressHandler) {.impl: "minecraftscreenmodel_navigateToProgressScreen".} =
  self.client.getScreenChooser().pushProgressScreen(title, handler, false)

proc navigateToRealmsWorldProgressScreen(self: MinecraftScreenModel, title: string, handler: ProgressHandler, handler2: ProgressHandler) {.impl: "minecraftscreenmodel_navigateToRealmsWorldProgressScreen".} =
  discard

proc navigateToLocalWorldPickerScreen(self: MinecraftScreenModel, a0: string) {.impl: "minecraftscreenmodel_navigateToLocalWorldPickerScreen".} =
  self.client.getScreenChooser().pushLocalWorldPickerScreen(a0)

proc navigateToUGCViewerScreen(self: MinecraftScreenModel, callback: proc (a0: string, a1: string, a2: string) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_navigateToUGCViewerScreen".} =
  self.client.getScreenChooser().pushWorldSeedCatalogScreen(callback)

proc getRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus, a1: RealmsWorld) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getRealmsWorld".} =
  discard

proc getRealmsMembers(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus, a1: seq[RealmsInvitedPlayer]) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getRealmsMembers".} =
  discard

proc resetRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}, retry: proc (a0: int32) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_resetRealmsWorld".} =
  discard

proc openRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}, retry: proc (a0: int32) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_openRealmsWorld".} =
  discard

proc closeRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}, retry: proc (a0: int32) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_closeRealmsWorld".} =
  discard

proc setRealmsWorldInfo(self: MinecraftScreenModel, id: RealmsWorldId, name: string, description: string, a3: int32, a4: int32, a5: bool, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_setRealmsWorldInfo".} =
  discard

proc updateRealmsTrialAvailable(self: MinecraftScreenModel, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_updateRealmsTrialAvailable".} =
  discard

proc getRealmsInviteCount(self: MinecraftScreenModel, callback: proc (a0: RealmsAPIGenericStatus, a1: int32) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getRealmsInviteCount".} =
  discard

proc getCurrentGamertag(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getCurrentGamertag".} =
  ""

proc isPlayerSignedIn(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isPlayerSignedIn".} = false

proc showSignInButton(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_showSignInButton".} = false

proc signOut(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_signOut".} = discard

proc doNotSignIntoXbl(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_doNotSignIntoXbl".} =
  self.client.getOptions().setHasChosenNotToSignInToXbl(true)
  discard self.client.getOptions()
  Options.save()

proc silentSignin(self: MinecraftScreenModel, callback: proc (a0: pointer) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_silentSignin".} =
  discard

proc isRealmsEnabled(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealmsEnabled".} = false

proc isRealmsDisabledForBeta(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealmsDisabledForBeta".} = true

proc isSignedIn(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isSignedIn".} = false

proc isXBLEnabled(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isXBLEnabled".} =
  true

proc isXBLMultiplayerEnabled(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isXBLMultiplayerEnabled".} = false

proc isUPnPCompleted(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isUPnPCompleted".} = true

proc updateRealmsWhitelist(self: MinecraftScreenModel, id: RealmsWorldId, actions: SortedMap[string, RealmsAPIInviteAction], callback: proc (a0: RealmsAPIGenericStatus, a1: RealmsWorld) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_updateRealmsWhitelist".} =
  discard

proc sendRealmsWhitelistNotification(self: MinecraftScreenModel, xuids: seq[string]) {.impl: "minecraftscreenmodel_sendRealmsWhitelistNotification".} =
  discard

proc initializeRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, name: string, description: string, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_initializeRealmsWorld".} =
  discard

proc joinRealmsWorld(self: MinecraftScreenModel, world: RealmsWorld, callback: proc (a0: RealmsAPIGenericStatus, a1: RealmsAPIJoinStatus, a2: string, a3: int32, a4: bool) {.closure, raises: [].}, retry: proc (a0: int32) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_joinRealmsWorld".} =
  discard

proc getSubscriptionDetails(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus, a1: RealmsSubscriptionInfo) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getSubscriptionDetails".} =
  discard

proc getRealmsConfigDetails(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus, a1: RealmsRealmsConfigInfo) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getRealmsConfigDetails".} =
  discard

proc isConfigurableRealmEnvironment(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isConfigurableRealmEnvironment".} = false

proc updateRealmsConfig(self: MinecraftScreenModel, id: RealmsWorldId, config: string, callback: proc (a0: RealmsAPIGenericStatus, a1: string) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_updateRealmsConfig".} =
  discard

proc fireEventOptionsUpdated(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_fireEventOptionsUpdated".} =
  let eventing = self.game.getEventing()
  let options = self.client.getOptions()
  eventing.fireEventOptionsUpdated(options, self.client.getCurrentInputMode(), false)

proc fireEventFileTransmissionState(self: MinecraftScreenModel, direction: MinecraftEventingFileTransmissionDirection, state: MinecraftEventingFileTransmissionState, kind: MinecraftEventingFileTransmissionType, id: string, size: uint64, seconds: float64) {.impl: "minecraftscreenmodel_fireEventFileTransmissionState".} =
  discard

proc fireRemixExportEvent(self: MinecraftScreenModel, data: RemixExportData, outcome: MinecraftEventingExportOutcome) {.impl: "minecraftscreenmodel_fireRemixExportEvent".} =
  self.game.getEventing().fireRemixModelExportEvent(data, outcome)

proc fireEventScreenChanged(self: MinecraftScreenModel, screenName: string) {.impl: "minecraftscreenmodel_fireEventScreenChanged".} =
  let eventing = self.game.getEventing()
  let name = if screenName.len == 0: self.game.getScreenName() else: screenName
  eventing.fireEventScreenChanged(name, initHashMap[string, string]())

proc fetchRealmsWorlds(self: MinecraftScreenModel, callback: proc (a0: RealmsAPIGenericStatus, a1: seq[RealmsWorld]) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_fetchRealmsWorlds".} =
  discard

proc isRealmsCompatibilityCheckComplete(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isRealmsCompatibilityCheckComplete".} = true

proc realmsCompatibilityStatus(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_realmsCompatibilityStatus".} = 0

proc realmsCompatibility(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_realmsCompatibility".} = 0

proc setRealmsCompatibility(self: MinecraftScreenModel, compatibility: RealmsAPICompatibility) {.impl: "minecraftscreenmodel_setRealmsCompatibility".} =
  discard

proc leaveRealmsWorld(self: MinecraftScreenModel, id: RealmsWorldId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_leaveRealmsWorld".} =
  discard

proc getRealmsOnlinePlayers(self: MinecraftScreenModel, callback: proc (a0: RealmsAPIGenericStatus, a1: seq[RealmsWorld]) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_getRealmsOnlinePlayers".} =
  discard

proc checkRealmsPaymentService(self: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_checkRealmsPaymentService".} =
  discard

proc createRealmsWorld(self: MinecraftScreenModel, offerType: RealmsOfferType, period: RealmsOfferPeriod, tier: RealmsOfferTier, a3: bool, context: ref TransactionContext): bool {.impl: "minecraftscreenmodel_createRealmsWorld".} =
  false

proc listRealmsInvites(self: MinecraftScreenModel, callback: proc (a0: RealmsAPIGenericStatus, a1: seq[RealmsInvite]) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_listRealmsInvites".} =
  discard

proc acceptRealmsInvite(self: MinecraftScreenModel, id: RealmsInviteId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_acceptRealmsInvite".} =
  discard

proc rejectRealmsInvite(self: MinecraftScreenModel, id: RealmsInviteId, callback: proc (a0: RealmsAPIGenericStatus) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_rejectRealmsInvite".} =
  discard

proc isValidRealmName(self: MinecraftScreenModel, name: string): bool {.impl: "minecraftscreenmodel_isValidRealmName".} =
  false

proc getDevCreateRealmWithoutPurchase(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getDevCreateRealmWithoutPurchase".} =
  self.client.getOptions().getDevCreateRealmWithoutPurchase()

proc getCurrentRealm(self: MinecraftScreenModel): ptr RealmsWorld {.impl: "minecraftscreenmodel_getCurrentRealm".} =
  nil

proc generateFilePickerSettingsForScreenShots(self: MinecraftScreenModel): FilePickerSettings {.impl: "minecraftscreenmodel_generateFilePickerSettingsForScreenShots".} =
  construct(result)
  if self.client.getLevel() == nil:
    return
  let folder = self.client.getLevel().getScreenshotsFolder()
  result.addFileDescription("zip", I18n.get("utility.zipFile"), true)
  result.setDefaultFileName(I18n.get("item.portfolio.name"))
  result.setPickerType(FilePickerSettingsPickerType(2))
  let model {.cursor.} = self
  result.onFilePicked = proc (settings: FilePickerSettings, path: string) {.closure, raises: [].} =
    var picked = settings
    model.saveScreenshots(path, folder, picked)

proc saveScreenshots(self: MinecraftScreenModel, a0: string, a1: string, a2: var FilePickerSettings) {.impl: "minecraftscreenmodel_saveScreenshots".} =
  var status = 0'i32
  let zip = zipOpen64(a0, 0)
  var ok = false
  if zip != nil:
    var counter = 1'i32
    var buffer = newSeq[uint8](0x20000)
    let statusRef = addr status
    let counterRef = addr counter
    let bufferRef = addr buffer[0]

    discard McFile.forEachIn(a1, true, proc (path: string, info: pointer) {.closure, raises: [].} =
      let stat = cast[ptr McFileStat](info)
      if McFile.isDirectory(stat[]) or statusRef[] != 0:
        return

      let tm = McFile.getLastModifiedDateAsLocalTime(stat[])
      var date: ZipFileInfo
      date.sec = tm.sec
      date.min = tm.min
      date.hour = tm.hour
      date.mday = tm.mday
      date.mon = tm.mon
      date.year = tm.year

      var number = $counterRef[]
      if number.len < 2:
        number = "0" & number
      let name = number & "." & Util.getExtension(path)
      inc counterRef[]
      if name.find(".zip") >= 0:
        return
      statusRef[] = zipOpenNewFileInZip364(zip, name, date, 8, 7, 0, -15, 8, 0, "", 0'u32, 0)
      if statusRef[] != 0:
        return
      let file = stdioFopen(path, "rb")
      if file == nil:
        return
      while true:
        let count = stdioFread(bufferRef, 1'u32, 0x20000'u32, file)
        if count < 0x20000'u32:
          if stdioFeof(file) == 0:
            statusRef[] = -1
          if count == 0:
            break
        statusRef[] = zipWriteInFileInZip(zip, bufferRef, count)
        if statusRef[] != 0:
          break

      discard stdioFclose(file))
    status = zipClose(zip)
    ok = status == 0

  if a2.onOperationComplete != nil:
    a2.onOperationComplete(ok)

proc fetchScreenshotsPath(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_fetchScreenshotsPath".} =
  if self.client.getLevel() == nil: ""
  else: self.client.getLevel().getScreenshotsFolder()

proc getLevelSource(self: MinecraftScreenModel): LevelStorageSource {.impl: "minecraftscreenmodel_getLevelSource".} =
  self.client.getServerData().getLevelSource()

proc getUIDefRepo(self: MinecraftScreenModel): pointer {.impl: "minecraftscreenmodel_getUIDefRepo".} =
  self.game.getUIDefRepo()

proc getWorldPath(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getWorldPath".} =
  let level = self.client.getLevel()
  if level != nil and level.hasLevelStorage():
    return level.getLevelStorage().getFullPath()
  ""

proc createJpegCommentWriter(self: MinecraftScreenModel): ref JpegCommentWriter {.impl: "minecraftscreenmodel_createJpegCommentWriter".} =
  new result
  construct(result[], self.game)

proc addExternalServer(self: MinecraftScreenModel, a0: string, a1: string, a2: int32): bool {.impl: "minecraftscreenmodel_addExternalServer".} =
  (self.game.getExternalServer()[].addServer(a0, a1, a2) and 0xff) != 0

proc editExternalServer(self: MinecraftScreenModel, a0: int32, a1: string, a2: string, a3: int32) {.impl: "minecraftscreenmodel_editExternalServer".} =
  self.game.getExternalServer()[].editServer(a0, a1, a2, a3)

proc removeExternalServer(self: MinecraftScreenModel, a0: int32) {.impl: "minecraftscreenmodel_removeExternalServer".} =
  self.game.getExternalServer()[].removeServer(a0)

proc getExternalServerInfo(self: MinecraftScreenModel, a0: int32): ExternalServerInfo {.impl: "minecraftscreenmodel_getExternalServerInfo".} =
  self.game.getExternalServer()[].getServerInfo(a0)

proc getActiveDirectoryAuthenticationState(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getActiveDirectoryAuthenticationState".} = 0

proc setActiveDirectoryAuthenticationStateComplete(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_setActiveDirectoryAuthenticationStateComplete".} = discard

proc getActiveDirectoryUsername(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getActiveDirectoryUsername".} = ""

proc getActiveDirectoryIdentity(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getActiveDirectoryIdentity".} = ""

proc getActiveDirectoryRole(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getActiveDirectoryRole".} = false

proc getActiveDirectoryIsLicensed(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getActiveDirectoryIsLicensed".} = false

proc getActiveDirectoryIsNewUser(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getActiveDirectoryIsNewUser".} = false

proc getActiveDirectoryTrialsRemaining(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getActiveDirectoryTrialsRemaining".} = 0

proc setActiveDirectoryEulaAccepted(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_setActiveDirectoryEulaAccepted".} = discard

proc navigateToActiveDirectoryLogin(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_navigateToActiveDirectoryLogin".} = self.game.displayActiveDirectoryLoginDialog()

proc startExternalNetworkWorld(self: MinecraftScreenModel, a0: string, a1: string, a2: int32) {.impl: "minecraftscreenmodel_startExternalNetworkWorld".} =
  let thirdParty = self.game.getThirdPartyServerRepository()[].findThirdPartyInfo(a1)
  var info = SocialGameConnectionInfo(connectionType: -1, hostIp: a1, port: a2, unkc: "", thirdParty: thirdParty)
  self.client.startExternalNetworkWorld(info, a0, thirdParty.xblRequired)

proc getFixedInventorySlotCount(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getFixedInventorySlotCount".} =
  self.client.getLocalPlayer().getSupplies().getFixedInventorySlotCount()

proc isCatalogItemVisibleToStore(self: MinecraftScreenModel, model: var StoreCatalogItemModel): bool {.impl: "minecraftscreenmodel_isCatalogItemVisibleToStore".} =
  true

proc hasFixedInventory(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_hasFixedInventory".} =
  if self.client.getLocalPlayer().getSupplies().getFixedInventorySlotCount() < 1:
    return false
  if self.client.getLocalPlayer().getSupplies().getFixedInventorySlotCount() < 4:
    return self.client.getLevel().getLevelData().isEduLevel()
  false

proc sendStoreCatalogContentTypeQuery(self: MinecraftScreenModel, contentType: string) {.impl: "minecraftscreenmodel_sendStoreCatalogContentTypeQuery".} =
  discard

proc getStoreCatalogNavButtonSize(self: MinecraftScreenModel, contentType: string): int32 {.impl: "minecraftscreenmodel_getStoreCatalogNavButtonSize".} =
  0

proc getStoreCatalogItemByContentQueryType(self: MinecraftScreenModel, contentType: string, index: int32): StoreCatalogItemModel {.impl: "minecraftscreenmodel_getStoreCatalogItemByContentQueryType".} =
  self.emptyStoreCatalogItem

proc getStoreCatalogQueryTypeSize(self: MinecraftScreenModel, contentType: string): int32 {.impl: "minecraftscreenmodel_getStoreCatalogQueryTypeSize".} =
  0

proc getDevicePerfTier(self: MinecraftScreenModel): int32 {.impl: "minecraftscreenmodel_getDevicePerfTier".} =
  0

proc supportsDeviceAccounts(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_supportsDeviceAccounts".} = false

proc hasLocalDeviceEntitlements(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_hasLocalDeviceEntitlements".} = false

proc convertLocalEntitlementsToXBL(self: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreenmodel_convertLocalEntitlementsToXBL".} =
  discard

proc getPlayerCommandPermissionLevel(self: MinecraftScreenModel): CommandPermissionLevel {.impl: "minecraftscreenmodel_getPlayerCommandPermissionLevel".} =
  self.client.getLocalPlayer().getPermissions()

proc getPlayerCommandOrigin(self: MinecraftScreenModel): CommandOrigin {.impl: "minecraftscreenmodel_getPlayerCommandOrigin".} = newPlayerCommandOrigin(self.client.getLocalPlayer())

proc executeCommand(self: MinecraftScreenModel, a0: string): int32 {.impl: "minecraftscreenmodel_executeCommand".} =
  if not self.client.getLevel().hasCommandsEnabled():
    self.client.getGuiData().displaySystemMessage(ColorFormat.YELLOW & I18n.get("commands.generic.disabled"))
    return 0
  let player = self.client.getLocalPlayer()
  if player == nil:
    return 0
  var error = ""
  let origin = newPlayerCommandOrigin(player)
  let outcome = self.client.getServerData().getCommands()[].requestCommandExecution(origin, a0, error)
  if not outcome.isSuccess():
    player.displayLocalizableMessage(ColorFormat.RED & error, @[], false)
    return 0
  1

proc displaySystemMessage(self: MinecraftScreenModel, message: string) {.impl: "minecraftscreenmodel_displaySystemMessage".} =
  self.client.getGuiData().displaySystemMessage(message)

proc getCommands(self: MinecraftScreenModel): ptr MinecraftCommands {.impl: "minecraftscreenmodel_getCommands".} =
  self.client.getServerData().getCommands()

proc sendChatMessage(self: MinecraftScreenModel, a0: string) {.impl: "minecraftscreenmodel_sendChatMessage".} =
  var allowed = true
  if self.client.getLocalPlayer() != nil:
    allowed = self.client.getLocalPlayer().isChatAllowed()
  let privileged = true
  if allowed and privileged:
    let name = self.client.getLocalPlayer().getNameTag()
    let packet = newTextPacket(TextPacketType(1), name, a0, @[])
    self.client.getServerData().getPacketSender().send(packet)
    if not self.client.getOptions().getUseLocalServer() or not self.game.isHostingLocalDedicatedServer():
      self.client.getLocalPlayer().getEventing().fireEventPlayerMessageChat(name, a0)
  else:
    var text = ColorFormat.YELLOW
    if not privileged:
      text.add I18n.get("permissions.Communications")
    else:
      text.add I18n.get("permissions.chatmute")
    self.client.getGuiData().displayChatMessage("", text)

proc displayChatMessage(self: MinecraftScreenModel, user: string, message: string) {.impl: "minecraftscreenmodel_displayChatMessage".} =
  self.client.getGuiData().displayChatMessage(user, message)

proc getDevConsoleScreenMessages(self: MinecraftScreenModel): var seq[string] {.impl: "minecraftscreenmodel_getDevConsoleScreenMessages".} =
  self.game.getGuiData().getDevConsoleScreenMessages()

proc getLastDevConsoleMessage(self: MinecraftScreenModel): string {.impl: "minecraftscreenmodel_getLastDevConsoleMessage".} =
  self.game.getGuiData().getLastDevConsoleMessage()

proc sendDevConsoleMessage(self: MinecraftScreenModel, message: string) {.impl: "minecraftscreenmodel_sendDevConsoleMessage".} =
  self.game.getGuiData().displayDevConsoleMessage(message)

proc devConsoleExecuteCommand(self: MinecraftScreenModel, a0: string) {.impl: "minecraftscreenmodel_devConsoleExecuteCommand".} =
  var error = ""
  let player = self.client.getLocalPlayer()
  var origin: DevConsoleCommandOrigin
  if player == nil:
    origin = newDevConsoleCommandOrigin()
  else:
    origin = newDevConsoleCommandOrigin(player.getUniqueID(), player.getLevel())
  let outcome = self.client.getServerData().getCommands()[].requestCommandExecution(origin, a0, error)
  if not outcome.isSuccess():
    self.game.getGuiData().displayDevConsoleMessage(ColorFormat.RED & error)

proc setMaxDevConsoleMessages(self: MinecraftScreenModel, count: int32) {.impl: "minecraftscreenmodel_setMaxDevConsoleMessages".} =
  self.game.getGuiData().setDevConsoleMaxMessages(count)

proc isKeyboardEnabled(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isKeyboardEnabled".} = self.game.keyboardManager.isKeyboardEnabled()

proc isKeyboardActive(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isKeyboardActive".} = self.game.keyboardManager.isKeyboardActive()

proc toggleChatMute(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_toggleChatMute".} = self.game.getGuiData().toggleMuteChat()

proc updateTextBoxText(self: MinecraftScreenModel, text: string) {.impl: "minecraftscreenmodel_updateTextBoxText".} =
  AppPlatform.singleton().updateTextBoxText(text)

proc canInteractWhileKeyboardIsOpen(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_canInteractWhileKeyboardIsOpen".} = not self.game.keyboardManager.isKeyboardActive()

proc resetInput(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_resetInput".} = self.game.resetInput()

proc disableKeyboard(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_disableKeyboard".} = self.game.keyboardManager.disableKeyboard()

proc isFullscreenKeyboard(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_isFullscreenKeyboard".} = self.game.keyboardManager.isFullScreenKeyboard()

proc getEventing(self: MinecraftScreenModel): MinecraftEventing {.impl: "minecraftscreenmodel_getEventing".} =
  self.game.getEventing()

proc isPremiumOwnedMissing(self: MinecraftScreenModel, identity: PackIdVersion): bool {.impl: "minecraftscreenmodel_isPremiumOwnedMissing".} =
  false

proc getResourcePackManager(self: MinecraftScreenModel): ResourcePackManager {.impl: "minecraftscreenmodel_getResourcePackManager".} =
  self.game.getResourcePackManager()

proc getServerResourcePackManager(self: MinecraftScreenModel): ResourcePackManager {.impl: "minecraftscreenmodel_getServerResourcePackManager".} =
  self.client.getServerData().getResourceLoader()

proc getResourcePackDownloadManager(self: MinecraftScreenModel, a0: string): ResourcePackFileDownloaderManager {.impl: "minecraftscreenmodel_getResourcePackDownloadManager".} =
  self.game.getResourcePackDownloadManager(a0)

proc isAnyDownloadActive(self: MinecraftScreenModel, ids: seq[string]): bool {.impl: "minecraftscreenmodel_isAnyDownloadActive".} =
  self.game.getDownloadMonitor()[].isDownloadActiveForAny(ids)

proc areAnyDownloadsActive(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_areAnyDownloadsActive".} = self.game.getDownloadMonitor()[].areAnyDownloadsActive()

proc triggerNpcUpdateTelemetry(self: MinecraftScreenModel, npc: Npc) {.impl: "minecraftscreenmodel_triggerNpcUpdateTelemetry".} =
  self.client.getLocalPlayer().getEventing().fireEventNpcPropertiesUpdated(npc)

proc triggerBoardTextUpdatedTelemetry(self: MinecraftScreenModel, board: ChalkboardBlockEntity) {.impl: "minecraftscreenmodel_triggerBoardTextUpdatedTelemetry".} =
  self.client.getLocalPlayer().getEventing().fireEventBoardTextUpdated(board)

proc setSimPaused(self: MinecraftScreenModel, paused: bool) {.impl: "minecraftscreenmodel_setSimPaused".} =
  self.client.getServerData().setSimTimePause(paused)
  if paused:
    self.client.muteAudio()
  else:
    self.client.unMuteAudio()

proc getSimPaused(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_getSimPaused".} = self.client.getServerData().getSimPaused()

proc triggerPortfolioExportedTelemetry(self: MinecraftScreenModel, a0: int32, a1: int32) {.impl: "minecraftscreenmodel_triggerPortfolioExportedTelemetry".} =
  self.client.getLocalPlayer().getEventing().fireEventPortfolioExported(a0, a1)

proc triggerWorldExportedTelemetry(self: MinecraftScreenModel, a0: int64, a1: uint64) {.impl: "minecraftscreenmodel_triggerWorldExportedTelemetry".} =
  discard

proc readEndPoem(self: MinecraftScreenModel): seq[string] {.impl: "minecraftscreenmodel_readEndPoem".} =
  var text = ""
  let manager = self.game.getResourcePackManager()
  discard manager.loadText(ResourceLocation(path: "credits/end.txt", fileSystem: ResourceFileSystem(0)), text)
  Util.splitLines(text)

proc isPremiumLocked(self: MinecraftScreenModel, manifest: PackManifest): bool {.impl: "minecraftscreenmodel_isPremiumLocked".} =
  false

proc isPremium(self: MinecraftScreenModel, manifest: PackManifest): bool {.impl: "minecraftscreenmodel_isPremium".} =
  result = true
  if int32(manifest.getPackCategory()) != 2:
    result = true

proc supportsClipboard(self: MinecraftScreenModel): bool {.impl: "minecraftscreenmodel_supportsClipboard".} = AppPlatform.singleton().supportsClipboard()

proc setClipboard(self: MinecraftScreenModel, text: string) {.impl: "minecraftscreenmodel_setClipboard".} =
  AppPlatform.singleton().setClipboard(text)

proc makeBackupOfLevel(self: MinecraftScreenModel, a0: LevelSummary) {.impl: "minecraftscreenmodel_makeBackupOfLevel".} =
  let suffix = "-" & I18n.get("generator.old")
  let source = self.client.getServerData().getLevelSource()
  let path = source.getBasePath() & "/" & a0.id
  discard McFile.copyDirectory(path, path & suffix)
  discard source.renameLevel(a0.id & suffix, a0.name & suffix)

proc getWorldTemplateManager(self: MinecraftScreenModel): ptr WorldTemplateManager {.impl: "minecraftscreenmodel_getWorldTemplateManager".} =
  self.worldTemplateManager

proc runRegionalOfferChecks(self: MinecraftScreenModel) {.impl: "minecraftscreenmodel_runRegionalOfferChecks".} = self.game.runRegionalOfferChecks()

proc getPackManifestFactory(self: MinecraftScreenModel): ptr PackManifestFactory {.impl: "minecraftscreenmodel_getPackManifestFactory".} =
  self.game.getPackManifestFactory()

proc initiateRemix3DExport(self: MinecraftScreenModel, a0: BlockPos, a1: proc (a0: bool) {.closure, raises: [].}): Unk {.impl: "minecraftscreenmodel_initiateRemix3DExport".} =
  discard

proc initiateGLBFileSave(self: MinecraftScreenModel, a0: string, a1: string, a2: proc () {.closure, raises: [].}) {.impl: "minecraftscreenmodel_initiateGLBFileSave".} =
  discard

proc construct(self: var MinecraftScreenModelSkinPackCollectionInfo) {.impl: "minecraftscreenmodel_constructV2".} =
  self.nameToIndex.clear()
  self.idToIndex.clear()
  self.packs = @[]

proc construct(self: var MinecraftScreenModelSkinPackCollectionInfo, other: MinecraftScreenModelSkinPackCollectionInfo) {.impl: "minecraftscreenmodel_constructV3".} =
  self.nameToIndex = other.nameToIndex
  self.idToIndex = other.idToIndex
  self.packs = other.packs
