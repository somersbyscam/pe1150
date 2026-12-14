import api

proc construct(self: LocalConnector, callbacks: NetworkHandler, localId: NetworkIdentifier) {.impl: "localconnector_construct".} =
  self.callbacks = callbacks
  self.localId = localId

proc destruct(self: LocalConnector) {.impl: "localconnector_destruct".} =
  self.disconnect()
  self.events.setLen(0)
  self.connections.setLen(0)

proc disconnect(self: LocalConnector) {.impl: "localconnector_disconnect".} =
  for entry in self.connections:
    if entry.connector != nil:
      self.callbacks.onConnectionClosed(entry.connector.localId, "Disconnected", true)
      entry.connector.onRemoteDisconnected(self)
  for entry in self.connections:
    entry.peer.destruct()
  self.connections.setLen(0)
  self.events.setLen(0)
  if LocalConnector.sLocalConnectivitySystem.host == self:
    LocalConnector.sLocalConnectivitySystem.host = nil

proc host(self: LocalConnector) {.impl: "localconnector_host".} =
  LocalConnector.sLocalConnectivitySystem.host = self

proc connect(self: LocalConnector): bool {.impl: "localconnector_connect".} =
  let self {.cursor.} = self
  let host = LocalConnector.sLocalConnectivitySystem.host
  if host == nil:
    return false
  let hostPeer = host.onNewIncomingConnection(self)
  let hostId = host.localId
  self.connections.add LocalConnectorLocalConnection(connector: host, peer: LocalNetworkPeer())
  let peer = self.connections[self.connections.len - 1].peer
  peer.otherPeer = hostPeer
  hostPeer.otherPeer = peer
  self.events.add(proc () {.closure, raises: [].} =
    self.callbacks.onNewOutgoingLocalConnection(hostId, peer)
  )
  return true

proc onNewIncomingConnection(self: LocalConnector, other: LocalConnector): LocalNetworkPeer {.impl: "localconnector_onNewIncomingConnection".} =
  let self {.cursor.} = self
  let otherId = other.localId
  self.connections.add LocalConnectorLocalConnection(connector: other, peer: LocalNetworkPeer())
  result = self.connections[self.connections.len - 1].peer
  let peer = result
  self.events.add(proc () {.closure, raises: [].} =
    self.callbacks.onNewIncomingLocalConnection(otherId, peer)
  )

proc onRemoteDisconnected(self: LocalConnector, other: LocalConnector) {.impl: "localconnector_onRemoteDisconnected".} =
  let self {.cursor.} = self
  var found = -1
  for i in 0 ..< self.connections.len:
    if self.connections[i].connector == other:
      found = i
      break
  if found >= 0:
    self.connections[found].connector = nil
    let otherId = other.localId
    let peer = self.connections[found].peer
    self.events.add(proc () {.closure, raises: [].} =
      self.callbacks.onConnectionClosed(otherId, "Disconnected", false)
      var kept: seq[LocalConnectorLocalConnection]
      for entry in self.connections:
        if entry.peer == peer:
          entry.peer.destruct()
        else:
          kept.add entry
      self.connections = kept
    )

proc runEvents(self: LocalConnector) {.impl: "localconnector_runEvents".} =
  while self.events.len != 0:
    let event = self.events[0]
    self.events.delete(0)
    event()

proc onAppResumed(self: LocalConnector) {.impl: "localconnector_onAppResumed".} =
  discard

proc onAppSuspended(self: LocalConnector) {.impl: "localconnector_onAppSuspended".} =
  discard

proc getLocalIps(self: LocalConnector): seq[string] {.impl: "localconnector_getLocalIps".} =
  @[]

proc getLocalIp(self: LocalConnector): string {.impl: "localconnector_getLocalIp".} =
  ""

proc getPort(self: LocalConnector): uint16 {.impl: "localconnector_getPort".} =
  0

proc getRefinedLocalIps(self: LocalConnector): seq[string] {.impl: "localconnector_getRefinedLocalIps".} =
  @[]

proc getConnectedGameInfo(self: LocalConnector): ptr SocialGameConnectionInfo {.impl: "localconnector_getConnectedGameInfo".} =
  addr LocalConnector.emptyGameInfo

proc setupNatPunch(self: LocalConnector, a0: bool) {.impl: "localconnector_setupNatPunch".} =
  discard

proc getNatPunchInfo(self: LocalConnector): NatPunchInfo {.impl: "localconnector_getNatPunchInfo".} =
  NatPunchInfo(address: rakUnassignedSystemAddress())

proc startNatPunchingClient(self: LocalConnector, a0: pointer) {.impl: "localconnector_startNatPunchingClient".} =
  discard

proc addConnectionStateListener(self: LocalConnector, a0: ptr ConnectorConnectionStateListener) {.impl: "localconnector_addConnectionStateListener".} =
  discard

proc removeConnectionStateListener(self: LocalConnector, a0: ptr ConnectorConnectionStateListener) {.impl: "localconnector_removeConnectionStateListener".} =
  discard

proc isIPv4Supported(self: LocalConnector): bool {.impl: "localconnector_isIPv4Supported".} =
  false

proc isIPv6Supported(self: LocalConnector): bool {.impl: "localconnector_isIPv6Supported".} =
  false

proc getIPv4Port(self: LocalConnector): uint16 {.impl: "localconnector_getIPv4Port".} =
  0

proc getIPv6Port(self: LocalConnector): uint16 {.impl: "localconnector_getIPv6Port".} =
  0
