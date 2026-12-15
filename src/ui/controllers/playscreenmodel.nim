import std/tables
import api

proc networkWorldsOf(self: PlayScreenModel, networkType: NetworkWorldType): ptr seq[NetworkWorldInfo] =
  case networkType
  of nwtFriends: addr self.friendsWorlds
  of nwtServers: addr self.serverWorlds
  of nwtLan: addr self.lanWorlds
  else: nil

proc construct(self: PlayScreenModel, game: MinecraftGame, client: ClientInstance) {.impl: "playscreenmodel_construct".} =
  construct(MinecraftScreenModel(self), game, client)
  self.playDirty = false
  self.realmsStatus = 0
  self.lastPlayerCountUpdate = 0
  self.partitionIndex = 0
  self.pendingInviteCount = 0
  self.unk12c = 0
  self.unk130 = 0
  self.unk13c = 0
  self.unk150 = 0
  self.realmsFirstFetchComplete = false
  self.unk148 = 0
  self.unk144 = 3
  self.unk138 = false
  self.unk14c = 0

proc resetUpdateIntervals(self: PlayScreenModel) {.impl: "playscreenmodel_resetUpdateIntervals".} =
  self.unk130 = 0
  self.lastPlayerCountUpdate = 0
  self.unk13c = 0
  self.unk144 = 3
  self.unk148 = 0
  self.unk138 = false
  self.unk14c = 0

proc destruct(self: PlayScreenModel) {.impl: "playscreenmodel_destruct".} =
  discard

proc navigateToEditWorldScreen(self: PlayScreenModel, index: int32) {.impl: "playscreenmodel_navigateToEditWorldScreen".} =
  if index >= 0 and index < self.localWorlds.len:
    self.localWorlds[index].markAsDirty()
    let chooser = self.game.getScreenChooser()
    chooser.pushEditWorldScreen(self.localWorlds[index].getLevelSummary())

proc isValidWorld(self: PlayScreenModel, index: int32, worldType: WorldType, networkType: NetworkWorldType): bool {.impl: "playscreenmodel_isValidWorld".} =
  if index < 0:
    return false
  var count = 0'i32
  case int32(worldType)
  of 0:
    count = int32(self.localWorlds.len)
  of 1:
    let list = self.networkWorldsOf(networkType)
    if list != nil:
      count = int32(list[].len)
  of 2:
    if self.isSignedIn():
      count = int32(self.realmsWorlds.len)
  of 3:
    count = int32(self.thirdPartyServerWorlds.len)
  of 5:
    count = self.worldTemplateManager[].getWorldTemplateSize()
  else:
    discard
  count > index

proc getLocalWorldAtIndex(self: PlayScreenModel, index: int32): ptr LocalWorldInfo {.impl: "playscreenmodel_getLocalWorldAtIndex".} =
  if index >= 0 and index < self.localWorlds.len:
    return addr self.localWorlds[index]
  nil

proc navigateToAddEditExternalScreen(self: PlayScreenModel, index: int32) {.impl: "playscreenmodel_navigateToAddEditExternalScreen".} =
  self.game.getScreenChooser().pushAddEditExternalServerScreen(index)

proc refresh(self: PlayScreenModel, worldType: WorldType) {.impl: "playscreenmodel_refresh".} =
  self.playDirty = false
  let now = steadyClockNowNs()
  let kind = int32(worldType)
  if self.nextUpdateTimes[kind] < now:
    case kind
    of 0:
      let source = self.game.getPrimaryClientInstance().getServerData().getLevelSource()
      self.populateLocalWorldsFromStorageSource(source, self.localWorlds, true, true)
    of 1: self.populateNetworkWorlds()
    of 2: self.fetchRealmsWorldsForPlayScreen()
    of 3: self.fetchThirdPartyServerWorlds()
    else: discard
    self.nextUpdateTimes[kind] = now + 5_000_000_000'i64

proc setIsDirty(self: PlayScreenModel, dirty: bool) {.impl: "playscreenmodel_setIsDirty".} =
  self.playDirty = dirty

proc populateLocalWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_populateLocalWorlds".} =
  let source = self.game.getPrimaryClientInstance().getServerData().getLevelSource()
  self.populateLocalWorldsFromStorageSource(source, self.localWorlds, true, true)

proc populateNetworkWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_populateNetworkWorlds".} =
  var friends: seq[NetworkWorldInfo]
  var external: seq[NetworkWorldInfo]
  for id, server in self.game.getExternalServer()[].getExternalServers()[].pairs:
    external.add initNetworkWorldInfo(server[])
  var lan: seq[NetworkWorldInfo]
  var listed: HashSet[uint64]
  var servers = self.game.getPrimaryClientInstance().getServerData().getServerLocator().getServerList()
  stdSort(servers, proc (a, b: PingedCompatibleServer): bool = a.unk0 < b.unk0)
  for server in servers.mitems:
    var known = false
    for world in friends:
      if world.getOwnerName() == server.unk0:
        known = true
    for world in external.mitems:
      if world.getOwnerName() == server.unk0:
        known = true
      if self.areExternalAndRemoteServerSame(world.getExternalServer()[], server):
        let target = world.getExternalServer()
        target[].setProtocol(cast[int32](uint32(cast[uint64](server.unk8) shr 32)))
        target[].setVersion(server.unk10)
        target[].setTitle(server.unk0)
        target[].setPlayers(cast[int32](uint32(cast[uint64](server.unk14) and 0xffffffff'u64)))
        target[].setMaxPlayers(cast[int32](uint32(cast[uint64](server.unk14) shr 32)))
        known = true
        world.updateExternalServer()
    if not known and server.unk0.len != 0:
      if server.guid != rakUnassignedGuid().g and listed.containsOrIncl(server.guid):
        continue
      lan.add initNetworkWorldInfo(server)
  self.friendsWorlds.setLen(0)
  self.serverWorlds.setLen(0)
  self.lanWorlds.setLen(0)
  for world in friends:
    self.friendsWorlds.add world
  for world in external.mitems:
    self.serverWorlds.add world
    let locator = self.game.getPrimaryClientInstance().getServerData().getServerLocator()
    locator.addCustomServer(world.getExternalServer()[].getIP(), world.getExternalServer()[].getPort())
  for world in lan:
    self.lanWorlds.add world
  self.playDirty = true

proc fetchRealmsWorldsForPlayScreen(self: PlayScreenModel) {.impl: "playscreenmodel_fetchRealmsWorldsForPlayScreen".} =
  discard

proc fetchThirdPartyServerWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_fetchThirdPartyServerWorlds".} =
  let w = weak(self)
  self.getThirdPartyServerRepository()[].fetch(proc (servers: seq[ThirdPartyServer]) {.closure, raises: [].} =
    let model = w.lock()
    if model != nil:
      model.thirdPartyServerWorlds.setLen(0)
      for server in servers:
        model.thirdPartyServerWorlds.add initNetworkWorldInfo(server)
      model.playDirty = true)

proc isDirty(self: PlayScreenModel): bool {.impl: "playscreenmodel_isDirty".} =
  self.playDirty

proc passLicenseCheck(self: PlayScreenModel, world: var LocalWorldInfo): bool {.impl: "playscreenmodel_passLicenseCheck".} =
  true

proc startLocalWorld(self: PlayScreenModel, world: LocalWorldInfo) {.impl: "playscreenmodel_startLocalWorld".} =
  var target = world
  if not target.getLevelSummary().isEditionCompatible():
    self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.editionMismatch")
  elif not target.getLevelSummary().isNetworkCompatible():
    self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.futureVersion")
  elif self.passLicenseCheck(target):
    self.startLocalWorld(target)

proc hasEditionMismatch(self: PlayScreenModel, world: var LocalWorldInfo): bool {.impl: "playscreenmodel_hasEditionMismatch".} =
  not world.getLevelSummary().isEditionCompatible()

proc willCauseDataLossUponSave(self: PlayScreenModel, world: var LocalWorldInfo): bool {.impl: "playscreenmodel_willCauseDataLossUponSave".} =
  not world.getLevelSummary().isNetworkCompatible()

proc startLocalWorld(self: PlayScreenModel, world: var LocalWorldInfo) {.impl: "playscreenmodel_startLocalWorldV2".} =
  if self.game.isInGame():
    return
  if self.game.isStartingGame():
    return

  let summary = world.getLevelSummary()
  let contentId = summary.unk34

  let contentKey = ""
  self.game.startLocalServer(summary.id, summary.name, contentId, contentKey, initLevelSettings())

proc startNetworkWorld(self: PlayScreenModel, world: NetworkWorldInfo, networkType: NetworkWorldType) {.impl: "playscreenmodel_startNetworkWorld".} =
  var target = world
  case networkType
  of nwtLan: self.startRemoteNetworkWorld(target)
  of nwtServers: self.startExternalNetworkWorld(target)
  of nwtFriends: self.startXBLiveNetworkWorld(target)
  of nwtThirdParty: self.start3PNetworkWorld(target)
  else: discard

proc startRemoteNetworkWorld(self: PlayScreenModel, world: var NetworkWorldInfo) {.impl: "playscreenmodel_startRemoteNetworkWorld".} =
  let self {.cursor.} = self
  let server = world.getRemoteServer()[]
  self.game.getEventing().fireEventStartWorld(MinecraftEventingNetworkType(1), "")
  let handler = newGameServerConnectProgressHandler(proc () {.closure, raises: [].} =
    self.game.joinMultiplayer(initSocialGameConnectionInfo(server.address, ThirdPartyInfo()), false))
  self.game.getScreenChooser().pushNetworkProgressScreen("joining_multiplayer_remote_server", handler)

proc startExternalNetworkWorld(self: PlayScreenModel, world: var NetworkWorldInfo) {.impl: "playscreenmodel_startExternalNetworkWorld".} =
  let server = world.getExternalServer()[]
  self.startExternalNetworkWorld(server.name, server.address, server.port)

proc startXBLiveNetworkWorld(self: PlayScreenModel, world: var NetworkWorldInfo) {.impl: "playscreenmodel_startXBLiveNetworkWorld".} =
  discard

proc start3PNetworkWorld(self: PlayScreenModel, world: var NetworkWorldInfo) {.impl: "playscreenmodel_start3PNetworkWorld".} =
  let server = world.getExternalServer()[]
  let thirdParty = world.getThirdPartyServerInfo()[]
  var info = SocialGameConnectionInfo(connectionType: -1, hostIp: server.getAddress(), port: server.getPort(), unkc: "", thirdParty: thirdParty)
  self.client.startExternalNetworkWorld(info, server.getName(), thirdParty.xblRequired)

proc getWorldCount(self: PlayScreenModel, worldType: WorldType, networkType: NetworkWorldType): int32 {.impl: "playscreenmodel_getWorldCount".} =
  case int32(worldType)
  of 0:
    return int32(self.localWorlds.len)
  of 1:
    let list = self.networkWorldsOf(networkType)
    if list != nil:
      return int32(list[].len)
  of 2:
    if self.isSignedIn():
      return int32(self.realmsWorlds.len)
  of 3:
    return int32(self.thirdPartyServerWorlds.len)
  of 5:
    return self.worldTemplateManager[].getWorldTemplateSize()
  else:
    discard
  0

proc getWorldTemplateAtIndex(self: PlayScreenModel, index: int32): WorldTemplateInfo {.impl: "playscreenmodel_getWorldTemplateAtIndex".} =
  self.worldTemplateManager[].getWorldTemplateAtIndex(index)

proc handleWorldTemplateClicked(self: PlayScreenModel, index: int32) {.impl: "playscreenmodel_handleWorldTemplateClicked".} =
  let info = self.worldTemplateManager[].getWorldTemplateAtIndex(index)
  if info == nil:
    return

  self.navigateToWorldTemplateScreen(info)

proc getNetworkWorldAtIndex(self: PlayScreenModel, index: int32, networkType: NetworkWorldType): ptr NetworkWorldInfo {.impl: "playscreenmodel_getNetworkWorldAtIndex".} =
  if index < 0:
    return nil
  let list = self.networkWorldsOf(networkType)
  if list == nil or index >= list[].len:
    return nil
  addr list[][index]

proc getRealmWorldAtIndex(self: PlayScreenModel, index: int32): ptr RealmsWorld {.impl: "playscreenmodel_getRealmWorldAtIndex".} =
  if index < 0:
    return nil
  if self.isSignedIn() and index < self.realmsWorlds.len:
    return addr self.realmsWorlds[index]
  nil

proc getThirdPartyServerWorldAtIndex(self: PlayScreenModel, index: int32): ptr NetworkWorldInfo {.impl: "playscreenmodel_getThirdPartyServerWorldAtIndex".} =
  if index >= 0 and index < self.thirdPartyServerWorlds.len:
    return addr self.thirdPartyServerWorlds[index]
  nil

proc setForceUpdate(self: PlayScreenModel) {.impl: "playscreenmodel_setForceUpdate".} =
  self.unk130 = 0
  self.lastPlayerCountUpdate = 0
  self.unk13c = 0
  self.unk144 = 3
  self.unk148 = 0
  self.unk138 = false
  self.unk14c = 0
  for i in 0 ..< 6:
    self.nextUpdateTimes[i] = 0

proc getWeakPtr(self: PlayScreenModel): PlayScreenModel {.impl: "playscreenmodel_getWeakPtr".} =
  self

proc populateLocalWorldsFromStorageSource(self: PlayScreenModel, source: LevelStorageSource, dest: var seq[LocalWorldInfo], a2: bool, a3: bool) {.impl: "playscreenmodel_populateLocalWorldsFromStorageSource".} =
  var summaries: seq[LevelSummary]
  var known: SortedMap[string, LevelSummary]
  var anyDirty = false
  for info in dest:
    if info.isDirty():
      anyDirty = true
    else:
      let summary = info.getLevelSummary()
      known[summary.id] = summary
  source.getLevelList(known, summaries)
  stdSort(summaries, proc (a, b: LevelSummary): bool = a < b)
  if not anyDirty and dest.len == summaries.len:
    var same = true
    for i in 0 ..< summaries.len:
      if dest[i].getLevelSummary() != summaries[i]:
        same = false
        break
    if same:
      return
  dest.setLen(0)
  let current = int32(SharedConstants.CurrentStorageVersion)
  for summary in summaries:

    if int32(summary.storageVersion) <= current:
      dest.add initLocalWorldInfo(summary)

  self.playDirty = true

proc areExternalAndRemoteServerSame(self: PlayScreenModel, external: ExternalServer, remote: PingedCompatibleServer): bool {.impl: "playscreenmodel_areExternalAndRemoteServerSame".} =
  let remoteText = $cast[cstring](remote.address.toString(true, '|'))
  var externalText = external.getIP()
  externalText.add "|"
  externalText.add $external.getPort()
  remoteText == externalText

proc populateRealmsWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_populateRealmsWorlds".} =
  discard

proc generateFilePickerSettingsForImport(self: PlayScreenModel, callback: proc (a0: var LevelArchiverResult) {.closure, raises: [].}): FilePickerSettings {.impl: "playscreenmodel_generateFilePickerSettingsForImport".} =
  result = self.game.getLevelArchiver()[].generateFilePickerSettings(LevelArchiverExportType(0), Util.EMPTY_STRING)
  result.setPickerType(FilePickerSettingsPickerType(1))
  let game {.cursor.} = self.game
  result.onFilePicked = proc (settings: FilePickerSettings, path: string) {.closure, raises: [].} =
    let imported = proc (outcome: var LevelArchiverResult) {.closure, raises: [].} =
      game.repopulatePlayScreenWorlds()
      game.schedulePopScreen(1)
      if outcome.code != 0:

        if callback != nil:
          callback(outcome)
      else:

        var list: seq[LevelSummary]
        ExternalFileLevelStorageSource.addLevelSummaryIfExists(list, outcome.path)
    discard game.getLevelArchiver()[].importLevel(path, imported)
    game.getScreenChooser().pushImportExportProgressScreen("progressScreen.message.importing", "import")

proc repopulateLocalWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_repopulateLocalWorlds".} =
  let source = self.game.getPrimaryClientInstance().getServerData().getLevelSource()
  self.populateLocalWorldsFromStorageSource(source, self.localWorlds, true, true)

proc getPendingInviteCount(self: PlayScreenModel): int32 {.impl: "playscreenmodel_getPendingInviteCount".} =
  self.pendingInviteCount

proc getRealmsFirstFetchComplete(self: PlayScreenModel): bool {.impl: "playscreenmodel_getRealmsFirstFetchComplete".} =
  self.realmsFirstFetchComplete

proc getRealmsStatus(self: PlayScreenModel): int32 {.impl: "playscreenmodel_getRealmsStatus".} =
  self.realmsStatus

proc sortRealmsWorlds(self: PlayScreenModel, a0: string, a1: var seq[RealmsWorld]) {.impl: "playscreenmodel_sortRealmsWorlds".} =
  discard

proc updateOwnerInfo(self: PlayScreenModel) {.impl: "playscreenmodel_updateOwnerInfo".} =
  discard

proc getWorlds(self: PlayScreenModel): ptr seq[pointer] {.impl: "playscreenmodel_getWorlds".} =
  addr self.worlds

proc getLastPlayerCountUpdate(self: PlayScreenModel): ptr int64 {.impl: "playscreenmodel_getLastPlayerCountUpdate".} =
  addr self.lastPlayerCountUpdate

proc fetchInviteCount(self: PlayScreenModel) {.impl: "playscreenmodel_fetchInviteCount".} =
  discard

proc fetchTrialAvailability(self: PlayScreenModel) {.impl: "playscreenmodel_fetchTrialAvailability".} =
  discard

proc fetchRealmsPlayerCounts(self: PlayScreenModel) {.impl: "playscreenmodel_fetchRealmsPlayerCounts".} =
  discard

proc initializeRealmsWorlds(self: PlayScreenModel) {.impl: "playscreenmodel_initializeRealmsWorlds".} =
  discard

proc uploadLocalWorldFile(self: PlayScreenModel, a0: string, a1: int32) {.impl: "playscreenmodel_uploadLocalWorldFile".} =
  discard

proc uploadArchivedFile(self: PlayScreenModel, a0: string) {.impl: "playscreenmodel_uploadArchivedFile".} =
  discard

proc getLoadingPacks(self: PlayScreenModel, a0: PackType): seq[ResourceLocation] {.impl: "playscreenmodel_getLoadingPacks".} =
  self.game.getContentManager()[].getLoadingPacks(a0)

proc getPartitionIndex(self: PlayScreenModel): int32 {.impl: "playscreenmodel_getPartitionIndex".} =
  self.partitionIndex
