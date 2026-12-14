import api

proc construct(self: var GameSession, network: NetworkHandler, serverHandler: ServerNetworkHandler, sender: LoopbackPacketSender, clientHandler: NetEventCallback, level: Level, gameMode: GameMode) {.impl: "gamesession_construct".} =
  self.network = network
  self.level = nil
  self.gameMode = gameMode
  self.serverNetworkHandler = serverHandler
  self.unk10 = nil
  self.clientNetworkHandler = clientHandler
  self.loopbackPacketSender = sender
  self.level = level
  self.level.setPacketSender(self.loopbackPacketSender)
  let callback: NetEventCallback = if self.serverNetworkHandler != nil: self.serverNetworkHandler else: self.unk10
  self.level.setNetEventCallback(callback)
  self.loopbackPacketSender.setUserList(addr self.level.getUsers())
  self.level.setFinishedInitializing()
  if self.clientNetworkHandler != nil:
    self.loopbackPacketSender.addLoopbackCallback(self.clientNetworkHandler)
  self.network.setNetEventCallback(self.serverNetworkHandler)

proc setLevel(self: var GameSession, level: Level) {.impl: "gamesession_setLevel".} =
  self.level = level
  self.level.setPacketSender(self.loopbackPacketSender)
  let callback: NetEventCallback = if self.serverNetworkHandler != nil: self.serverNetworkHandler else: self.unk10
  self.level.setNetEventCallback(callback)
  self.loopbackPacketSender.setUserList(addr self.level.getUsers())
  self.level.setFinishedInitializing()

proc construct(self: var GameSession, network: NetworkHandler, callback: NetEventCallback, sender: LoopbackPacketSender) {.impl: "gamesession_constructV2".} =
  self.network = network
  self.level = nil
  self.gameMode = nil
  self.serverNetworkHandler = nil
  self.unk10 = callback
  self.clientNetworkHandler = nil
  self.loopbackPacketSender = sender
  self.network.setNetEventCallback(callback)

proc destruct(self: var GameSession) {.impl: "gamesession_destruct".} =
  if self.clientNetworkHandler != nil:
    self.loopbackPacketSender.removeLoopbackCallback(self.clientNetworkHandler)
  self.loopbackPacketSender.setUserList(nil)
  self.network.setNetEventCallback(nil)

  if self.clientNetworkHandler != nil:
    self.clientNetworkHandler.destruct()
  self.clientNetworkHandler = nil
  if self.unk10 != nil:
    self.unk10.destruct()
  self.unk10 = nil
  if self.serverNetworkHandler != nil:
    self.serverNetworkHandler.destruct()
  self.serverNetworkHandler = nil
  if self.gameMode != nil:
    self.gameMode.destruct()
  self.gameMode = nil
  if self.level != nil:
    self.level.destruct()
  self.level = nil

proc tick(self: var GameSession) {.impl: "gamesession_tick".} =
  if self.gameMode != nil:
    self.gameMode.tick()
  if self.level != nil:
    self.level.tick()

proc setGameMode(self: var GameSession, gameMode: GameMode) {.impl: "gamesession_setGameMode".} =
  self.gameMode = gameMode
  if self.serverNetworkHandler != nil:
    self.serverNetworkHandler.gameMode = self.gameMode

proc getNetEventCallback(self: var GameSession): NetEventCallback {.impl: "gamesession_getNetEventCallback".} =
  if self.serverNetworkHandler != nil:
    return self.serverNetworkHandler
  self.unk10
