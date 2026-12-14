import api
import core/util/coreutiltext

proc timeMS32(): uint32 =
  uint32(RakNet.getTimeMS() and 0xffffffff'u64)

proc setLow(packed: var int64, value: int32) =
  packed = (packed and cast[int64](0xffffffff00000000'u64)) or int64(cast[uint32](value))

proc setHigh(packed: var int64, value: int32) =
  packed = (packed and 0xffffffff'i64) or (int64(value) shl 32)

proc scanDotted4(text: string, values: var array[4, uint32]) =
  var pos = 0
  for k in 0 ..< 4:
    if k > 0:
      if pos >= text.len or text[pos] != '.':
        return
      pos += 1
    while pos < text.len and text[pos] in {' ', '\t', '\n', '\v', '\f', '\r'}:
      pos += 1
    var negative = false
    if pos < text.len and text[pos] in {'+', '-'}:
      negative = text[pos] == '-'
      pos += 1
    if pos >= text.len or text[pos] notin {'0' .. '9'}:
      return
    var value = 0'u64
    while pos < text.len and text[pos] in {'0' .. '9'}:
      value = value * 10'u64 + uint64(ord(text[pos]) - ord('0'))
      if value > 0xffffffff'u64:
        value = 0xffffffff'u64
      pos += 1
    values[k] = if negative: 0'u32 - uint32(value) else: uint32(value)

proc construct(self: RakNetServerLocator, rakNetInstance: RakNetInstance, ipSupport: NetworkHandler) {.impl: "raknetserverlocator_construct".} =
  self.rakNetInstance = rakNetInstance
  self.finderPeer = nil
  construct(self.peerHelper, ipSupport)
  self.unk2c = false

proc destruct(self: RakNetServerLocator) {.impl: "raknetserverlocator_destruct".} =
  discard

proc update(self: RakNetServerLocator) {.impl: "raknetserverlocator_update".} =
  if self.finderPeer != nil:
    var packet = self.finderPeer.receive()
    while packet != nil:
      var stream: RakBitStream
      construct(stream, cast[ptr uint8](packet.data), packet.length, false)
      stream.readOffset = 8
      if packet.data[0] == 0x1c and self.unk2c:
        var rakString: RakNetRakString
        construct(rakString)
        var wire: array[4, uint8]
        var host: array[4, uint8]
        if not RakBitStream.isNetworkOrderInternal():
          if stream.readBits(addr wire[0], 0x20, true):
            RakBitStream.reverseBytes(addr wire[0], addr host[0], 4)
        else:
          discard stream.readBits(addr host[0], 0x20, true)
        discard rakString.deserialize(addr stream)

        let chars = rakString.sharedString.cStr
        let length = rakString.getLength()
        var text = newString(int(length))
        if length != 0:
          copyMem(addr text[0], chars, int(length))
        self.handleUnconnectedPong(text, packet, false)
        destruct(rakString)
      self.finderPeer.deallocatePacket(packet)
      destruct(stream)
      packet = self.finderPeer.receive()
  if self.unk2c:
    let first = timeMS32()
    if 1000'u32 < first - uint32(self.unk38):
      var now = timeMS32()
      var i = 0
      if self.serverList.len != 0:
        while true:
          if now - self.serverList[i].pongTime < 0x2711'u32:
            i += 1
          else:
            self.serverList.delete(i)
          now = timeMS32()
          if i >= self.serverList.len:
            break
      self.unk38 = cast[int32](now)
      for host in self.broadcastV4:
        let port = self.unk30
        if self.peerHelper.isIPv4Supported():
          discard self.finderPeer.ping(cstring(host), uint16(port and 0xffff), false, uint32(self.peerHelper.getIPv4ConnectionIndex()))
      for host in self.broadcastV6:
        let port = self.unk34
        if not AppPlatform.singleton().isFireTV():
          if self.peerHelper.isIPv6Supported():
            discard self.finderPeer.ping(cstring(host), uint16(port and 0xffff), false, uint32(self.peerHelper.getIPv6ConnectionIndex()))

proc handleUnconnectedPong(self: RakNetServerLocator, data: string, packet: ptr RakPacket, insertFront: bool) {.impl: "raknetserverlocator_handleUnconnectedPong".} =
  if data.substr(0, RakNetServerLocator.pingHeader.len - 1) != RakNetServerLocator.pingHeader:
    return

  var parts: seq[string]
  var current = ""
  var escaped = false
  for c in data:
    if escaped or c != ';':
      current.add c
      escaped = c == '\\'
    else:
      parts.add current
      current = ""
  if current.len != 0:
    parts.add current
  let count = parts.len
  if count >= 4 and parts[1].len != 0:
    var guid = rakUnassignedGuid()
    if count > 6:
      discard guid.fromString(cstring(parts[6]))
      let mine = self.finderPeer.getMyGUID()
      if guid == mine:
        return
    let protocol = bionicAtoi(parts[2])
    var i = 0
    while i < self.serverList.len:
      var matched = false
      if count <= 6:
        matched = self.serverList[i].address == packet.systemAddress
      else:
        matched = guid == RakNetGuid(g: self.serverList[i].guid, systemIndex: self.serverList[i].systemIndex)
      if matched:
        var versionOk = true
        for c in parts[3]:
          if c != '.' and (c < '0' or c > '9'):
            versionOk = false
            break
        if versionOk:
          self.serverList[i].pongTime = timeMS32()
          self.serverList[i].unk0 = parts[1]
          setHigh(self.serverList[i].unk8, protocol)
          self.serverList[i].unk10 = parts[3]
          if count > 4:
            setLow(self.serverList[i].unk14, bionicAtoi(parts[4]))
            var maxPlayers = -1'i32
            if count >= 6:
              maxPlayers = bionicAtoi(parts[5])
            setHigh(self.serverList[i].unk14, maxPlayers)
          else:
            setLow(self.serverList[i].unk14, -1)
            setHigh(self.serverList[i].unk14, -1)
          self.serverList[i].unk4 = if count < 8: "" else: parts[7]
          var gameType = -1'i32
          if count >= 9:
            gameType = int32(GameTypeConv.stringToGameType(parts[8]))
          setLow(self.serverList[i].unk8, gameType)
          return
      i += 1
    for c in parts[3]:
      if c != '.' and (c < '0' or c > '9'):
        return

    var server: PingedCompatibleServer
    server.address.assign(packet.systemAddress)
    server.pongTime = timeMS32()
    server.unk0 = parts[1]
    setHigh(server.unk8, protocol)
    server.unk10 = parts[3]
    if count > 4:
      setLow(server.unk14, bionicAtoi(parts[4]))
      var maxPlayers = -1'i32
      if count >= 6:
        maxPlayers = bionicAtoi(parts[5])
      setHigh(server.unk14, maxPlayers)
    else:
      setLow(server.unk14, -1)
      setHigh(server.unk14, -1)
    server.guid = guid.g
    server.systemIndex = guid.systemIndex
    server.unk4 = if count < 8: "" else: parts[7]
    var gameType = -1'i32
    if count >= 9:
      gameType = int32(GameTypeConv.stringToGameType(parts[8]))
    setLow(server.unk8, gameType)
    if not insertFront:
      self.serverList.add server
    else:
      self.serverList.insert(server, 0)

proc addCustomServerV4(self: RakNetServerLocator, address: string, port: int32): bool {.impl: "raknetserverlocator_addCustomServerV4".} =
  if self.finderPeer == nil or not self.peerHelper.isIPv4Supported():
    return false
  self.finderPeer.ping(cstring(address), uint16(port and 0xffff), false, uint32(self.peerHelper.getIPv4ConnectionIndex()))

proc addCustomServerV6(self: RakNetServerLocator, address: string, port: int32): bool {.impl: "raknetserverlocator_addCustomServerV6".} =
  if self.finderPeer == nil or AppPlatform.singleton().isFireTV():
    return false
  if not self.peerHelper.isIPv6Supported():
    return false
  self.finderPeer.ping(cstring(address), uint16(port and 0xffff), false, uint32(self.peerHelper.getIPv6ConnectionIndex()))

proc announceServer(self: RakNetServerLocator, a0: string, a1: string, gameType: GameType, a3: int32, a4: int32) {.impl: "raknetserverlocator_announceServer".} =
  let peer = self.rakNetInstance.getPeer()
  if not peer.isActive():
    return
  let text = RakNetServerLocator.pingHeader & ";" & a0 & ";" & $SharedConstants.NetworkProtocolVersion & ";" &
    Common.getGameVersionStringNet() & ";" & $a3 & ";" & $a4 & ";" & $cast[cstring](peer.getMyGUID().toString()) & ";" & a1 & ";" &
    GameTypeConv.gameTypeToNonLocString(gameType) & ";"
  var length = uint16(text.len and 0xffff)
  var reversed: array[2, uint8]
  var stream: RakBitStream
  construct(stream)
  if RakBitStream.isNetworkOrderInternal():
    stream.writeBits(cast[ptr uint8](addr length), 0x10, true)
  else:
    RakBitStream.reverseBytes(cast[ptr uint8](addr length), addr reversed[0], 2)
    stream.writeBits(addr reversed[0], 0x10, true)
  stream.write(cstring(text), uint32(text.len))
  peer.setOfflinePingResponse(cast[cstring](stream.data), (stream.numberOfBitsUsed + 7'u32) shr 3)
  destruct(stream)

proc stopAnnouncingServer(self: RakNetServerLocator) {.impl: "raknetserverlocator_stopAnnouncingServer".} =
  self.rakNetInstance.getPeer().setOfflinePingResponse(nil, 0)

proc findServers(self: RakNetServerLocator, port: int32, portv6: int32) {.impl: "raknetserverlocator_findServers".} =
  self.activate()

  if self.finderPeer == nil:
    self.unk2c = false
    return
  self.unk2c = true
  self.unk30 = port
  self.unk34 = portv6
  var addresses = AppPlatform.singleton().getBroadcastAddresses()
  if addresses.len == 0:
    var i = 0'u32
    while i < self.finderPeer.getNumberOfAddresses():
      let ip = self.finderPeer.getLocalIP(i)

      var ipString: RakNetRakString
      construct(ipString, ip, nil)
      var subnet = RakNetSocketLayer.getSubNetForSocketAndIp(ipString)
      destruct(ipString)
      if subnet.isEmpty():
        discard subnet.assign2("255.255.254.0")
      var local: array[4, uint32]
      var mask: array[4, uint32]
      scanDotted4($ip, local)
      scanDotted4($cast[cstring](subnet.sharedString.cStr), mask)
      addresses.add Util.format("%d.%d.%d.%d", [
        fmtArg(int32((not mask[0] or local[0]) and 0xff'u32)),
        fmtArg(int32((not mask[1] or local[1]) and 0xff'u32)),
        fmtArg(int32((not mask[2] or local[2]) and 0xff'u32)),
        fmtArg(int32((not mask[3] or local[3]) and 0xff'u32))])
      destruct(subnet)
      i += 1

  self.broadcastV6 = @["FF02:0:0:0:0:0:0:1"]
  self.broadcastV4 = addresses

proc activate(self: RakNetServerLocator) {.impl: "raknetserverlocator_activate".} =
  if self.finderPeer != nil:
    self.finderPeer.shutdown(100, 0, PacketPriority(3))
    RakNetRakPeerInterface.destroyInstance(self.finderPeer)
    self.finderPeer = nil
  self.finderPeer = RakNetRakPeerInterface.getInstance()
  if self.peerHelper.peerStartup(self.finderPeer, 1, 0, 0) != 0 and self.finderPeer != nil:
    self.finderPeer.shutdown(100, 0, PacketPriority(3))
    RakNetRakPeerInterface.destroyInstance(self.finderPeer)
    self.finderPeer = nil

proc addCustomServer(self: RakNetServerLocator, address: string, port: int32) {.impl: "raknetserverlocator_addCustomServer".} =
  if self.finderPeer == nil:
    return
  let port16 = uint16(port and 0xffff)
  if not RakNet.nonNumericHostString(cstring(address)):
    if Util.isValidIP(address, true, false):
      if not self.peerHelper.isIPv4Supported():
        return
      discard self.finderPeer.ping(cstring(address), port16, false, uint32(self.peerHelper.getIPv4ConnectionIndex()))
      return
    if AppPlatform.singleton().isFireTV():
      return
    if not self.peerHelper.isIPv6Supported():
      return
    discard self.finderPeer.ping(cstring(address), port16, false, uint32(self.peerHelper.getIPv6ConnectionIndex()))
    return
  if self.peerHelper.isIPv4Supported():
    if self.finderPeer.ping(cstring(address), port16, false, uint32(self.peerHelper.getIPv4ConnectionIndex())):
      return
  if not self.peerHelper.isIPv6Supported():
    return
  if AppPlatform.singleton().isFireTV():
    return
  if not self.peerHelper.isIPv6Supported():
    return
  discard self.finderPeer.ping(cstring(address), port16, false, uint32(self.peerHelper.getIPv6ConnectionIndex()))

proc stopFindingServers(self: RakNetServerLocator) {.impl: "raknetserverlocator_stopFindingServers".} =
  self.unk2c = false
  if self.finderPeer != nil:
    self.finderPeer.shutdown(100, 0, PacketPriority(3))
    RakNetRakPeerInterface.destroyInstance(self.finderPeer)
    self.finderPeer = nil

proc deactivate(self: RakNetServerLocator) {.impl: "raknetserverlocator_deactivate".} =
  self.unk2c = false
  if self.finderPeer != nil:
    self.finderPeer.shutdown(100, 0, PacketPriority(3))
    RakNetRakPeerInterface.destroyInstance(self.finderPeer)
    self.finderPeer = nil

proc getServerList(self: RakNetServerLocator): seq[PingedCompatibleServer] {.impl: "raknetserverlocator_getServerList".} =
  self.serverList

proc clearServerList(self: RakNetServerLocator) {.impl: "raknetserverlocator_clearServerList".} =
  self.serverList.setLen(0)

proc isIPv4Supported(self: RakNetServerLocator): bool {.impl: "raknetserverlocator_isIPv4Supported".} =
  self.peerHelper.isIPv4Supported()

proc isIPv6Supported(self: RakNetServerLocator): bool {.impl: "raknetserverlocator_isIPv6Supported".} =
  self.peerHelper.isIPv6Supported()

proc validateVersion(self: RakNetServerLocator, version: string): bool {.impl: "raknetserverlocator_validateVersion".} =
  for c in version:
    if c != '.' and (c < '0' or c > '9'):
      return false
  return true
