import api

proc construct(self: LoopbackPacketSender, network: NetworkHandler) {.impl: "loopbackpacketsender_construct".} =
  self.network = network
  self.userList = nil

proc addLoopbackCallback(self: LoopbackPacketSender, callback: NetEventCallback) {.impl: "loopbackpacketsender_addLoopbackCallback".} =
  self.loopbackCallbacks.add(unowned(callback))

proc removeLoopbackCallback(self: LoopbackPacketSender, callback: NetEventCallback) {.impl: "loopbackpacketsender_removeLoopbackCallback".} =
  for c in self.loopbackCallbacks.mitems:
    if c == callback:
      c = default(Unowned[NetEventCallback])

proc setUserList(self: LoopbackPacketSender, users: ptr seq[Player]) {.impl: "loopbackpacketsender_setUserList".} =
  self.userList = users

proc playerExists(self: LoopbackPacketSender, id: NetworkIdentifier): bool {.impl: "loopbackpacketsender_playerExists".} =
  for p in self.userList[]:
    let clientId = p.getClientId()
    if clientId.idType == id.idType and clientId.equalsTypeData(id):
      return true
  false

proc send(self: LoopbackPacketSender, packet: Packet) {.impl: "loopbackpacketsender_send".} =
  if not self.network.isServer():
    self.send(self.network.getServerId(), packet)
  else:
    self.sendBroadcast(unassignedNetworkId(3), packet)

proc send(self: LoopbackPacketSender, id: NetworkIdentifier, packet: Packet) {.impl: "loopbackpacketsender_sendV2".} =
  let local = self.network.getLocalNetworkId()
  if id.idType != local.idType or not id.equalsTypeData(local):
    self.network.send(id, packet)
    return
  var kept: seq[Unowned[NetEventCallback]]
  for c in self.loopbackCallbacks:
    if c != nil:
      kept.add(c)
  self.loopbackCallbacks = kept
  for c in self.loopbackCallbacks:
    if c != nil:
      packet.handle(self.network.getLocalNetworkId(), c)

proc sendBroadcast(self: LoopbackPacketSender, exceptId: NetworkIdentifier, packet: Packet) {.impl: "loopbackpacketsender_sendBroadcast".} =
  if self.userList != nil:
    for p in self.userList[]:
      let clientId = p.getClientId()
      if clientId.idType != exceptId.idType or not clientId.equalsTypeData(exceptId):
        self.send(p.getClientId(), packet)

proc sendBroadcast(self: LoopbackPacketSender, packet: Packet) {.impl: "loopbackpacketsender_sendBroadcastV2".} =
  if self.userList != nil:
    for p in self.userList[]:
      self.send(p.getClientId(), packet)

proc flush(self: LoopbackPacketSender, id: NetworkIdentifier) {.impl: "loopbackpacketsender_flush".} =
  self.network.flush(id)

proc destruct(self: LoopbackPacketSender) {.impl: "loopbackpacketsender_destruct".} =
  discard
