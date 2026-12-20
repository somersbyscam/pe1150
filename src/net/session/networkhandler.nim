import api

proc rakPeerLocalId(self: NetworkHandler): NetworkIdentifier =
  let guid = self.rakNetInstance.getPeer().getMyGUID()
  result.construct(unsafeAddr guid)

proc rakPeerClose(self: NetworkHandler, id: NetworkIdentifier, sendNotification: bool) =
  let target = RakAddressOrGuid(rakNetGuid: RakNetGuid(g: id.guid, systemIndex: id.systemIndex), systemAddress: rakUnassignedSystemAddress())
  self.rakNetInstance.getPeer().closeConnection(target, sendNotification, 0'u8, PacketPriority(3))

proc construct(self: NetworkHandler) {.impl: "networkhandler_construct".} =
  self.rakNetInstance = nil
  self.localConnector = nil
  self.serverLocator = nil
  self.upnp = nil
  self.connections = @[]
  self.observer = nil
  self.callback = nil
  construct(self.resourcePackManager)
  self.useIPv6OnlyFlag = false
  self.defaultGamePort = cast[int16](SharedConstants.NetworkDefaultGamePort)
  self.defaultGamePortv6 = cast[int16](SharedConstants.NetworkDefaultGamePortv6)
  self.rakNetInstance = newRakNetInstance(self, self)
  self.localConnector = newLocalConnector(self, self.rakPeerLocalId())
  self.serverLocator = newRakNetServerLocator(self.rakNetInstance, self)

  self.upnp = create(UPNPInterface)
  self.upnp.tasks.constructQueue()

proc getLocalNetworkId(self: NetworkHandler): NetworkIdentifier {.impl: "networkhandler_getLocalNetworkId".} =
  self.rakPeerLocalId()

proc destruct(self: NetworkHandler) {.impl: "networkhandler_destruct".} =
  let locator = self.serverLocator
  self.serverLocator = nil
  if locator != nil:
    locator.destruct()
  let connector = self.localConnector
  self.localConnector = nil
  if connector != nil:
    connector.destruct()
  let instance = self.rakNetInstance
  self.rakNetInstance = nil
  if instance != nil:
    instance.destruct()
  destruct(self.resourcePackManager)

  for c in self.connections.mitems:
    if c.batchedPeer != nil:
      c.batchedPeer.destruct()
    c.batchedPeer = nil
    if c.compressedPeer != nil:
      c.compressedPeer.destruct()
    c.compressedPeer = nil
    if c.encryptedPeer != nil:
      c.encryptedPeer.destruct()
    c.encryptedPeer = nil
  self.connections.setLen(0)
  if self.upnp != nil:
    reset(self.upnp[])
    dealloc(self.upnp)
  self.upnp = nil

proc host(self: NetworkHandler, a0: int32, a1: int32, a2: int32): bool {.impl: "networkhandler_host".} =
  result = self.rakNetInstance.host(a0, a1, a2)
  if result:
    self.localConnector.host()

proc connect(self: NetworkHandler, a0: SocialGameConnectionInfo, a1: SocialGameConnectionInfo): bool {.impl: "networkhandler_connect".} =
  if a0.connectionType == 0:
    return self.localConnector.connect()
  self.rakNetInstance.connect(a0, a1)

proc disconnect(self: NetworkHandler) {.impl: "networkhandler_disconnect".} =
  self.rakNetInstance.disconnect()
  self.localConnector.disconnect()

proc update(self: NetworkHandler) {.impl: "networkhandler_update".} =
  for c in self.connections:
    if c.batchedPeer != nil:
      c.batchedPeer.flush()
  self.upnp[].tick()
  self.serverLocator.update()
  self.rakNetInstance.tick()
  self.resourcePackManager.update()

proc runEvents(self: NetworkHandler) {.impl: "networkhandler_runEvents".} =
  self.rakNetInstance.runEvents()
  self.localConnector.runEvents()
  if self.callback != nil:
    for c in self.connections.mitems:
      self.eventLoop(self.callback, c)

proc eventLoop(self: NetworkHandler, callback: NetEventCallback, connection: var NetworkHandlerConnection) {.impl: "networkhandler_eventLoop".} =
  if connection.closeConnection:
    self.rakPeerClose(connection.id, true)
    return
  while true:
    var data = ""
    let status = connection.peer.receivePacket(data)
    if status != 0:
      if status == 2:
        self.rakPeerClose(connection.id, true)
      return
    if connection.compressedPeer == nil:
      self.localTraffic.received += data.len
      self.localTraffic.receivedRaw += data.len
    let stream = BinaryStream()
    stream.construct2(data)
    let packetId = stream.getUnsignedVarInt()
    let readPos = stream.readPos
    if not callback.allowIncomingPacketId(connection.id, int32(packetId)):
      self.rakPeerClose(connection.id, false)
    else:
      let packet = MinecraftPackets.createPacket(int32(packetId))
      if packet != nil:
        connection.unka8 = steadyClockNowNs()
        packet.read(stream)
        packet.handle(connection.id, callback)
        if self.observer != nil:
          stream.readPos = min(uint32(stream.buffer[].len), readPos)
          self.observer.packetReceivedFrom(connection.id, packet, stream)
    if connection.closeConnection:
      self.rakPeerClose(connection.id, true)
      return

proc setNetEventCallback(self: NetworkHandler, callback: NetEventCallback) {.impl: "networkhandler_setNetEventCallback".} =
  self.callback = callback

proc onConnectionClosed(self: NetworkHandler, id: NetworkIdentifier, message: string, skipMessage: bool) {.impl: "networkhandler_onConnectionClosed".} =
  self.resourcePackManager.cleanupResourcePackManager(id)
  var first = -1
  for i in 0 ..< self.connections.len:
    let c = self.connections[i]
    if c.id.idType == id.idType and c.id.equalsTypeData(id):
      first = i
      break
  if first >= 0:
    var kept = first
    for i in first + 1 ..< self.connections.len:
      let c = self.connections[i]
      if not (c.id.idType == id.idType and c.id.equalsTypeData(id)):
        swap(self.connections[kept], self.connections[i])
        inc kept
    self.connections.setLen(kept)
  if message != "" and self.callback != nil:
    self.callback.onDisconnect(id, message, skipMessage)

proc cleanupResourcePackManager(self: NetworkHandler, id: NetworkIdentifier) {.impl: "networkhandler_cleanupResourcePackManager".} =
  self.resourcePackManager.cleanupResourcePackManager(id)

proc onNewIncomingConnection(self: NetworkHandler, id: NetworkIdentifier, peer: NetworkPeer) {.impl: "networkhandler_onNewIncomingConnection".} =
  var c: NetworkHandlerConnection
  c.construct(id, peer, steadyClockNowNs(), false)
  self.connections.add(c)

proc onNewOutgoingConnection(self: NetworkHandler, id: NetworkIdentifier, peer: NetworkPeer) {.impl: "networkhandler_onNewOutgoingConnection".} =
  var c: NetworkHandlerConnection
  c.construct(id, peer, steadyClockNowNs(), false)
  self.connections.add(c)
  if self.callback != nil:
    self.callback.onConnect(id)

proc onOutgoingConnectionFailed(self: NetworkHandler) {.impl: "networkhandler_onOutgoingConnectionFailed".} =
  if self.callback != nil:
    self.callback.onUnableToConnect()

proc onWebsocketRequest(self: NetworkHandler, a0: string, a1: string, a2: proc () {.closure, raises: [].}) {.impl: "networkhandler_onWebsocketRequest".} =
  if self.callback != nil:
    self.callback.onWebsocketRequest(a0, a1, a2)

proc onNewIncomingLocalConnection(self: NetworkHandler, id: NetworkIdentifier, peer: NetworkPeer) {.impl: "networkhandler_onNewIncomingLocalConnection".} =
  var c: NetworkHandlerConnection
  c.construct(id, peer, steadyClockNowNs(), true)
  self.connections.add(c)

proc onNewOutgoingLocalConnection(self: NetworkHandler, id: NetworkIdentifier, peer: NetworkPeer) {.impl: "networkhandler_onNewOutgoingLocalConnection".} =
  var c: NetworkHandlerConnection
  c.construct(id, peer, steadyClockNowNs(), true)
  self.connections.add(c)
  if self.callback != nil:
    self.callback.onConnect(id)

proc useIPv6Only(self: NetworkHandler): bool {.impl: "networkhandler_useIPv6Only".} =
  self.useIPv6OnlyFlag

proc setUseIPv6Only(self: NetworkHandler, value: bool) {.impl: "networkhandler_setUseIPv6Only".} =
  self.useIPv6OnlyFlag = value

proc setDefaultGamePort(self: NetworkHandler, port: int16) {.impl: "networkhandler_setDefaultGamePort".} =
  self.defaultGamePort = port

proc getDefaultGamePort(self: NetworkHandler): int32 {.impl: "networkhandler_getDefaultGamePort".} =
  int32(self.defaultGamePort)

proc setDefaultGamePortv6(self: NetworkHandler, port: int16) {.impl: "networkhandler_setDefaultGamePortv6".} =
  self.defaultGamePortv6 = port

proc getDefaultGamePortv6(self: NetworkHandler): int32 {.impl: "networkhandler_getDefaultGamePortv6".} =
  int32(self.defaultGamePortv6)

proc getConnectionInfo(self: NetworkHandler): ptr SocialGameConnectionInfo {.impl: "networkhandler_getConnectionInfo".} =
  self.rakNetInstance.getConnectedGameInfo()

proc getPeerForUser(self: NetworkHandler, id: NetworkIdentifier): NetworkPeer {.impl: "networkhandler_getPeerForUser".} =
  for c in self.connections:
    if not c.closeConnection and id.idType == c.id.idType and id.equalsTypeData(c.id):
      return c.peer
  nil

proc getEncryptedPeerForUser(self: NetworkHandler, id: NetworkIdentifier): EncryptedNetworkPeer {.impl: "networkhandler_getEncryptedPeerForUser".} =
  for c in self.connections:
    if id.idType == c.id.idType and id.equalsTypeData(c.id) and not c.closeConnection:
      return c.encryptedPeer
  nil

proc isServer(self: NetworkHandler): bool {.impl: "networkhandler_isServer".} =
  self.rakNetInstance.isServer

proc isLocalConnectionId(self: NetworkHandler, id: NetworkIdentifier): bool {.impl: "networkhandler_isLocalConnectionId".} =
  for c in self.connections:
    if c.connectionType == 1 and id.idType == c.id.idType and id.equalsTypeData(c.id):
      return true
  false

proc getServerId(self: NetworkHandler): NetworkIdentifier {.impl: "networkhandler_getServerId".} =
  if self.rakNetInstance.isServer:
    return self.rakPeerLocalId()
  if self.connections.len != 0:
    return self.connections[0].id
  unassignedNetworkId()

proc resetLocalNetworkId(self: NetworkHandler) {.impl: "networkhandler_resetLocalNetworkId".} =
  self.rakNetInstance.getPeer().resetMyGUID()

proc send(self: NetworkHandler, id: NetworkIdentifier, packet: Packet) {.impl: "networkhandler_send".} =
  for c in self.connections:
    if not c.closeConnection and id.idType == c.id.idType and id.equalsTypeData(c.id):
      let peer = c.peer
      if peer == nil:
        return
      let stream = newBinaryStream()
      stream.writeUnsignedVarInt(uint32(packet.getId()))
      packet.write(stream)
      if self.observer != nil:
        self.observer.packetSentTo(id, packet, stream)
      let data = stream.getAndReleaseData()
      if c.compressedPeer == nil:
        self.localTraffic.sent += data.len
        self.localTraffic.sentRaw += data.len
      peer.sendPacket(data, NetworkPeerReliability(packet.unk8), 0)
      return

proc flush(self: NetworkHandler, id: NetworkIdentifier) {.impl: "networkhandler_flush".} =
  for c in self.connections:
    if not c.closeConnection and id.idType == c.id.idType and id.equalsTypeData(c.id) and c.batchedPeer != nil:
      c.batchedPeer.flush()

proc getConnections(self: NetworkHandler): seq[NetworkHandlerConnection] {.impl: "networkhandler_getConnections".} =
  self.connections

proc getResourcePackUploadManager(self: NetworkHandler, sender: PacketSender, id: NetworkIdentifier, packId: string): ResourcePackFileUploadManager {.impl: "networkhandler_getResourcePackUploadManager".} =
  self.resourcePackManager.getResourcePackUploadManager(sender, id, packId)

proc getResourcePackDownloadManager(self: NetworkHandler, sender: PacketSender, id: NetworkIdentifier, packId: string): ResourcePackFileDownloaderManager {.impl: "networkhandler_getResourcePackDownloadManager".} =
  self.resourcePackManager.getResourcePackDownloadManager(sender, id, packId)

proc getResourcePackDownloadManager(self: NetworkHandler, packId: string): ResourcePackFileDownloaderManager {.impl: "networkhandler_getResourcePackDownloadManagerV2".} =
  self.resourcePackManager.getResourcePackDownloadManager(packId)

proc getServerLocator(self: NetworkHandler): RakNetServerLocator {.impl: "networkhandler_getServerLocator".} =
  self.serverLocator

proc getConnector(self: NetworkHandler): RakNetInstance {.impl: "networkhandler_getConnector".} =
  self.rakNetInstance

proc getUPnPInterface(self: NetworkHandler): ptr UPNPInterface {.impl: "networkhandler_getUPnPInterface".} =
  self.upnp

proc setCloseConnection(self: NetworkHandler, id: NetworkIdentifier) {.impl: "networkhandler_setCloseConnection".} =
  for c in self.connections.mitems:
    if id.idType == c.id.idType and id.equalsTypeData(c.id):
      c.closeConnection = true

proc closeConnection(self: NetworkHandler, id: NetworkIdentifier, message: string) {.impl: "networkhandler_closeConnection".} =
  self.onConnectionClosed(id, message, false)
  self.rakPeerClose(id, true)
  var guidId: NetworkIdentifier

  let guid = RakNetGuid(g: id.guid, systemIndex: id.systemIndex)
  guidId.construct(unsafeAddr guid)
  self.rakNetInstance.removePeer(guidId)

proc construct(self: var NetworkHandlerConnection, id: NetworkIdentifier, peer: NetworkPeer, time: int64, isLocal: bool) {.impl: "networkhandler_constructV2".} =
  self.id = id
  self.unk94 = 0
  self.encryptedPeer = nil
  self.compressedPeer = nil
  self.batchedPeer = nil
  self.unka8 = time
  self.closeConnection = false
  self.connectionType = 0
  if not isLocal:
    self.encryptedPeer = newEncryptedNetworkPeer(peer)
    self.compressedPeer = newCompressedNetworkPeer(self.encryptedPeer)
    self.batchedPeer = newBatchedNetworkPeer(self.compressedPeer)
    self.peer = self.batchedPeer
  else:
    self.peer = peer
    self.connectionType = 1
