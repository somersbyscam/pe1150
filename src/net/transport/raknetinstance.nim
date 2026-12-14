import api
import std/deques

proc timeMS32(): uint32 =
  uint32(RakNet.getTimeMS() and 0xffffffff'u64)

proc cvttsd2si(x: float64): int32 =
  if x != x or x >= 2147483648.0 or x <= -2147483649.0:
    return low(int32)
  int32(x)

proc construct(self: RakNetInstance, callbacks: NetworkHandler, ipSupport: NetworkHandler) {.impl: "raknetinstance_construct".} =
  self.callbacks = callbacks
  self.unk8 = unassignedNetworkId(3)
  self.unk98 = SocialGameConnectionInfo(connectionType: -1)
  self.unkb8 = false
  self.rakPeer = nil
  self.unkc0 = unassignedNetworkId(3)
  self.natPunchInfo = NatPunchInfo(address: rakUnassignedSystemAddress())
  self.natState = RakNetInstanceNATState(0)
  self.natTargets.setLen(0)
  self.peerHelper.construct(ipSupport)
  self.ipSupport = ipSupport
  self.unk210 = false
  self.isServer = false
  self.unk212 = false
  self.unk213 = false
  self.connectedGameInfo = SocialGameConnectionInfo(connectionType: -1)
  self.peers.setLen(0)
  self.listeners.setLen(0)
  self.resumePort = 0
  self.resumePortv6 = 0
  self.resumeMaxPlayers = 0
  self.resumeHost = false
  self.localIp = ""
  self.rakPeer = RakNetRakPeerInterface.getInstance()
  self.rakPeer.setTimeoutTime(10000, rakUnassignedSystemAddress())
  self.rakPeer.setOccasionalPing(true)
  self.storeLocalIP()

proc storeLocalIP(self: RakNetInstance) {.impl: "raknetinstance_storeLocalIP".} =
  self.localIp = ""
  let ips = self.getLocalIps()
  if ips.len != 0:
    self.localIp = ips[0]
  if self.localIp.len == 0:
    let addresses = self.getRefinedLocalIps()
    var index = 0
    for i in 0 ..< addresses.len:
      if addresses[i].getIPVersion() == 4:
        index = i
        break
    if addresses.len != 0:
      self.localIp = $cast[cstring](addresses[index].toString(false, '|'))

proc destruct(self: RakNetInstance) {.impl: "raknetinstance_destruct".} =
  for peer in self.peers:
    self.callbacks.onConnectionClosed(peer.id, "Shutdown", false)
  for peer in self.peers:
    peer.destruct()
  self.peers.setLen(0)
  if self.rakPeer != nil:
    self.rakPeer.shutdown(100, 0, PacketPriority(3))
    RakNetRakPeerInterface.destroyInstance(self.rakPeer)
    self.rakPeer = nil
  self.listeners.setLen(0)
  self.natTargets.setLen(0)

proc startupIfNeeded(self: RakNetInstance, port: uint16, portv6: uint16, maxConnections: int32): int32 {.impl: "raknetinstance_startupIfNeeded".} =
  if self.rakPeer.isActive():
    return 0
  var count = 1'i32
  if 0 < maxConnections:
    count = maxConnections
  self.peerHelper.peerStartup(self.rakPeer, count, port, portv6)

proc createPeer(self: RakNetInstance, id: NetworkIdentifier): RakNetInstanceRakNetNetworkPeer {.impl: "raknetinstance_createPeer".} =
  let peer = RakNetInstanceRakNetNetworkPeer()
  peer.construct(self.rakPeer, id)
  self.peers.add peer
  self.peers[self.peers.len - 1]

proc findPeer(self: RakNetInstance, id: NetworkIdentifier): int =
  for i in 0 ..< self.peers.len:
    if self.peers[i].id.idType == id.idType and self.peers[i].id.equalsTypeData(id):
      return i
  -1

proc removePeer(self: RakNetInstance, id: NetworkIdentifier) {.impl: "raknetinstance_removePeer".} =
  let found = self.findPeer(id)
  if found >= 0:
    let peer = self.peers[found]
    self.peers.delete(found)
    peer.destruct()

proc getPeer(self: RakNetInstance, id: NetworkIdentifier): RakNetInstanceRakNetNetworkPeer {.impl: "raknetinstance_getPeer".} =
  let found = self.findPeer(id)
  if found < 0:
    return nil
  self.peers[found]

proc host(self: RakNetInstance, a0: int32, a1: int32, a2: int32): bool {.impl: "raknetinstance_host".} =
  result = true
  if not self.rakPeer.isActive():
    var count = 1'i32
    if 0 < a2:
      count = a2
    let r = self.peerHelper.peerStartup(self.rakPeer, count, uint16(a0 and 0xffff), uint16(a1 and 0xffff))
    result = (uint32(r) or 1'u32) == 1'u32
  self.resumePort = uint16(a0 and 0xffff)
  self.resumePortv6 = uint16(a1 and 0xffff)
  self.resumeMaxPlayers = a2
  self.rakPeer.setMaximumIncomingConnections(uint16(a2 and 0xffff))
  self.isServer = true
  self.unk212 = false
  self.connectedGameInfo = SocialGameConnectionInfo(connectionType: -1)

proc connect(self: RakNetInstance, a0: SocialGameConnectionInfo, a1: SocialGameConnectionInfo): bool {.impl: "raknetinstance_connect".} =
  if self.isServer:
    return false
  self.unk98 = a1
  self.connectedGameInfo = a0
  self.unk212 = false

  let kind = a0.connectionType
  if uint16(kind) - 1'u16 > 1'u16:
    if kind == 3:
      self.openNatConnection(initRakSystemAddress(cstring(a0.hostIp), uint16(a0.port and 0xffff)))
      return true
    if kind != 4:
      return false
  let port4 = uint16(self.ipSupport.getDefaultGamePort() and 0xffff)
  let port6 = uint16(self.ipSupport.getDefaultGamePortv6() and 0xffff)
  if not self.rakPeer.isActive():
    let r = self.peerHelper.peerStartup(self.rakPeer, 1, port4, port6)
    self.isServer = false
    self.unk212 = false
    if (uint32(r) or 1'u32) != 1'u32:
      return false
  else:
    self.isServer = false
    self.unk212 = false
  let attempt = self.rakPeer.connect(cstring(a0.hostIp), uint16(a0.port and 0xffff), nil, 0, nil,
    uint32(self.peerHelper.getConnectionIndex(a0)), 12, 500, 0)
  attempt == 0

proc openNatConnection(self: RakNetInstance, address: RakSystemAddress) {.impl: "raknetinstance_openNatConnection".} =
  for target in self.natTargets:
    if target.address == address:
      return
  var target = NatPunchTarget(address: rakUnassignedSystemAddress())
  target.address = address
  self.natTargets.add target
  self.unk210 = false

proc disconnect(self: RakNetInstance) {.impl: "raknetinstance_disconnect".} =
  for peer in self.peers:
    self.callbacks.onConnectionClosed(peer.id, "Disconnected", false)
  for peer in self.peers:
    peer.destruct()
  self.peers.setLen(0)
  self.rakPeer.setMaximumIncomingConnections(0)
  self.rakPeer.shutdown(100, 0, PacketPriority(3))
  self.isServer = false
  self.unk212 = true

proc onAppResumed(self: RakNetInstance) {.impl: "raknetinstance_onAppResumed".} =
  if self.resumeHost and not self.isServer:
    discard self.host(int32(self.resumePort), int32(self.resumePortv6), self.resumeMaxPlayers)

proc onAppSuspended(self: RakNetInstance) {.impl: "raknetinstance_onAppSuspended".} =
  self.resumeHost = self.isServer

proc getLocalIps(self: RakNetInstance): seq[string] {.impl: "raknetinstance_getLocalIps".} =
  var i = cast[int32](self.rakPeer.getNumberOfAddresses())
  if i < 0:
    return
  while true:
    let ip = $self.rakPeer.getLocalIP(uint32(i))
    if ip != "UNASSIGNED_SYSTEM_ADDRESS":
      if ip.substr(0, 2) != "169":
        result.add ip
    if not (0 < i):
      break
    i -= 1

proc getLocalIp(self: RakNetInstance): string {.impl: "raknetinstance_getLocalIp".} =
  self.localIp

proc getPort(self: RakNetInstance): uint16 {.impl: "raknetinstance_getPort".} =
  if self.peerHelper.isIPv4Supported():
    return self.peerHelper.getIPv4BoundPort()
  if self.peerHelper.isIPv6Supported():
    return self.peerHelper.getIPv6BoundPort()
  0

proc getRefinedLocalIps(self: RakNetInstance): seq[RakSystemAddress] {.impl: "raknetinstance_getRefinedLocalIps".} =
  let adapterCount = self.rakPeer.getNumberOfAdapters()
  if adapterCount == 0:
    return
  var i = 0'u32
  while i < adapterCount:
    let adapter = self.rakPeer.getLocalAdapter(i)
    if (adapter.attributeFlags and 2'u32) == 0:
      let addressCount = cast[uint32](adapter[].getNumberOfAddresses())
      var haveV4 = false
      var haveV6 = false
      var j = 0'u32
      while j < addressCount:
        if haveV6 and haveV4:
          break
        let address = addr adapter.addresses[j]
        if address[] != rakUnassignedSystemAddress() and not address[].isLinkLocalAddress():
          if haveV6 or address[].getIPVersion() != 6:
            if not haveV4 and address[].getIPVersion() == 4:
              result.add address[]
              haveV4 = true
          else:
            result.add address[]
            haveV6 = true
        j += 1
    i += 1

proc getConnectedGameInfo(self: RakNetInstance): ptr SocialGameConnectionInfo {.impl: "raknetinstance_getConnectedGameInfo".} =
  addr self.connectedGameInfo

proc addConnectionStateListener(self: RakNetInstance, listener: ConnectorConnectionStateListener) {.impl: "raknetinstance_addConnectionStateListener".} =
  self.listeners.add listener

proc removeConnectionStateListener(self: RakNetInstance, listener: ConnectorConnectionStateListener) {.impl: "raknetinstance_removeConnectionStateListener".} =
  for i in 0 ..< self.listeners.len:
    if self.listeners[i] == listener:
      self.listeners.delete(i)
      return

proc isIPv4Supported(self: RakNetInstance): bool {.impl: "raknetinstance_isIPv4Supported".} =
  self.peerHelper.isIPv4Supported()

proc isIPv6Supported(self: RakNetInstance): bool {.impl: "raknetinstance_isIPv6Supported".} =
  self.peerHelper.isIPv6Supported()

proc getIPv4Port(self: RakNetInstance): uint16 {.impl: "raknetinstance_getIPv4Port".} =
  self.peerHelper.getIPv4BoundPort()

proc getIPv6Port(self: RakNetInstance): uint16 {.impl: "raknetinstance_getIPv6Port".} =
  self.peerHelper.getIPv6BoundPort()

proc getPeer(self: RakNetInstance): RakNetRakPeerInterface {.impl: "raknetinstance_getPeerV2".} =
  self.rakPeer

proc getPeerConst(self: RakNetInstance): RakNetRakPeerInterface {.impl: "raknetinstance_getPeerConst".} =
  self.rakPeer

proc isMyLocalId(self: RakNetInstance, id: NetworkIdentifier): bool {.impl: "raknetinstance_isMyLocalId".} =
  if not self.rakPeer.isActive():
    return false
  let mine = self.rakPeer.getMyGUID()
  mine == RakNetGuid(g: id.guid, systemIndex: id.systemIndex)

proc runEvents(self: RakNetInstance) {.impl: "raknetinstance_runEvents".} =
  var pending = rakUnassignedSystemAddress()
  var packet = self.rakPeer.receive()
  while packet != nil:
    var stream: RakBitStream
    construct(stream, cast[ptr uint8](packet.data), packet.length, false)
    let packetId = packet.data[0]
    stream.readOffset = 8
    var ident: NetworkIdentifier
    ident.construct(addr packet.guid)
    case packetId
    of 0x10:
      self.unkc0 = ident
      let peer = self.createPeer(ident)
      self.callbacks.onNewOutgoingConnection(ident, peer)
    of 0x11:
      self.connectedGameInfo = SocialGameConnectionInfo(connectionType: -1)
      if self.unk98.connectionType == -1:
        self.callbacks.onOutgoingConnectionFailed()
      else:
        self.unkb8 = true
    of 0x13:
      let peer = self.createPeer(ident)
      self.callbacks.onNewIncomingConnection(ident, peer)
    of 0x14:
      self.callbacks.onConnectionClosed(ident, "disconnectionScreen.serverFull", false)
      self.removePeer(ident)
    of 0x15, 0x16:
      var reason = ""
      if not self.unk212:
        reason = "disconnectionScreen.disconnected"
      else:
        self.unk212 = false
      self.callbacks.onConnectionClosed(ident, reason, false)
      self.removePeer(ident)
    of 0x19:
      var version = 0'i8
      discard stream.read(cast[ptr char](addr version), 1)
      if version < 9:
        self.callbacks.onConnectionClosed(ident, "disconnectionScreen.outdatedServer", false)
      else:
        self.callbacks.onConnectionClosed(ident, "disconnectionScreen.outdatedClient", false)
      self.removePeer(ident)
    of 0x86:
      var address: RakSystemAddress
      construct(address)
      var kind = 0'u8
      discard stream.readBits(addr kind, 8, true)
      let raw = cast[ptr UncheckedArray[uint8]](addr address.address[0])
      if kind == 4:
        address.address[0] = 2
        address.address[1] = 0
        var ip = 0'u32
        discard stream.readBits(cast[ptr uint8](addr ip), 0x20, true)
        let inverted = not ip
        copyMem(addr raw[4], unsafeAddr inverted, 4)
        discard stream.readBits(addr raw[2], 0x10, true)
      else:
        discard stream.readBits(addr address.address[0], 0xe0, true)
      let wirePort = uint16(raw[2]) or (uint16(raw[3]) shl 8)
      address.debugPort = (wirePort shl 8) or (wirePort shr 8)
      if address != self.natPunchInfo.address:
        self.natPunchInfo.address = address
        self.natPunchInfo.unk1 = true
        discard address.toString(true, '|')
      self.natPunchInfo.unk0 = true
      self.natPunchInfo.unk2 = true
      let now = timeMS32()
      self.natPunchInfo.unk94 = now
      if self.natState == RakNetInstanceNATState(2):
        self.unk210 = self.unk213
        self.natPunchInfo.unk90 = now
        let port = address.getPort()
        self.changeNatState(RakNetInstanceNATState(3), int32(port), "")
    of 0x88:
      var found = false
      for i in 0 ..< self.natTargets.len:
        if self.natTargets[i].address == packet.systemAddress:
          self.natTargets[i].pongReceived = true
          found = true
          break
      if not self.isServer and found and not self.unk212:
        pending = packet.systemAddress
    of 0xfe:
      let peer = self.getPeer(ident)
      if peer != nil:
        let length = ((packet.bitSize + 7'u32) shr 3) - 1'u32
        var data = newString(int(length))
        if length != 0:
          copyMem(addr data[0], addr packet.data[1], int(length))
        peer.incoming.addLast move(data)
    else:
      discard
    self.rakPeer.deallocatePacket(packet)
    destruct(stream)
    packet = self.rakPeer.receive()
  if pending != rakUnassignedSystemAddress():
    let a0 = initSocialGameConnectionInfo(pending, default(ThirdPartyInfo))
    let a1 = SocialGameConnectionInfo(connectionType: -1)
    discard self.connect(a0, a1)
    pending = rakUnassignedSystemAddress()

proc changeNatState(self: RakNetInstance, state: RakNetInstanceNATState, a1: int32, a2: string) {.impl: "raknetinstance_changeNatState".} =
  if self.natState != state:
    for listener in self.listeners:
      listener.onConnectionStateChange("NAT", "NAT", int32(ord(self.natState)), int32(ord(state)), a1, a2)
    self.natState = state
    RakNetInstance.eventSequenceNumber += 1

proc natPongReceived(self: RakNetInstance, address: RakSystemAddress): bool {.impl: "raknetinstance_natPongReceived".} =
  for i in 0 ..< self.natTargets.len:
    if self.natTargets[i].address == address:
      self.natTargets[i].pongReceived = true
      return true
  false

proc tick(self: RakNetInstance) {.impl: "raknetinstance_tick".} =
  for peer in self.peers:
    peer.update()
  if self.unk212:
    self.unkb8 = false
    self.unk98 = SocialGameConnectionInfo(connectionType: -1)
    self.connectedGameInfo = SocialGameConnectionInfo(connectionType: -1)
    self.natTargets.setLen(0)
  if self.unkb8:
    self.unkb8 = false
    if self.unk98.connectionType != -1:
      let a0 = self.unk98
      let a1 = SocialGameConnectionInfo(connectionType: -1)
      discard self.connect(a0, a1)
  var i = 0
  while i < self.natTargets.len:
    if not self.natTargets[i].pongReceived:
      if self.natTargets[i].sendCount < 10:
        let now = timeMS32()
        if self.natTargets[i].lastSendTime + 1000'u32 < now:
          discard self.natTargets[i].address.toString(true, '|')
          self.rakPeer.sendNatTraversalMessage(self.natTargets[i].address)
          self.natTargets[i].lastSendTime = timeMS32()
          self.natTargets[i].sendCount += 1
        i += 1
      else:
        discard self.natTargets[i].address.toString(true, '|')
        self.natTargets.delete(i)
        if not self.isServer and self.unk98.connectionType != -1:
          self.unkb8 = true
    else:
      discard self.natTargets[i].address.toString(true, '|')
      self.natTargets.delete(i)
  var state = int32(ord(self.natState))
  if state == 1:
    if self.rakPeer.isActive():
      self.pingNatService(true)
    state = int32(ord(self.natState))
  if state == 2:
    if self.natPunchInfo.unk88 + 5000'u32 < timeMS32():
      self.changeNatState(RakNetInstanceNATState(6), int32(RakNetInstance.natPort), "Nat Punch timed out")
      self.natPunchInfo.unk0 = true
      self.natPunchInfo.unk2 = false
    elif self.natPunchInfo.unk8c + 1000'u32 < timeMS32():
      self.pingNatService(false)
  if int32(ord(self.natState)) != 3:
    return
  if not self.unk210:
    if self.natTargets.len != 0:
      return
    self.changeNatState(RakNetInstanceNATState(5), 0, "")
    if not self.unk210:
      return
  if self.natPunchInfo.unk90 + 5000'u32 < timeMS32():
    self.unk210 = false
    self.changeNatState(RakNetInstanceNATState(5), int32(RakNetInstance.natPort), "Timed out awaiting client NAT connection info.")
  elif self.natPunchInfo.unk94 + 2000'u32 < timeMS32():
    self.pingNatService(false)

proc update(self: RakNetInstanceRakNetNetworkPeer) {.impl: "raknetinstance_update".} =
  let address = self.rakPeer.getSystemAddressFromGuid(RakNetGuid(g: self.id.guid, systemIndex: self.id.systemIndex))
  let target = RakAddressOrGuid(rakNetGuid: rakUnassignedGuid(), systemAddress: address)
  self.unkac = self.rakPeer.getLastPing(target)
  self.unkb0 = self.rakPeer.getAveragePing(target)
  var scratch: RakNetStatistics
  let stats = self.rakPeer.getStatistics(address, addr scratch)
  if stats != nil:
    let buffered = cvttsd2si(((stats.bytesInSendBuffer[1] + stats.bytesInSendBuffer[0]) + stats.bytesInSendBuffer[2]) + stats.bytesInSendBuffer[3])
    let bits = cast[int32](cast[uint32](stats.valueOverLastSecond[5] and 0xffffffff'u64) shl 3)
    let peak = if self.unka8 >= bits: self.unka8 else: bits
    self.unka8 = peak
    if buffered > 0:
      self.unka8 = cvttsd2si(float64(float32(bits -% peak) * 0.01'f32)) +% peak

proc pingNatService(self: RakNetInstance, a0: bool) {.impl: "raknetinstance_pingNatService".} =
  if self.peerHelper.isIPv4Supported():
    let replied = self.rakPeer.ping(cstring(RakNetInstance.natServiceHost), RakNetInstance.natPort, false,
      uint32(self.peerHelper.getIPv4ConnectionIndex()))
    if replied:
      let now = timeMS32()
      self.natPunchInfo.unk8c = now
      if not a0:
        return
      self.natPunchInfo.unk88 = now
      self.changeNatState(RakNetInstanceNATState(2), int32(RakNetInstance.natPort), "")
      self.natPunchInfo.unk0 = false
      return
    self.changeNatState(RakNetInstanceNATState(6), int32(RakNetInstance.natPort), "")
  else:
    self.changeNatState(RakNetInstanceNATState(6), int32(RakNetInstance.natPort), "IPv4 not supported, therefore Nat service can't be pinged")
  self.natPunchInfo.unk0 = true
  self.natPunchInfo.unk2 = false

proc setupNatPunch(self: RakNetInstance, a0: bool) {.impl: "raknetinstance_setupNatPunch".} =
  if self.natState != RakNetInstanceNATState(2):
    let port4 = uint16(self.ipSupport.getDefaultGamePort() and 0xffff)
    let port6 = uint16(self.ipSupport.getDefaultGamePortv6() and 0xffff)
    if not self.rakPeer.isActive():
      var count = 1'i32
      if 0 < SharedConstants.NetworkDefaultMaxConnections - 1:
        count = SharedConstants.NetworkDefaultMaxConnections - 1
      discard self.peerHelper.peerStartup(self.rakPeer, count, port4, port6)
    self.changeNatState(RakNetInstanceNATState(1), 0, "")
    self.natPunchInfo.unk0 = false
    self.natPunchInfo.unk2 = false
    self.unk213 = a0

proc startNatPunchingClient(self: RakNetInstance, info: SocialGameConnectionInfo) {.impl: "raknetinstance_startNatPunchingClient".} =
  if info.connectionType == 3:
    self.openNatConnection(initRakSystemAddress(cstring(info.hostIp), uint16(info.port and 0xffff)))

proc getStatistics(self: RakNetInstance, stats: ptr RakNetStatistics): bool {.impl: "raknetinstance_getStatistics".} =
  self.rakPeer.getStatistics(0'u32, stats)

proc stateToString(self: RakNetInstance, state: RakNetInstanceNATState): cstring {.impl: "raknetinstance_stateToString".} =
  const names = ["Not Started".cstring, "Punch Requested", "Punch Started", "Punch Address Registered", "Sending Punch Pings", "Punch Succeeded", "Punch Failed"]
  if uint32(ord(state)) < 7:
    return names[ord(state)]
  "UNKNOWN"

proc getNatPunchInfo(self: RakNetInstance): NatPunchInfo {.impl: "raknetinstance_getNatPunchInfo".} =
  self.natPunchInfo

proc construct(self: RakNetInstanceRakNetNetworkPeer, rakPeer: RakNetRakPeerInterface, id: NetworkIdentifier) {.impl: "raknetinstance_constructV2".} =
  self.rakPeer = rakPeer
  self.id = id
  self.sendBuffer = "\xfe"
  self.incoming.clear()
  self.unka8 = 0
  self.unkac = 0
  self.unkb0 = 0

proc destruct(self: RakNetInstanceRakNetNetworkPeer) {.impl: "raknetinstance_destructV2".} =
  self.incoming.clear()
  self.sendBuffer = ""

proc sendPacket(self: RakNetInstanceRakNetNetworkPeer, data: string, reliability: NetworkPeerReliability, a2: int32) {.impl: "raknetinstance_sendPacket".} =
  self.sendBuffer.setLen(data.len + 1)
  if data.len != 0:
    copyMem(addr self.sendBuffer[1], unsafeAddr data[0], data.len)
  var rakReliability = 3'i32
  if uint32(int32(reliability)) < 4:
    rakReliability = [2'i32, 3, 0, 1][int32(reliability)]
  let target = RakAddressOrGuid(rakNetGuid: RakNetGuid(g: self.id.guid, systemIndex: self.id.systemIndex), systemAddress: rakUnassignedSystemAddress())
  discard self.rakPeer.send(cast[cstring](addr self.sendBuffer[0]), int32(data.len + 1), PacketPriority(2), PacketReliability(rakReliability),
    char(a2 and 0xff), target, false, 0)

proc receivePacket(self: RakNetInstanceRakNetNetworkPeer, data: var string): int32 {.impl: "raknetinstance_receivePacket".} =
  if self.incoming.len == 0:
    return 1
  data = self.incoming.popFirst()
  0

proc getNetworkStatus(self: RakNetInstanceRakNetNetworkPeer): NetworkPeerNetworkStatus {.impl: "raknetinstance_getNetworkStatus".} =
  result.unk0 = 1'u64 or (uint64(cast[uint32](self.unkac)) shl 32)
  result.unk8 = uint64(cast[uint32](self.unkb0)) or (uint64(cast[uint32](self.unka8)) shl 32)
  result.unk10 = 0
  let address = self.rakPeer.getSystemAddressFromGuid(RakNetGuid(g: self.id.guid, systemIndex: self.id.systemIndex))
  var scratch: RakNetStatistics
  let stats = self.rakPeer.getStatistics(address, addr scratch)
  if stats == nil:
    return
  let buffered = cvttsd2si(((stats.bytesInSendBuffer[1] + stats.bytesInSendBuffer[0]) + stats.bytesInSendBuffer[2]) + stats.bytesInSendBuffer[3])
  if buffered > 0:
    let ratio = float32(buffered) / (float32(self.unka8) * 0.125'f32)
    result.unk0 = (result.unk0 and 0xffffffff00000000'u64) or uint64(uint32(ratio > 0.05'f32) or 2'u32)
  let totalLoss = float32(float64(stats.runningTotal[1]) / float64(stats.runningTotal[1] + stats.runningTotal[2]))
  let secondLoss = float32(float64(stats.valueOverLastSecond[1]) / float64(stats.valueOverLastSecond[1] + stats.valueOverLastSecond[2]))
  let averageLoss = 1.0'f32 - totalLoss
  let lastLoss = 1.0'f32 - secondLoss
  result.unk10 = uint64(cast[uint32](lastLoss)) or (uint64(cast[uint32](averageLoss)) shl 32)
