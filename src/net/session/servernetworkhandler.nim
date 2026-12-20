import api
import game/components/componentstypes
import game/commands/commandstypes

func floorToInt(x: float32): int32 =
  result = low(int32)
  if x >= -2147483648.0'f32 and x < 2147483648.0'f32:
    result = ftoi(x)
  if x < float32(result):
    result = result -% 1

proc tokenKeyTrusted(token: WebToken, trustedKeys: seq[string]): bool =
  let x5u = token.headerInfo.get("x5u", toJson("")).asString("")
  let alg = token.headerInfo.get("alg", toJson("")).asString("")
  var known = false
  for algorithm in WebToken.algorithms:
    if algorithm.name == alg:
      known = true
      break
  known and x5u != "" and x5u in trustedKeys

proc chainUnsigned(chain: UnverifiedCertificate, trustedKeys: seq[string]): Certificate =
  var keys = trustedKeys
  var ok = tokenKeyTrusted(chain.rawToken, keys)
  var parent: Certificate = nil
  if chain.parentUnverified != nil:
    parent = chainUnsigned(chain.parentUnverified, keys)
    if parent != nil:
      let authority = parent.isCertificateAuthority()
      if not ok and authority:
        keys.add(parent.getIdentityPublicKey())
        ok = tokenKeyTrusted(chain.rawToken, keys)
  if not ok:
    return nil
  newCertificate(chain, parent)

proc verifyUnsigned(request: ConnectionRequest, trustedKeys: seq[string], time: int64): bool =
  request.certificate = nil
  let certificate = chainUnsigned(request.certificateData, trustedKeys)
  if certificate != nil:
    if tokenKeyTrusted(request.rawToken, @[certificate.getIdentityPublicKey()]):
      request.certificate = request.validate(certificate, time)
  request.certificate != nil and request.rawToken != nil

proc verifySelfSignedUnsigned(request: ConnectionRequest): bool =
  request.certificate = nil
  let certificate = chainUnsigned(request.certificateData, @[request.certificateData.getIdentityPublicKey()])
  if certificate != nil:
    request.certificate = request.validate(certificate, certificate.getNotBeforeDate())
  request.certificate != nil and request.rawToken != nil

proc packKey(self: ServerNetworkHandler, identity: PackIdVersion): string =
  for key, value in self.packKeys.pairs:
    if key == identity:
      return value
  ""

proc isHostPack(pack: ResourcePack): bool =
  int32(pack.category) == 3 or (int32(pack.category) == 2 and int32(pack.origin) == 5)

proc construct(self: ServerNetworkHandler, callbacks: GameCallbacks, level: Level, gameMode: GameMode, network: NetworkHandler, keyManager: PrivateKeyManager, locator: ServerLocator, sender: PacketSender, skinFactory: var SkinInfoFactory, whitelist: var Whitelist, ops: var OpsList, hostPlayer: Player, hostUuid: MceUUID, a12: int32, a13: bool, a14: seq[string], a15: string, maxPlayers: int32, commands: var MinecraftCommands, api: MinecraftApiApi, app: IMinecraftApp, a20: HashMap[PackIdVersion, string]) {.impl: "servernetworkhandler_construct".} =
  self.levelListener = LevelListener()
  self.gameCallbacks = callbacks
  self.level = level
  self.gameMode = gameMode
  self.network = network
  self.privateKeyManager = keyManager
  self.serverLocator = locator
  self.packetSender = sender
  self.skinInfoFactory = addr skinFactory
  self.whitelistActive = false
  self.whitelist = addr whitelist
  self.opsList = addr ops
  self.unk34 = a13
  self.unk35 = false
  self.unkc8 = a12
  self.commands = addr commands
  self.api = api
  self.app = app
  self.unkd8 = nil
  self.tenantId = ""
  self.unke0 = 0
  self.hostPlayer = hostPlayer
  self.hostUuid = hostUuid
  self.serverName = ""
  self.unk100 = a15
  self.trustedKeys = @[]
  self.maxNumPlayers = maxPlayers
  self.pendingRequests = initHashMap[NetworkIdentifier, ConnectionRequest](10)
  self.isTrial = false
  self.packKeys = a20
  self.allowIncoming = false
  self.serverName = ""
  self.serverLocator.stopAnnouncingServer()
  self.unk38 = self.network.getLocalNetworkId()
  self.trustedKeys.add(TrustedKeys.AuthServicePublicKey)
  for key in a14:
    if key != "":
      if key notin self.trustedKeys:
        self.trustedKeys.add(key)
  self.level.addListener(self.levelListener)
  if self.app.isEduMode():
    self.unkd8 = ClassroomModeNetworkHandler()

proc disallowIncomingConnections(self: ServerNetworkHandler) {.impl: "servernetworkhandler_disallowIncomingConnections".} =
  self.allowIncoming = false
  self.serverName = ""
  self.serverLocator.stopAnnouncingServer()

proc destruct(self: ServerNetworkHandler) {.impl: "servernetworkhandler_destruct".} =
  self.level.removeListener(self.levelListener)
  self.packKeys.clear()
  self.pendingRequests.clear()
  self.trustedKeys = @[]
  self.unkd8 = nil

proc displayGameMessage(self: ServerNetworkHandler, source: string, message: string) {.impl: "servernetworkhandler_displayGameMessage".} =
  self.packetSender.send(newTextPacket(TextPacketType(1), source, message, @[]))

proc onTransferRequest(self: ServerNetworkHandler, id: NetworkIdentifier, address: string, port: int32) {.impl: "servernetworkhandler_onTransferRequest".} =
  let packet = TransferPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.address = address
  packet.port = uint16(cast[uint32](port) and 0xffff'u32)
  self.packetSender.send(id, packet)

proc disconnectClient(self: ServerNetworkHandler, id: NetworkIdentifier, message: string, skipMessage: bool) {.impl: "servernetworkhandler_disconnectClient".} =
  let packet = DisconnectPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.hideDisconnectionMessage = skipMessage
  packet.message = message
  self.packetSender.send(id, packet)
  self.packetSender.flush(id)
  self.onDisconnect(id, message, skipMessage)
  self.pendingRequests.del(id)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: TextPacket) {.impl: "servernetworkhandler_handle".} =
  let p = self.getPlayer(source)
  if p != nil:
    if self.api.network().handleChatEvent(p, TextPacketType(int32(packet.textType)), packet.message):
      return
  if packet.textType == 1:
    if packet.message[0] != '/':
      self.packetSender.send(newTextPacket(TextPacketType(1), packet.source, packet.message, @[]))
      self.level.getEventing().fireEventPlayerMessageChat(packet.source, packet.message)

proc getPlayer(self: ServerNetworkHandler, id: NetworkIdentifier): Player {.impl: "servernetworkhandler_getPlayer".} =
  for p in self.level.getUsers():
    if id.idType == p.clientId.idType and id.equalsTypeData(p.clientId):
      return p
  nil

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: CommandStepPacket) {.impl: "servernetworkhandler_handleV2".} =
  let context = packet.createCommandContext(CommandContextType(0), self.level)
  if context == nil:
    self.disconnectClient(source, "disconnectionScreen.disconnected", false)
    return
  context.setSourceId(source)
  if not self.level.hasCommandsEnabled():
    context.output.bag.json["statusCode"] = toJson(mcCommandsDisabled.getFullCode())
    context.output.bag.json["statusMessage"] = toJson("commands.generic.disabled")
    self.commands[].routeError(context)
  elif context.asyncCommandStarted():
    self.commands[].sendOutput(context)
  else:
    discard self.commands[].validateCommandPerms(context.commandName, int32(context.version))
    discard self.commands[].executeCommand(context)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: CommandBlockUpdatePacket) {.impl: "servernetworkhandler_handleV3".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let region = p.getRegion()
  if packet.isBlock:
    let blockEntity = region.getBlockEntity(packet.pos)
    if blockEntity == nil:
      return
    if not blockEntity.isType(BlockEntityType.betCommandBlock):
      return
    CommandBlockEntity(blockEntity).updateBlock(region, packet.command, packet.name, CommandBlockMode(int32(packet.mode)),
      packet.conditional, packet.redstoneMode, packet.lastOutput, packet.trackOutput)
    return
  let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
  if entity == nil:
    return
  let component = entity.getCommandBlockComponent()
  if component == nil:
    return
  component.onCommandBlockUpdate(packet.command, packet.lastOutput, packet.trackOutput, packet.name)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: SpawnExperienceOrbPacket) {.impl: "servernetworkhandler_handleV4".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  ExperienceOrb.spawnOrbs(p.getRegion(), packet.pos, packet.count, ExperienceOrbDropType(0), p)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: RequestChunkRadiusPacket) {.impl: "servernetworkhandler_handleV5".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  ServerPlayer(p).setClientChunkRadius(uint32(packet.radius))

proc getServerPlayer(self: ServerNetworkHandler, id: NetworkIdentifier): ServerPlayer {.impl: "servernetworkhandler_getServerPlayer".} =
  let p = self.getPlayer(id)
  if self.hostPlayer != p:
    return ServerPlayer(p)
  nil

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: MapInfoRequestPacket) {.impl: "servernetworkhandler_handleV6".} =
  if self.level.doesMapExist(packet.mapId):
    let savedData = self.level.getMapSavedData(packet.mapId)
    self.packetSender.send(source, newClientboundMapItemDataPacket(savedData, self.level))
    self.packetSender.send(source, savedData.getFullDataPacket())

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: UpdateTradePacket) {.impl: "servernetworkhandler_handleV7".} =
  discard

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: UpdateEquipPacket) {.impl: "servernetworkhandler_handleV8".} =
  discard

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: AdventureSettingsPacket) {.impl: "servernetworkhandler_handleV9".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  p.abilities.setAbility("flying", (packet.flags and 0x200'u32) != 0'u32)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ShowCreditsPacket) {.impl: "servernetworkhandler_handleV10".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if packet.state == 1:
    self.level.resumePlayer(p)
    p.changeDimension(DimensionId.Overworld)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ResourcePackChunkRequestPacket) {.impl: "servernetworkhandler_handleV11".} =
  let manager = self.network.getResourcePackUploadManager(self.packetSender, source, packet.packId)
  manager.uploadChunk(int32(packet.chunkIndex))

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: BossEventPacket) {.impl: "servernetworkhandler_handleV12".} =
  let boss = self.level.fetchEntity(packet.bossId, false)
  let player = Player(self.level.fetchEntity(packet.playerId, false))
  if boss != nil and player != nil:
    let bossComponent = boss.getBossComponent()
    if bossComponent != nil:
      if packet.eventType == 3:
        bossComponent[].unRegisterPlayer(player)
      elif packet.eventType == 1:
        bossComponent[].registerPlayer(player)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: StructureBlockUpdatePacket) {.impl: "servernetworkhandler_handleV13".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let region = p.getRegion()
  let blockEntity = region.getBlockEntity(packet.pos)
  if blockEntity == nil:
    return
  if not blockEntity.isType(BlockEntityType.betStructureBlock):
    return
  let structure = StructureBlockEntity(blockEntity)
  structure.changeStructureType(StructureBlockEntityStructureType(int32(packet.structureType)))
  structure.setStructureData(packet.data)
  structure.setShowBoundingBox(packet.unk74)
  if not packet.unk75:
    return
  structure.setPowered(region, packet.pos, true)
  structure.setPowered(region, packet.pos, false)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: BlockPickRequestPacket) {.impl: "servernetworkhandler_handleV14".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  var item = initItemInstance()
  let region = p.getRegion()
  let full = region.getBlockAndData(packet.pos)
  let blk = Block.mBlocks[full.id.value]
  if blk.getMaterial().isType(MaterialType(0)):
    return
  if blk.getMaterial().isLiquid():
    return
  item = blk.asItemInstance(region, packet.pos, int32(full.data))
  if item.isNull():
    return
  let blockEntity = region.getBlockEntity(packet.pos)
  if blockEntity != nil:
    item.addCustomUserData(blockEntity, region)
    let supplies = p.getSupplies()
    supplies.setItem(p.getSupplies().getLinkedSlot(int32(packet.slot)), item, ContainerID(0))
    p.sendInventorySlot(int32(packet.slot))

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: SetDifficultyPacket) {.impl: "servernetworkhandler_handleV15".} =
  self.level.setDifficulty(Difficulty(int32(packet.difficulty)))

proc onDisconnect(self: ServerNetworkHandler, id: NetworkIdentifier, message: string, skipMessage: bool) {.impl: "servernetworkhandler_onDisconnect".} =
  self.pendingRequests.del(id)
  self.network.setCloseConnection(id)
  for p in self.level.getUsers():
    if p.clientId.idType == id.idType and p.clientId.equalsTypeData(id):
      if not self.api.players().handlePlayerLeftEvent(p) and not skipMessage:
        var text: string
        if self.unk100 == "realms":
          text = ColorFormat.YELLOW & "%multiplayer.player.left.realms"
        else:
          text = ColorFormat.YELLOW & "%multiplayer.player.left"
        self.packetSender.send(TextPacket.createTranslated(text, @[p.unkfb0]))
      ServerPlayer(p).disconnect()
      self.level.getLevelStorage().save(p)
      p.remove()
      break
  if self.level.simPaused:
    self.level.forceFlushRemovedPlayers()
  self.updateServerAnnouncement()

proc updateServerAnnouncement(self: ServerNetworkHandler) {.impl: "servernetworkhandler_updateServerAnnouncement".} =
  if self.allowIncoming:
    var count: int32 = 0
    for p in self.level.getUsers():
      if not p.isRemoved():
        inc count
    self.serverLocator.announceServer(self.serverName, self.level.getLevelData().getLevelName(),
      self.level.getLevelData().getGameType(), count, self.maxNumPlayers)

proc allowIncomingPacketId(self: ServerNetworkHandler, id: NetworkIdentifier, packetId: int32): bool {.impl: "servernetworkhandler_allowIncomingPacketId".} =
  if packetId < 0x5e:
    if self.getPlayer(id) != nil:
      return true
    if (packetId or 4) == 5 or packetId == 4 or packetId == 8 or packetId == 0x55:
      return true
    self.disconnectClient(id, "disconnectionScreen.unexpectedPacket", false)
    return false
  self.disconnectClient(id, "disconnectionScreen.unknownPacket", false)
  false

proc sendPlayStatus(self: ServerNetworkHandler, id: NetworkIdentifier, status: int32) =
  let packet = PlayStatusPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.status = status
  self.packetSender.send(id, packet)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: LoginPacket) {.impl: "servernetworkhandler_handleV16".} =
  if not self.allowIncoming:
    return
  if self.getPlayer(source) != nil:
    return
  let protocol = packet.protocolVersion
  let current = SharedConstants.NetworkProtocolVersion
  if protocol != current:
    self.sendPlayStatus(source, if protocol >= current: 2 else: 1)
    if protocol < current:
      self.disconnectClient(source, "disconnectionScreen.outdatedClient", false)
    else:
      self.disconnectClient(source, "disconnectionScreen.outdatedServer", false)
    return
  if int32(packet.connectionType) != int32(ord(self.level.getLevelData().isEduLevel())):
    let edu = self.level.getLevelData().isEduLevel()
    self.sendPlayStatus(source, int32(ord(edu)) + 5)
    if edu:
      self.disconnectClient(source, "disconnectionScreen.editionMismatchVanillaToEdu", false)
    else:
      self.disconnectClient(source, "disconnectionScreen.editionMismatchEduToVanilla", false)
    return
  let request = packet.connectionRequest
  if request == nil:
    self.disconnectClient(source, "disconnectionScreen.disconnected", false)
    return
  let time = systemClockNowNs() div 1000000000
  if not verifyUnsigned(request, self.trustedKeys, time) and
      (self.unk34 or not verifySelfSignedUnsigned(request)):
    if request.getCertificate() != nil:
      discard request.getCertificate().isValid()
      discard request.getCertificate().getNotBeforeDate()
      discard request.getCertificate().getExpirationDate()
    discard verifySelfSignedUnsigned(request)
    if request.getCertificate() != nil:
      discard request.getCertificate().getIdentityPublicKey()
    self.disconnectClient(source, "disconnectionScreen.notAuthenticated", false)
    return
  let certificate = request.getCertificate()
  if self.app.isEduMode() and not self.app.isDedicatedServer() and self.tenantId.len != 0:
    if self.tenantId != request.getTenantId():
      self.sendPlayStatus(source, 4)
      self.disconnectClient(source, "disconnectionScreen.disconnected", false)
      return
  if self.whitelistActive:
    if not self.whitelist[].isAllowed(ExtendedCertificate.getIdentity(certificate), ExtendedCertificate.getXuid(certificate)):
      self.disconnectClient(source, "disconnectionScreen.notAllowed", false)
      return
  let skin = request.getSkinData()
  if skin.len != 0x2000 and skin.len != 0x4000:
    self.disconnectClient(source, "disconnectionScreen.invalidSkin", false)
    return
  let encrypted = self.network.getEncryptedPeerForUser(source)
  if encrypted == nil:
    if self.network.getPeerForUser(source) == nil:
      self.disconnectClient(source, "disconnectionScreen.disconnected", false)
      return
    self.pendingRequests[source] = newConnectionRequest(request)
    self.onClientAuthenticated(source, certificate)
    return
  self.pendingRequests[source] = newConnectionRequest(request)
  var random = initCryptoRandomRandom()
  let salt = random.getBytes(0x10)
  destruct(random)
  let clientKey = newKeyManager(certificate.getIdentityPublicKey(), CryptoAsymmetricSystem(5))
  let secret = self.privateKeyManager.computeSecret(clientKey)
  let handshake = ServerToClientHandshakePacket()
  handshake.unk4 = 2
  handshake.unk8 = 1
  handshake.serverPublicKey = self.privateKeyManager.getPublicKey()
  handshake.serverToken = salt
  self.packetSender.send(source, handshake)
  self.packetSender.flush(source)
  encrypted.enableEncryption(CryptoHash.hash(CryptoHashHashType(2), salt & secret))

proc onClientAuthenticated(self: ServerNetworkHandler, id: NetworkIdentifier, certificate: Certificate) {.impl: "servernetworkhandler_onClientAuthenticated".} =
  if self.getActivePlayerCount() >= self.maxNumPlayers:
    if not (self.whitelistActive and self.whitelist[].isIgnoringPlayerLimit(ExtendedCertificate.getIdentity(certificate),
        ExtendedCertificate.getXuid(certificate))):
      self.disconnectClient(id, "disconnectionScreen.serverFull", false)
      return
  let existing = self.level.getPlayer(ExtendedCertificate.getIdentity(certificate))
  if existing != nil:
    if existing.isLocalPlayer():
      self.disconnectClient(id, "disconnectionScreen.loggedinOtherLocation", false)
      return
    self.disconnectClient(existing.clientId, "disconnectionScreen.loggedinOtherLocation", false)
  self.sendPlayStatus(id, 0)
  var packs: seq[ResourcePackInfoData]
  let manager = self.level.getClientResourcePackManager()
  let first = manager.getStack(ResourcePackStackType(2))
  let second = manager.getStack(ResourcePackStackType(1))
  for pack in first.getStack():
    if isHostPack(pack):
      packs.add(initResourcePackInfoData(pack.getPackId(), pack.getVersion(), pack.getManifest().getPackSize(),
        self.packKey(pack.getManifest().getIdentity())))
  for pack in second.getStack():
    if isHostPack(pack):
      packs.add(initResourcePackInfoData(pack.getPackId(), pack.getVersion(), pack.getManifest().getPackSize(),
        self.packKey(pack.getManifest().getIdentity())))
  let info = ResourcePacksInfoPacket()
  info.unk4 = 2
  info.unk8 = 1
  info.mustAccept = self.level.getLevelData().isTexturepacksRequired()
  info.behaviorPacks = @[]
  info.resourcePacks = packs
  self.packetSender.send(id, info)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ClientToServerHandshakePacket) {.impl: "servernetworkhandler_handleV17".} =
  if source in self.pendingRequests:
    self.onClientAuthenticated(source, self.pendingRequests.getOrDefault(source).getCertificate())
    return
  self.disconnectClient(source, "disconnectionScreen.disconnected", false)

proc isServerFull(self: ServerNetworkHandler): bool {.impl: "servernetworkhandler_isServerFull".} =
  self.maxNumPlayers <= self.getActivePlayerCount()

proc uploadRequestedPacks(self: ServerNetworkHandler, source: NetworkIdentifier, stack: ResourcePackStack, ids: var SortedSet[string]) =
  for pack in stack.getStack():
    if isHostPack(pack):
      let packId = pack.getPackId().asString()
      if packId in ids:
        let manager = self.network.getResourcePackUploadManager(self.packetSender, source, packId)
        manager.uploadResourcePack(packId, pack.getResourceLocation(), pack.isZipped())
        ids.excl(packId)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ResourcePackClientResponsePacket) {.impl: "servernetworkhandler_handleV18".} =
  case packet.response
  of 1:
    if source in self.pendingRequests:
      self.disconnectClient(source, "", true)
  of 2:
    var ids = packet.packIds
    self.uploadRequestedPacks(source, self.level.getClientResourcePackManager().getStack(ResourcePackStackType(2)), ids)
    self.uploadRequestedPacks(source, self.level.getClientResourcePackManager().getStack(ResourcePackStackType(1)), ids)
  of 3:
    var identities: seq[PackIdVersion]
    for pack in self.level.getClientResourcePackManager().getStack(ResourcePackStackType(2)).getStack():
      identities.add(initPackIdVersion(pack.getPackId(), pack.getVersion()))
    for pack in self.level.getClientResourcePackManager().getStack(ResourcePackStackType(1)).getStack():
      identities.add(initPackIdVersion(pack.getPackId(), pack.getVersion()))
    let stack = ResourcePackStackPacket()
    stack.unk4 = 2
    stack.unk8 = 1
    stack.behaviorPacks = @[]
    stack.resourcePacks = identities
    stack.mustAccept = self.level.getLevelData().isTexturepacksRequired()
    self.packetSender.send(source, stack)
  of 4:
    if source in self.pendingRequests:
      self.sendLoginMessageLocal(source, self.pendingRequests.getOrDefault(source))
      return
    self.disconnectClient(source, "disconnectionScreen.disconnected", false)
  else:
    discard

proc sendLoginMessageLocal(self: ServerNetworkHandler, id: NetworkIdentifier, request: ConnectionRequest) {.impl: "servernetworkhandler_sendLoginMessageLocal".} =
  let player = self.createNewPlayer(id, request)
  self.updateServerAnnouncement()
  self.sendLevelData(player, id)
  let commandList = self.commands[].getParser().serializeAvailableCommands()
  let packet = AvailableCommandsPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.commands = commandList
  packet.unk10 = "{}"
  self.packetSender.send(id, packet)
  self.sendAdditionalLevelData(player, id)

proc onReady_ClientGeneration(self: ServerNetworkHandler, player: Player, id: NetworkIdentifier) {.impl: "servernetworkhandler_onReadyClientGeneration".} =
  if self.api.players().handlePlayerJoinedEvent(player):
    return
  var text: string
  if self.unk100 == "realms":
    text = ColorFormat.YELLOW & "%multiplayer.player.joined.realms"
  else:
    text = ColorFormat.YELLOW & "%multiplayer.player.joined"
  let params = @[player.unkfb0]
  self.packetSender.sendBroadcast(player.getClientId(), TextPacket.createTranslated(text, params))
  if int32(player.getPermissions()) > 1 and not self.unk35:
    let report = self.level.getServerResourcePackManager().getPackSourceReport()
    if report != nil and report[].hasErrors():
      var errors: string
      if self.unk100 == "realms":
        errors = ColorFormat.RED & "%multiplayer.packErrors.realms"
      else:
        errors = ColorFormat.RED & "%multiplayer.packErrors"
      self.packetSender.send(player.getClientId(), TextPacket.createTranslated(errors, params))
      self.unk35 = true

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: MovePlayerPacket) {.impl: "servernetworkhandler_handleV19".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if p.getRuntimeID().id != packet.runtimeId.id:
    return
  if p.unkf98 != 0:
    return
  if p.unkf9c:
    return
  if p.ride != nil:
    p.ySlideOffset = 0
    p.setPreviousPosRot(p.pos, p.rot)
    p.ride.positionRider(p, 0.0'f32)
    p.setRot(packet.rot)
  else:
    p.setPreviousPosRot(p.pos, p.rot)
    var y = packet.pos.y
    y = maxss(y, -128.0'f32)
    if 512.0'f32 < packet.pos.y:
      y = 512.0'f32
    let newPos = Vec3(x: packet.pos.x, y: y, z: packet.pos.z)
    let old = p.getPosOld()
    p.velocity = Vec3(x: newPos.x - old.x, y: newPos.y - old.y, z: newPos.z - old.z)
    if packet.mode == 1 and not p.isAlive():
      p.setPos(newPos)
      p.setRot(packet.rot)
    else:
      p.onGround = packet.onGround
      p.checkMovementStats(Vec3(x: newPos.x - p.pos.x, y: newPos.y - p.pos.y, z: newPos.z - p.pos.z))
      let steps = if not p.unkd7 and p.onGround: 1'i32 else: 3'i32
      p.lerpTo(newPos, packet.rot, steps)
  p.yHeadRot = packet.yHeadRot
  if p.ride == nil:
    p.checkBlockCollisions()
  p.getDimension().sendPacketForEntity(p, packet, p)

proc getPlayer(self: ServerNetworkHandler, id: NetworkIdentifier, runtimeId: EntityRuntimeID): Player {.impl: "servernetworkhandler_getPlayerV2".} =
  let p = self.getPlayer(id)
  if p == nil:
    return nil
  if p.getRuntimeID().id != runtimeId.id:
    return nil
  p

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: RiderJumpPacket) {.impl: "servernetworkhandler_handleV20".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if not p.isRiding():
    return
  let ride = Mob(p.ride)
  if not ride.canPowerJump():
    return
  ride.onPlayerJump(packet.jumpStrength)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: RemoveBlockPacket) {.impl: "servernetworkhandler_handleV21".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if not p.isAlive():
    return
  let region = p.getRegion()
  let full = region.getBlockAndData(packet.pos)
  if not (p.distanceTo(initVec3(packet.pos)) > 14.0'f32):
    p.swing()
    let blk = Block.mBlocks[full.id.value]
    let allowed = blk.playerWillDestroy(p, packet.pos, int32(full.data))
    if blk != nil and allowed:
      self.level.broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(packet.pos),
        int32(full.id.value) or (int32(full.data) shl 8), nil)
      if p.isSurvival() and p.canDestroy(blk):
        blk.playerDestroy(p, packet.pos, int32(full.data))
      blk.destroy(region, packet.pos, int32(full.data), p)
      self.level.broadcastLevelEvent(LevelEvent(0xe11),
        Vec3(x: float32(packet.pos.x), y: float32(packet.pos.y), z: float32(packet.pos.z)), 0, nil)
    if allowed:
      return
  let update = UpdateBlockPacket()
  update.unk4 = 2
  update.unk8 = 1
  update.pos = packet.pos
  update.blockId = full.id.value
  update.data = full.data
  update.flags = 3
  self.packetSender.send(update)

proc activateWhitelist(self: ServerNetworkHandler) {.impl: "servernetworkhandler_activateWhitelist".} =
  self.whitelistActive = true

proc onPlayerReady(self: ServerNetworkHandler, a0: Player) {.impl: "servernetworkhandler_onPlayerReady".} =
  discard

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: MobEquipmentPacket) {.impl: "servernetworkhandler_handleV22".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if p.getRuntimeID().id != packet.runtimeId.id:
    return
  if self.unk38.idType == p.clientId.idType and self.unk38.equalsTypeData(p.clientId):
    return
  let copy = MobEquipmentPacket()
  copy.unk4 = 2
  copy.unk8 = 1
  copy.runtimeId = packet.runtimeId
  copy.item = initItemInstance(packet.item)
  copy.slot = packet.slot
  copy.selectedSlot = packet.selectedSlot
  copy.unk48 = false
  copy.containerId = packet.containerId
  copy.slotByte = uint8(cast[uint32](packet.slot) and 0xff'u32)
  copy.selectedSlotByte = uint8(cast[uint32](packet.selectedSlot) and 0xff'u32)
  copy.containerIdByte = packet.containerId
  let item = initItemInstance(packet.item)
  if not item.valid or item.item == nil or item.isNull():
    discard copy.item.assign(ItemInstance.EMPTY_ITEM)
  if packet.containerId == 0x77:
    p.setOffhandSlot(packet.item)
  elif packet.containerId == 0x7b:
    p.getSupplies().selectSlot(packet.selectedSlot, ContainerID(0x7b))
  elif packet.slot < 0:
    p.getSupplies().unlinkSlot(packet.selectedSlot)
    p.getSupplies().selectSlot(packet.selectedSlot, ContainerID(0))
  elif packet.item.getId() == 0:
    p.getSupplies().unlinkSlot(packet.slot)
    p.getSupplies().selectSlot(packet.selectedSlot, ContainerID(0))
  else:
    let supplies = p.getSupplies()
    let itemSlot = supplies.getLinkedSlotForItem(packet.slot)
    let linked = supplies.getLinkedSlot(packet.selectedSlot)
    supplies.selectSlot(packet.selectedSlot, ContainerID(0))
    discard supplies.moveToSelectedSlot(packet.slot, ContainerID(0))
    if linked == -1:
      supplies.unlinkSlot(itemSlot)
    else:
      discard supplies.linkSlot(itemSlot, linked)
  copy.unk48 = true
  p.getDimension().sendPacketForEntity(p, copy, p)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: MoveEntityPacket) {.impl: "servernetworkhandler_handleV23".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let entity = self.level.getRuntimeEntity(packet.data.runtimeId, false)
  if entity == nil:
    return
  if not entity.isRider(p):
    return
  if entity.getControllingPlayer().id != p.getUniqueID().id:
    return
  let pos = entity.getPos()
  entity.setPreviousPosRot(pos, entity.rot)
  let target = packet.data.pos
  let distSq = (target.z - pos.z) * (target.z - pos.z) + (target.x - pos.x) * (target.x - pos.x) +
    (target.y - pos.y) * (target.y - pos.y)
  if not (distSq > 0.0'f32):
    entity.setPos(target)
    entity.setRot(packet.data.getRot())
  else:
    entity.lerpTo(target, packet.data.getRot(), 3)
  if entity.hasCategory(EntityCategory(2)):
    Mob(entity).setYHeadRot(packet.data.getYHeadRot())
  if entity.isRide():
    for rider in entity.riders:
      entity.positionRider(rider, 0.0'f32)
  let copy = MoveEntityPacket()
  copy[] = packet[]
  copy.unk4 = 2
  copy.unk8 = 1
  entity.getDimension().sendPacketForEntity(entity, copy, nil)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: MobArmorEquipmentPacket) {.impl: "servernetworkhandler_handleV24".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if p.getRuntimeID().id != packet.runtimeId.id:
    return
  if self.unk38.idType == p.clientId.idType and self.unk38.equalsTypeData(p.clientId):
    return
  let copy = newMobArmorEquipmentPacket(packet)
  copy.unkc4 = true
  p.getDimension().sendPacketForEntity(p, copy, p)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: InteractPacket) {.impl: "servernetworkhandler_handleV25".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if not p.isAlive():
    return
  let target = self.level.getRuntimeEntity(packet.targetId, false)
  if target == nil or p.distanceTo(target) > 12.0'f32:
    p.interactTargetId = EntityUniqueID(id: -1)
    return
  case packet.action
  of 1:
    p.swing()
    discard self.gameMode.interact(p, target)
  of 2:
    p.swing()
    self.gameMode.attack(p, target)
  of 3:
    if not target.isRider(p):
      return
    p.stopRiding(true, false)
  of 4:
    let uniqueId = target.getUniqueID()
    p.interactTargetId = uniqueId
  of 6:
    let containerComponent = p.ride.getContainerComponent()
    if containerComponent == nil or containerComponent.container.containerType == ContainerType.ctFixedInventory:
      p.openInventory()
    else:
      discard containerComponent.openContainer(p)
  else:
    return

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: AnimatePacket) {.impl: "servernetworkhandler_handleV26".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let action = packet.action
  if action < 0x80:
    if uint32(action) - 4'u32 < 2'u32:
      p.getDimension().sendPacketForEntity(p, packet, p)
    else:
      if action != 1:
        return
      if packet.runtimeId.id != p.getRuntimeID().id:
        return
      p.swing()
      p.getDimension().sendPacketForEntity(p, packet, p)
    return
  if action != 0x80 and action != 0x81:
    return
  let ride = p.getRide()
  if ride == nil:
    return
  if not ride.hasCategory(EntityCategory(0x20100)):
    return
  if not ride.isRider(p):
    return
  Boat(ride).setRowingTime(Side(if action == 0x80: 1 else: 0), packet.data)

proc sendBlockResync(self: ServerNetworkHandler, pos: BlockPos, full: FullBlock) =
  let update = UpdateBlockPacket()
  update.unk4 = 2
  update.unk8 = 1
  update.pos = pos
  update.blockId = full.id.value
  update.data = full.data
  update.flags = 3
  self.packetSender.send(update)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: UseItemPacket) {.impl: "servernetworkhandler_handleV27".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if not p.isAlive():
    return
  var item = initItemInstance(packet.item)
  if not item.valid:
    return
  discard p.abilities.getCommandPermissions()
  if packet.slot != p.getSupplies().getSelectedSlot().slot:
    return
  if packet.face < 0:
    p.unk1084 = p.tickCount
    discard self.gameMode.useItem(p, item)
    return
  # a bucket empties its damage value as a block id
  if item.item == Item.mBucket and not item.item.isValidAuxValue(int32(item.getAuxValue())): return
  let blk = p.getRegion().getBlock(packet.pos)
  if not (p.distanceTo(initVec3(packet.pos)) > 12.0'f32) and not blk.isType(Block.mInvisibleBedrock) and
      blk.blockId.value == packet.blockId and (p.isSneaking() or not blk.use(p, packet.pos)):
    let saved = p.pos
    p.setPos(packet.playerPos)
    let corner = initVec3(packet.pos)
    let used = self.gameMode.useItemOn(p, item, packet.pos, packet.face,
      Vec3(x: corner.x + packet.clickPos.x, y: corner.y + packet.clickPos.y, z: corner.z + packet.clickPos.z))
    p.setPos(saved)
    if used:
      return
  self.sendBlockResync(packet.pos, p.getRegion().getBlockAndData(packet.pos))
  let side = packet.pos.relative(packet.face, 1)
  self.sendBlockResync(side, p.getRegion().getBlockAndData(packet.pos.relative(packet.face, 1)))

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: EntityEventPacket) {.impl: "servernetworkhandler_handleV28".} =
  for u in self.level.getUsers():
    if source.idType == u.clientId.idType and source.equalsTypeData(u.clientId):
      if u != nil and packet.runtimeId.id == u.getRuntimeID().id:
        if not u.isAlive():
          return
        if u == self.hostPlayer:
          return
        u.handleEntityEvent(EntityEvent(int32(packet.eventId)), packet.data)
        u.getDimension().sendPacketForEntity(u, packet, self.hostPlayer)
        return
      break
  let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
  if entity != nil:
    entity.handleEntityEvent(EntityEvent(int32(packet.eventId)), packet.data)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: PlayerActionPacket) {.impl: "servernetworkhandler_handleV29".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if p.getRuntimeID().id != packet.runtimeId.id:
    return
  let corner = Vec3(x: float32(packet.pos.x), y: float32(packet.pos.y), z: float32(packet.pos.z))
  let center = Vec3(x: float32(packet.pos.x) + 0.5'f32, y: float32(packet.pos.y) + 0.5'f32, z: float32(packet.pos.z) + 0.5'f32)
  case packet.action
  of 0:
    discard self.level.extinguishFire(p.getRegion(), packet.pos, cast[int8](uint8(cast[uint32](packet.face) and 0xff'u32)))
    let blk = p.getRegion().getBlock(packet.pos)
    discard blk.attack(p, packet.pos)
    if not p.isCreative():
      let scaled = self.gameMode.getDestroyRate(p, blk) * 65535.0'f32
      var data: int32 = low(int32)
      if scaled >= -2147483648.0'f32 and scaled < 2147483648.0'f32:
        data = ftoi(scaled)
      if scaled < float32(data):
        data = data -% 1
      self.level.broadcastLevelEvent(LevelEvent(0xe10), corner, data, nil)
  of 1, 2:
    self.level.broadcastLevelEvent(LevelEvent(0xe11), corner, 0, nil)
  of 5:
    self.gameMode.releaseUsingItem(p)
    return
  of 6:
    p.stopSleepInBed(true, true)
  of 7:
    if p.isAlive():
      p.resetPos(false)
      p.fallDistance = 0
      p.portalCooldown = p.getPortalCooldown()
      return
    if not p.hasTeleportDestination:
      return
    p.respawn()
    return
  of 8:
    p.handleJumpEffects()
    return
  of 9:
    p.setSprinting(true)
  of 10:
    p.setSprinting(false)
  of 11:
    p.setSneaking(true)
    return
  of 12:
    p.setSneaking(false)
    return
  of 13:
    if p.isAlive():
      return
    p.updateTeleportDestPos()
    let request = new ChangeDimensionRequest
    request.state = 0
    request.serverData = nil
    request.fromDimension = p.getDimensionId()
    request.toDimension = DimensionId(0)
    request.position = p.teleportDestination
    request.usePortal = false
    request.respawn = true
    self.level.requestPlayerChangeDimension(p, request)
    return
  of 14:
    p.unkf9c = false
    return
  of 15:
    if not p.onGround and not (p.pos.y - p.posOld.y >= 0.0'f32) and not p.isGliding() and not p.isInWater():
      if ArmorItem.isFlyEnabled(p.getArmor(ArmorSlot(1))[]):
        p.startGliding()
      else:
        p.stopGliding()
  of 16:
    p.stopGliding()
  of 17:
    self.level.broadcastLevelEvent(LevelEvent(0x7d8), center, 0, nil)
  of 18:
    let full = p.getRegion().getBlockAndData(packet.pos)
    if full.id.value == 0:
      return
    self.level.broadcastLevelEvent(LevelEvent(0x7de), center,
      cast[int32](cast[uint32](packet.face) shl 16) or int32(full.id.value) or (int32(full.data) shl 8), nil)
  else:
    discard
  p.getDimension().sendPacketForEntity(p, packet, p)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: EntityFallPacket) {.impl: "servernetworkhandler_handleV30".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
  if entity == nil:
    return
  entity.handleFallDistanceOnServer(packet.fallDistance, packet.inVoid)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: DropItemPacket) {.impl: "servernetworkhandler_handleV31".} =
  if packet.item.valid and packet.item.item != nil and not packet.item.isNull():
    for p in self.level.getUsers():
      if source.idType == p.clientId.idType and source.equalsTypeData(p.clientId):
        if p == nil:
          return
        p.drop(packet.item, packet.dropType != 0)
        return

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ItemFrameDropItemPacket) {.impl: "servernetworkhandler_handleV32".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let region = p.getRegion()
  let blockEntity = region.getBlockEntity(packet.pos)
  if blockEntity == nil:
    return
  if not blockEntity.isType(BlockEntityType.betItemFrame):
    return
  ItemFrameBlockEntity(blockEntity).dropFramedItem(region, not p.isInCreativeMode())

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: SetEntityDataPacket) {.impl: "servernetworkhandler_handleV33".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
  if entity == nil:
    return
  discard entity.acceptClientsideEntityData(p, packet)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ContainerClosePacket) {.impl: "servernetworkhandler_handleV34".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  ServerPlayer(p).doDeleteContainerManager()

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ContainerSetContentPacket) {.impl: "servernetworkhandler_handleV35".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  if packet.containerId != 0:
    return
  if packet.hotbar.len < 1:
    return
  var i = 0
  while true:
    if p.getSupplies().getLinkedSlotsCount() <= int32(i):
      return
    let slot = packet.hotbar[i]
    p.getSupplies().getLinkedSlots()[i] = slot
    inc i
    if not (i < packet.hotbar.len):
      break

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: ContainerSetSlotPacket) {.impl: "servernetworkhandler_handleV36".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let item = initItemInstance(packet.item)
  if packet.containerId == 0x78:
    p.setArmor(ArmorSlot(packet.slot), item)
    return
  if packet.containerId == 0x77:
    p.setOffhandSlot(item)
  elif packet.containerId == 0:
    p.getSupplies().setItem(packet.slot + 9, item, ContainerID(0))
    self.getServerPlayer(source).getInventoryMenu().setLastSlot(packet.slot, item)
    return
  if packet.containerId == 0x7a:
    discard p.getSupplies().linkSlot(packet.hotbarSlot, packet.slot)
  let manager = p.getContainerManager()
  if manager != nil:
    if (int32(manager.getContainerId()) and 0xff) == int32(packet.containerId):
      manager.setSlot(packet.slot, item)
      self.gameCallbacks.onInternetUpdate()
    else:
      discard manager.getContainerId()

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: CraftingEventPacket) {.impl: "servernetworkhandler_handleV37".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  var crafted = copyItems(packet.output)
  for item in crafted.mitems:
    item.onCraftedBy(self.level, p)
  if packet.containerId != 0:
    discard p.getContainerManager().getContainerId()

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: BlockEntityDataPacket) {.impl: "servernetworkhandler_handleV38".} =
  let p = self.getPlayer(source)
  if p == nil:
    return
  let blockEntity = p.getRegion().getBlockEntity(packet.pos)
  if blockEntity == nil:
    return
  if not blockEntity.isType(BlockEntityType.betSign) and not blockEntity.isType(BlockEntityType.betBeacon) and
      not blockEntity.isType(BlockEntityType.betChalkboard):
    return
  blockEntity.onUpdatePacket(packet.data, p.getRegion())
  blockEntity.setChanged()
  p.getRegion().getDimension2().sendBroadcast(packet, p)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: PlayerInputPacket) {.impl: "servernetworkhandler_handleV39".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  ServerPlayer(p).setPlayerInput(packet.move.x, packet.move.y, packet.jumping, packet.sneaking)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: SetPlayerGameTypePacket) {.impl: "servernetworkhandler_handleV40".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  if int32(p.getPermissions()) == 0:
    return
  p.setPlayerGameType(GameType(packet.gameType))

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: LevelSoundEventPacket) {.impl: "servernetworkhandler_handleV41".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  p.getLevel().broadcastSoundEvent(p.getRegion(), LevelSoundEvent(int32(packet.sound)), packet.pos, packet.extraData, EntityType(packet.pitch), packet.unk24, packet.unk25)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: SimpleEventPacket) {.impl: "servernetworkhandler_handleV42".} =
  let p = self.getPlayer(source)
  if p == nil or self.hostPlayer == p:
    return
  if uint32(packet.eventType) - 1'u32 > 1'u32:
    return
  if int32(p.abilities.getCommandPermissions()) < 2:
    return
  self.level.setCommandsEnabled(packet.eventType == 1)

proc handle(self: ServerNetworkHandler, source: NetworkIdentifier, packet: PurchaseReceiptPacket) {.impl: "servernetworkhandler_handleV43".} =
  discard

proc allowIncomingConnections(self: ServerNetworkHandler, serverName: string, a1: bool) {.impl: "servernetworkhandler_allowIncomingConnections".} =
  self.allowIncoming = true
  if a1:
    self.serverName = serverName
  else:
    self.serverName = ""
  self.updateServerAnnouncement()

proc setIsTrial(self: ServerNetworkHandler, value: bool) {.impl: "servernetworkhandler_setIsTrial".} =
  self.isTrial = value

proc getPlayer(self: ServerNetworkHandler, id: NetworkIdentifier, uniqueId: EntityUniqueID): Player {.impl: "servernetworkhandler_getPlayerV3".} =
  let p = self.getPlayer(id)
  if p == nil:
    return nil
  if p.getUniqueID().id != uniqueId.id:
    return nil
  p

proc sendLevelEvent(self: ServerNetworkHandler, id: NetworkIdentifier, event: int32, pos: Vec3, data: int32) =
  let packet = LevelEventPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.eventId = event
  packet.pos = pos
  packet.data = data
  self.packetSender.send(id, packet)

proc sendLevelData(self: ServerNetworkHandler, player: ServerPlayer, id: NetworkIdentifier) {.impl: "servernetworkhandler_sendLevelData".} =
  let settings = initLevelSettings(self.level.getLevelData(), player.getDimensionId())
  let uniqueId = player.getUniqueID()
  let runtimeId = player.getRuntimeID()
  let gameType = player.gameType
  let pos = player.getPos()
  let rotation = player.getRotation()
  let levelId = self.level.getLevelStorage().getLevelId()
  let worldName = self.level.getLevelData().getLevelName()
  let templateName = self.level.getLevelData().getPremiumTemplatePackId()
  let trial = self.isTrial
  let start = newStartGamePacket(settings, uniqueId, runtimeId, gameType, pos, rotation, levelId, worldName,
    templateName, trial, self.level.getCurrentTick().t)
  self.packetSender.send(id, start)
  let spawn = SetSpawnPositionPacket()
  spawn.unk4 = 2
  spawn.unk8 = 1
  spawn.pos = player.getSpawnPosition()
  spawn.spawnType = 0
  spawn.forced = player.isForcedRespawn()
  self.packetSender.send(id, spawn)
  let time = SetTimePacket()
  time.unk4 = 2
  time.unk8 = 1
  time.time = self.level.getTime()
  self.packetSender.send(id, time)
  let difficulty = SetDifficultyPacket()
  difficulty.unk4 = 2
  difficulty.unk8 = 1
  difficulty.difficulty = cast[uint32](int32(self.level.getDifficulty()))
  self.packetSender.send(id, difficulty)
  let commands = SetCommandsEnabledPacket()
  commands.unk4 = 2
  commands.unk8 = 1
  commands.enabled = self.level.hasCommandsEnabled()
  self.packetSender.send(id, commands)
  let data = self.level.getLevelData()
  let lightning = data.getLightningLevel()
  if zfNe(lightning, 0.0'f32) and lightning == lightning:
    self.sendLevelEvent(id, 0xbba, Vec3(x: 0, y: 0, z: 0), floorToInt(data.getLightningLevel() * 65535.0'f32))
  elif data.getRainLevel() > 0.0'f32:
    self.sendLevelEvent(id, 0xbb9, Vec3(x: 0, y: 0, z: 0), floorToInt(data.getRainLevel() * 65535.0'f32))
  let adventure = self.level.getAdventureSettings()
  var flags = uint32(ord(adventure.immutableWorld))
  if adventure.noPvM:
    flags = flags or 2
  if adventure.noMvP:
    flags = flags or 4
  if adventure.showNameTags:
    flags = flags or 0x10
  else:
    flags = flags and 0xef
  if adventure.autoJump:
    flags = flags or 0x20
  else:
    flags = flags and 0xdf
  if player.abilities.getBool(Abilities.MAYFLY):
    flags = flags or 0x40
  else:
    flags = flags and 0xffffffbf'u32
  if player.abilities.getBool(Abilities.NOCLIP):
    flags = flags or 0x80
  else:
    flags = flags and 0xffffff7f'u32
  if player.abilities.getBool(Abilities.WORLDBUILDER):
    flags = flags or 0x100
  else:
    flags = flags and 0xfffffeff'u32
  if player.abilities.getBool(Abilities.FLYING):
    flags = flags or 0x200
  else:
    flags = flags and 0xfffffdff'u32
  if player.abilities.getBool(Abilities.MUTED):
    flags = flags or 0x400
  else:
    flags = flags and 0xfffffbff'u32
  let settingsPacket = AdventureSettingsPacket()
  settingsPacket.unk4 = 2
  settingsPacket.unk8 = 1
  settingsPacket.flags = flags
  settingsPacket.userPermissions = uint8(cast[uint32](int32(player.abilities.getCommandPermissions())) and 0xff'u32)
  self.packetSender.send(id, settingsPacket)
  self.packetSender.send(id, self.level.getGameRules().createAllGameRulesPacket())
  self.sendFixedInventoryData(id)
  let list = PlayerListPacket()
  list.unk4 = 2
  list.unk8 = 1
  list.action = 0
  for _, entry in self.level.getPlayerList().pairs:
    list.entries.add(entry)
  self.packetSender.send(id, list)
  if self.level.simPaused:
    self.sendLevelEvent(id, 0xbbd, Vec3.ZERO, 1)

proc sendFixedInventoryData(self: ServerNetworkHandler, id: NetworkIdentifier) {.impl: "servernetworkhandler_sendFixedInventoryData".} =
  let items = self.level.getFixedInventory().getItems()
  let packet = ContainerSetContentPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.containerId = 0x7b
  packet.targetId = EntityUniqueID(id: 0)
  packet.items = copyItems(items)
  self.packetSender.send(id, packet)

proc sendAdditionalLevelData(self: ServerNetworkHandler, player: ServerPlayer, id: NetworkIdentifier) {.impl: "servernetworkhandler_sendAdditionalLevelData".} =
  player.sendMobEffectPackets()
  var handles: seq[AttributeInstanceHandle]
  for _, instance in player.getAttributes().instances.pairs:
    handles.add(instance.getHandle())
  if handles.len != 0:
    self.packetSender.send(id, newUpdateAttributesPacket(player, handles))
  player.sendInventory()
  let creative = ContainerSetContentPacket()
  creative.unk4 = 2
  creative.unk8 = 1
  creative.containerId = 0x79
  creative.targetId = player.getUniqueID()
  creative.items = Item.mCreativeList
  self.packetSender.send(id, creative)
  let crafting = CraftingDataPacket()
  crafting.unk4 = 2
  crafting.unk8 = 1
  crafting.clearRecipes = true
  for recipe in Recipes.getInstance().getRecipes()[]:
    var entry = CraftingDataEntry(result: initItemInstance(), entryType: 1)
    entry.fillFromRecipe(recipe)
    crafting.entries.add(entry)
  for itemId, item in FurnaceRecipes.getInstance().recipes.pairs:
    var entry = CraftingDataEntry(result: initItemInstance(), entryType: 1)
    entry.fillFromFurnaceRecipe(itemId, item)
    crafting.entries.add(entry)
  for idAux, item in FurnaceRecipes.getInstance().auxRecipes.pairs:
    var entry = CraftingDataEntry(result: initItemInstance(), entryType: 1)
    entry.fillFromFurnaceAuxRecipe(idAux, item)
    crafting.entries.add(entry)
  self.packetSender.send(id, crafting)

proc getActivePlayerCount(self: ServerNetworkHandler): int32 {.impl: "servernetworkhandler_getActivePlayerCount".} =
  for p in self.level.getUsers():
    let certificate = p.getCertificate()
    if certificate != nil:
      var counted = true
      if self.whitelistActive:
        counted = not self.whitelist[].isIgnoringPlayerLimit(ExtendedCertificate.getIdentity(certificate),
          ExtendedCertificate.getXuid(certificate))
      if counted:
        inc result

proc setMaxNumPlayers(self: ServerNetworkHandler, count: int32): int32 {.impl: "servernetworkhandler_setMaxNumPlayers".} =
  let active = self.getActivePlayerCount()
  var limit = SharedConstants.NetworkDefaultMaxConnections
  result = 1
  if count <= limit:
    limit = if active < count: count else: active
    result = if active <= count: 0 else: -1
  let previous = self.maxNumPlayers
  self.maxNumPlayers = limit
  if previous != limit:
    self.updateServerAnnouncement()
    self.app.onNetworkMaxPlayersChanged(cast[uint32](self.maxNumPlayers))

proc createNewPlayer(self: ServerNetworkHandler, id: NetworkIdentifier, request: ConnectionRequest): ServerPlayer {.impl: "servernetworkhandler_createNewPlayer".} =
  let self {.cursor.} = self
  let onLoaded = proc (loaded: ServerPlayer) {.closure, raises: [].} =
    self.onReady_ClientGeneration(loaded, id)
  let gameType = self.level.getLevelData().getGameType()
  let skin = self.skinInfoFactory.createSkin()
  let identity = ExtendedCertificate.getIdentity(request.getCertificate())
  let certificate = Certificate()
  certificate.construct2(request.getCertificate())
  let player = newServerPlayer(self.level, self.packetSender, self.network, gameType, id, onLoaded, skin, identity,
    certificate, self.unkc8, self.api)
  let randomId = request.getClientRandomId()
  player.unk1068 = cast[int32](uint32(cast[uint64](randomId) and 0xffffffff'u64))
  player.unk106c = cast[int32](uint32(cast[uint64](randomId) shr 32))
  player.setName(ExtendedCertificate.getIdentityName(request.getCertificate()))
  if player.uuid != self.hostUuid:
    player.unk1064 = player.uuid.asString()
  var tag: CompoundTag
  if player.uuid == self.hostUuid:
    tag = self.level.getLevelStorage().loadLocalPlayerData()
  else:
    tag = self.level.getLevelStorage().loadServerPlayerData(player)
  player.setRuntimeID(self.level.getNextRuntimeID())
  if tag != nil:
    player.initMethod = EntityInitializationMethod(1)
    discard player.load(tag)
  else:
    player.initMethod = EntityInitializationMethod(2)
  let dimension = self.getOrCreateDimension(player)
  player.prepareRegion(dimension.getChunkSource())
  if tag != nil:
    player.reload()
    discard player.load(tag)
  if player.getUniqueID().id == -1:
    player.setUniqueID(EntityUniqueID(id: cast[int64](player.uuid.lo xor player.uuid.hi)))
  player.unkbb8 = EntityUniqueID(id: randomId)
  if self.level.getLevelData().getForceGameType():
    player.setPlayerGameType(self.level.getLevelData().getGameType())
  player.setSkin(request.getSkinId(), request.getSkinData())
  if player.uuid == self.hostUuid:
    player.setPermissions(CommandPermissionLevel(3))
  elif self.opsList[].isOp(ExtendedCertificate.getXuid(request.getCertificate())):
    player.setPermissions(CommandPermissionLevel(2))
  elif not self.opsList.unk0:
    player.setPermissions(CommandPermissionLevel(0))
  self.level.addPlayer(player)
  player

proc sendBehaviorTrees(T: typedesc[ServerNetworkHandler], a0: NetworkIdentifier) {.impl: "servernetworkhandler_sendBehaviorTrees".} =
  discard

proc getOrCreateDimension(self: ServerNetworkHandler, player: Player): Dimension {.impl: "servernetworkhandler_getOrCreateDimension".} =
  if not player.isRegionValid():
    var dimension = player.getDimensionId()
    if dimension == DimensionId.Undefined:
      dimension = DimensionId.Overworld
    return self.level.createDimension(dimension)
  player.getDimension()

proc setAutomationClient(self: ServerNetworkHandler, client: AutomationAutomationClient) {.impl: "servernetworkhandler_setAutomationClient".} =
  discard self.app.isEduMode()

proc setTenantId(self: ServerNetworkHandler, tenantId: string) {.impl: "servernetworkhandler_setTenantId".} =
  if self.app.isEduMode():
    self.tenantId = tenantId

proc onWebsocketRequest(self: ServerNetworkHandler, a0: string, a1: string, a2: proc () {.closure, raises: [].}) {.impl: "servernetworkhandler_onWebsocketRequest".} =
  if self.app.isEduMode() and self.unkd8 != nil:
    self.unkd8.onWebsocketRequest(a0, a1, a2)
