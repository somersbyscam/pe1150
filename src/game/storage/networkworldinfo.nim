import api

proc resetFields(self: var NetworkWorldInfo, worldType: int32) =
  self.worldType = WorldInfoType(worldType)
  self.playerCount = ""
  self.ownerName = ""
  self.worldName = ""
  self.gameType = ""
  self.version = ""
  zeroMem(addr self.friendGame, sizeof(self.friendGame))
  self.thirdPartyInfo = default(ThirdPartyInfo)

proc construct(self: var NetworkWorldInfo, other: NetworkWorldInfo) {.impl: "networkworldinfo_construct".} =
  self = other

proc destruct(self: var NetworkWorldInfo) {.impl: "networkworldinfo_destruct".} =
  discard

proc construct(self: var NetworkWorldInfo, server: var ExternalServer) {.impl: "networkworldinfo_constructV2".} =
  self.resetFields(2)
  self.externalServer = server
  construct(self.remoteServer)
  self.updateExternalServer()

proc updateExternalServer(self: var NetworkWorldInfo) {.impl: "networkworldinfo_updateExternalServer".} =
  self.ownerName = self.externalServer.getName()
  self.gameType = GameTypeConv.gameTypeToString(GameType(-1))
  if self.externalServer.getTitle().len == 0:
    self.status = WorldInfoStatus(1)
    self.playerCount = I18n.get("achievement.unknown")
    self.worldName = I18n.get("progressScreen.message.locating")
  else:
    self.status = WorldInfoStatus(0)
    self.playerCount = Util.format("%i/%i", [fmtArg(self.externalServer.getPlayers()), fmtArg(self.externalServer.getMaxPlayers())])
    self.worldName = self.externalServer.getTitle()
    self.version = self.externalServer.getVersion()
    if self.externalServer.getPlayers() == self.externalServer.getMaxPlayers():
      self.status = WorldInfoStatus(2)

proc construct(self: var NetworkWorldInfo, server: var PingedCompatibleServer) {.impl: "networkworldinfo_constructV3".} =
  self.resetFields(1)
  construct(self.externalServer)
  self.remoteServer = server
  self.status = WorldInfoStatus(0)

  let players = cast[int32](uint32(cast[uint64](server.unk14) and 0xffffffff'u64))
  let maxPlayers = cast[int32](uint32(cast[uint64](server.unk14) shr 32))
  self.playerCount = Util.format("%i/%i", [fmtArg(players), fmtArg(maxPlayers)])
  self.ownerName = server.unk0
  if server.unk4.len == 0:
    self.worldName = $cast[cstring](server.address.toString(false, '|'))
  else:
    self.worldName = server.unk4
  self.gameType = GameTypeConv.gameTypeToString(GameType(cast[int32](uint32(cast[uint64](server.unk8) and 0xffffffff'u64))))
  self.version = server.unk10
  if players == maxPlayers:
    self.status = WorldInfoStatus(2)

proc construct(self: var NetworkWorldInfo, game: pointer) {.impl: "networkworldinfo_constructV4".} =
  self.resetFields(3)
  construct(self.externalServer)
  construct(self.remoteServer)
  self.status = WorldInfoStatus(0)
  discard game

proc construct(self: var NetworkWorldInfo, server: ThirdPartyServer) {.impl: "networkworldinfo_constructV5".} =
  self.resetFields(2)
  construct(self.externalServer, -1, server.getTitle(), server.getUrl(), int32(server.getPort()))
  construct(self.remoteServer)
  self.thirdPartyInfo = server.getConnectionInfo()

proc getThirdPartyServerInfo(self: var NetworkWorldInfo): ptr ThirdPartyInfo {.impl: "networkworldinfo_getThirdPartyServerInfo".} =
  addr self.thirdPartyInfo

proc getPlayerCount(self: NetworkWorldInfo): string {.impl: "networkworldinfo_getPlayerCount".} =
  self.playerCount

proc getOwnerName(self: NetworkWorldInfo): string {.impl: "networkworldinfo_getOwnerName".} =
  self.ownerName

proc getUpdatedHeader(self: NetworkWorldInfo): string {.impl: "networkworldinfo_getUpdatedHeader".} =
  self.ownerName

proc getWorldName(self: NetworkWorldInfo): string {.impl: "networkworldinfo_getWorldName".} =
  if self.version.len == 0:
    self.worldName
  else:
    let version = Util.format("v%s", [fmtArg(self.version)])
    Util.format("%s - %s", [fmtArg(self.worldName), fmtArg(version)])

proc getVersion(self: NetworkWorldInfo): string {.impl: "networkworldinfo_getVersion".} =
  Util.format("v%s", [fmtArg(self.version)])

proc setWorldName(self: var NetworkWorldInfo, name: string) {.impl: "networkworldinfo_setWorldName".} =
  self.worldName = name

proc setPlayerCount(self: var NetworkWorldInfo, count: string) {.impl: "networkworldinfo_setPlayerCount".} =
  self.playerCount = count

proc getExternalServer(self: var NetworkWorldInfo): ptr ExternalServer {.impl: "networkworldinfo_getExternalServer".} =
  addr self.externalServer

proc getRemoteServer(self: var NetworkWorldInfo): ptr PingedCompatibleServer {.impl: "networkworldinfo_getRemoteServer".} =
  addr self.remoteServer

proc getFriendGame(self: var NetworkWorldInfo): pointer {.impl: "networkworldinfo_getFriendGame".} =
  addr self.friendGame

proc `==`(self: NetworkWorldInfo, other: NetworkWorldInfo): bool {.impl: "networkworldinfo_operator".} =
  self.ownerName == other.ownerName and self.worldName == other.worldName and
    self.gameType == other.gameType and self.playerCount == other.playerCount
