import api

staticinit 1770:
  construct(RakNetRakPeer.rnr)

type
  ConnectMode = RakNetRakPeerRemoteSystemStructConnectMode
  RemoteSystem = RakNetRakPeerRemoteSystemStruct
  Bcs = RakNetRakPeerBufferedCommandStruct
  Rcs = RakNetRakPeerRequestedConnectionStruct

const
  rakPeerFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\RakPeer.cpp"
  maximumMtuSize = 1492'i32
  mtuSizes = [1492'i32, 1200, 576]
  maximumNumberOfInternalIds = 20
  remoteSystemLookupHashMultiple = 8'u32
  raknetProtocolVersion = 8'u8
  offlineMessageDataId: array[16, uint8] = [0x00'u8, 0xff, 0xff, 0x00, 0xfe, 0xfe, 0xfe, 0xfe, 0xfd, 0xfd, 0xfd, 0xfd, 0x12, 0x34, 0x56, 0x78]

  idConnectedPing = 0x00'u8
  idUnconnectedPing = 0x01'u8
  idUnconnectedPingOpenConnections = 0x02'u8
  idConnectedPong = 0x03'u8
  idDetectLostConnections = 0x04'u8
  idOpenConnectionRequest1 = 0x05'u8
  idOpenConnectionReply1 = 0x06'u8
  idOpenConnectionRequest2 = 0x07'u8
  idOpenConnectionReply2 = 0x08'u8
  idConnectionRequest = 0x09'u8
  idRemoteSystemRequiresPublicKey = 0x0a'u8
  idOurSystemRequiresSecurity = 0x0b'u8
  idPublicKeyMismatch = 0x0c'u8
  idOutOfBandInternal = 0x0d'u8
  idSndReceiptAcked = 0x0e'u8
  idSndReceiptLoss = 0x0f'u8
  idConnectionRequestAccepted = 0x10'u8
  idConnectionAttemptFailed = 0x11'u8
  idAlreadyConnected = 0x12'u8
  idNewIncomingConnection = 0x13'u8
  idNoFreeIncomingConnections = 0x14'u8
  idDisconnectionNotification = 0x15'u8
  idConnectionLost = 0x16'u8
  idConnectionBanned = 0x17'u8
  idInvalidPassword = 0x18'u8
  idIncompatibleProtocolVersion = 0x19'u8
  idIpRecentlyConnected = 0x1a'u8
  idTimestamp = 0x1b'u8
  idUnconnectedPong = 0x1c'u8
  idAdvertiseSystem = 0x1d'u8
  idPongAddressInfo = 0x86'u8
  idNatTraversalPing = 0x87'u8
  idNatTraversalPong = 0x88'u8
  idRequestWebsocketConnection = 0x89'u8
  idAckFailedWebsocketRequest = 0x8a'u8

  bcsSend = 0'i32
  bcsCloseConnection = 1'i32
  bcsGetSocket = 2'i32
  bcsChangeSystemAddress = 3'i32
  bcsDoNothing = 4'i32

  immediatePriority = PacketPriority(0)
  lowPriority = PacketPriority(3)
  unreliable = PacketReliability(0)
  reliable = PacketReliability(2)
  reliableOrdered = PacketReliability(3)
  unreliableWithAckReceipt = 5'i32

template unassignedAddress(): untyped = RakNetRakPeer.unassignedSystemAddress
template unassignedGuid(): untyped = RakNetRakPeer.unassignedRakNetGuid

proc rakMallocEx(size: uint32, line: uint32): pointer {.inline.} =
  rakMallocEx(size, rakPeerFile, line)

proc rakFreeEx(p: pointer, line: uint32) {.inline.} =
  rakFreeEx(p, rakPeerFile, line)

proc isUndefined(id: RakAddressOrGuid): bool =
  id.rakNetGuid == unassignedGuid and id.systemAddress == unassignedAddress

proc initAddressOrGuid(address: RakSystemAddress): RakAddressOrGuid =
  construct(result.rakNetGuid)
  construct(result.systemAddress)
  result.rakNetGuid = unassignedGuid
  result.systemAddress.assign(address)

proc initAddressOrGuid(id: RakAddressOrGuid): RakAddressOrGuid =
  construct(result.rakNetGuid)
  construct(result.systemAddress)
  result.rakNetGuid = id.rakNetGuid
  result.systemAddress.assign(id.systemAddress)

template drop(call: untyped) =
  when typeof(call) is void: call
  else: discard call

template isSet(call: untyped): bool =
  when typeof(call) is bool: call
  else: call != 0

proc timeMS32(): uint32 {.inline.} =
  uint32(RakNet.getTimeMS() and 0xffffffff'u64)

proc bytesUsed(bs: RakBitStream): uint32 {.inline.} =
  (bs.numberOfBitsUsed + 7) shr 3

proc writeU8(bs: var RakBitStream, v: uint8) =
  var x = v
  bs.writeBits(addr x, 8, true)

proc writeU16(bs: var RakBitStream, v: uint16) =
  var x = v
  if RakBitStream.isNetworkOrderInternal():
    bs.writeBits(cast[ptr uint8](addr x), 16, true)
  else:
    var o: array[2, uint8]
    RakBitStream.reverseBytes(cast[ptr uint8](addr x), addr o[0], 2)
    bs.writeBits(addr o[0], 16, true)

proc writeU32(bs: var RakBitStream, v: uint32) =
  var x = v
  if RakBitStream.isNetworkOrderInternal():
    bs.writeBits(cast[ptr uint8](addr x), 32, true)
  else:
    var o: array[4, uint8]
    RakBitStream.reverseBytes(cast[ptr uint8](addr x), addr o[0], 4)
    bs.writeBits(addr o[0], 32, true)

proc writeU64(bs: var RakBitStream, v: uint64) =
  var x = v
  if RakBitStream.isNetworkOrderInternal():
    bs.writeBits(cast[ptr uint8](addr x), 64, true)
  else:
    var o: array[8, uint8]
    RakBitStream.reverseBytes(cast[ptr uint8](addr x), addr o[0], 8)
    bs.writeBits(addr o[0], 64, true)

proc writeBool(bs: var RakBitStream, v: bool) =
  if v: bs.write1() else: bs.write0()

proc readU8(bs: var RakBitStream, v: var uint8): bool =
  bs.readBits(addr v, 8, true)

proc readU16(bs: var RakBitStream, v: var uint16): bool =
  if RakBitStream.isNetworkOrderInternal():
    return bs.readBits(cast[ptr uint8](addr v), 16, true)
  var t: array[2, uint8]
  if bs.readBits(addr t[0], 16, true):
    RakBitStream.reverseBytes(addr t[0], cast[ptr uint8](addr v), 2)
    return true
  false

proc readU32(bs: var RakBitStream, v: var uint32): bool =
  if RakBitStream.isNetworkOrderInternal():
    return bs.readBits(cast[ptr uint8](addr v), 32, true)
  var t: array[4, uint8]
  if bs.readBits(addr t[0], 32, true):
    RakBitStream.reverseBytes(addr t[0], cast[ptr uint8](addr v), 4)
    return true
  false

proc readU64(bs: var RakBitStream, v: var uint64): bool =
  if RakBitStream.isNetworkOrderInternal():
    return bs.readBits(cast[ptr uint8](addr v), 64, true)
  var t: array[8, uint8]
  if bs.readBits(addr t[0], 64, true):
    RakBitStream.reverseBytes(addr t[0], cast[ptr uint8](addr v), 8)
    return true
  false

proc at(self: RakNetRakPeer, index: uint32): ptr RemoteSystem {.inline.} =
  addr self.remoteSystemList[index]

proc deleteRecvStruct(p: ptr RakNetRNS2RecvStruct) =
  if p != nil:
    p.socket = nil
    deallocShared(p)

proc deleteRequestedConnection(p: ptr Rcs) =
  if p != nil:
    p.socket = nil
    deallocShared(p)

proc addPacketToProducer(self: RakNetRakPeer, p: ptr RakPacket, line: uint32) =
  self.packetReturnMutex.lock()
  self.packetReturnQueue.push(p, rakPeerFile, line)
  self.packetReturnMutex.unlock()

method onRNS2Recv(self: RakNetRakPeerRNS2EventHandler, recvStruct: ptr RakNetRNS2RecvStruct) {.raises: [].} =
  RakNetRakPeer_onRNS2Recv(self.peer, recvStruct)

method deallocRNS2RecvStruct(self: RakNetRakPeerRNS2EventHandler, recvStruct: ptr RakNetRNS2RecvStruct, file: cstring, line: uint32) {.raises: [].} =
  RakNetRakPeer_deallocRNS2RecvStruct(self.peer, recvStruct, file, line)

method allocRNS2RecvStruct(self: RakNetRakPeerRNS2EventHandler, file: cstring, line: uint32): ptr RakNetRNS2RecvStruct {.raises: [].} =
  RakNetRakPeer_allocRNS2RecvStruct(self.peer, file, line)

proc allocPacket(self: RakNetRakPeer, a0: uint32, a1: cstring, a2: uint32): ptr RakPacket {.impl: "raknetrakpeer_allocPacket".} =
  self.packetAllocationPoolMutex.lock()
  let p = self.packetAllocationPool.allocate(a1, a2)
  self.packetAllocationPoolMutex.unlock()
  construct(p.systemAddress)
  construct(p.guid)
  p.data = cast[ptr UncheckedArray[uint8]]((RakNet.rakMalloc_Ex)(a0, a1, a2))
  p.length = a0
  p.bitSize = a0 shl 3
  p.deleteData = true
  p.guid = unassignedGuid
  p.wasGeneratedLocally = false
  p

proc allocPacket(self: RakNetRakPeer, a0: uint32, a1: ptr uint8, a2: cstring, a3: uint32): ptr RakPacket {.impl: "raknetrakpeer_allocPacketV2".} =
  self.packetAllocationPoolMutex.lock()
  let p = self.packetAllocationPool.allocate(a2, a3)
  self.packetAllocationPoolMutex.unlock()
  construct(p.systemAddress)
  construct(p.guid)
  p.data = cast[ptr UncheckedArray[uint8]](a1)
  p.length = a0
  p.bitSize = a0 shl 3
  p.deleteData = true
  p.guid = unassignedGuid
  p.wasGeneratedLocally = false
  p

proc construct(self: RakNetRakPeer) {.impl: "raknetrakpeer_construct".} =
  self.rns2EventHandler = RakNetRakPeerRNS2EventHandler(peer: self)
  construct(self.offlinePingResponse)
  construct(self.remoteSystemIndexPool)
  construct(self.rakPeerMutexes[0])
  construct(self.rakPeerMutexes[1])
  construct(self.incomingQueueMutex)
  construct(self.banListMutex)
  construct(self.banList)
  construct(self.pluginListTS)
  construct(self.pluginListNTS)
  construct(self.requestedConnectionQueue)
  construct(self.requestedConnectionQueueMutex)
  construct(self.bufferedCommands)
  construct(self.bufferedPacketsFreePool)
  construct(self.bufferedPacketsFreePoolMutex)
  construct(self.bufferedPacketsQueue)
  construct(self.bufferedPacketsQueueMutex)
  construct(self.socketQueryOutput)
  construct(self.securityExceptionMutex)
  construct(self.socketList)
  construct(self.replyFromTargetPlayer)
  construct(self.myGuid)
  construct(self.firstExternalID)
  construct(self.securityExceptionList)
  for i in 0 .. maximumNumberOfInternalIds:
    construct(self.ipList[i])
  for i in 0 ..< self.adapterList.len:
    construct(self.adapterList[i])
  construct(self.quitAndDataEvents)
  construct(self.packetAllocationPoolMutex)
  construct(self.packetAllocationPool)
  construct(self.packetReturnMutex)
  construct(self.packetReturnQueue)
  construct(self.sendReceiptSerialMutex)
  RakNetStringCompressor.addReference()
  RakNetStringTable.addReference()
  WSAStartupSingleton.AddRef()
  self.defaultMTUSize = mtuSizes[2]
  self.trackFrequencyTable = false
  self.maximumIncomingConnections = 0
  self.maximumNumberOfPeers = 0
  self.bytesReceivedPerSecond = 0
  self.bytesSentPerSecond = 0
  self.activeSystemList = nil
  self.remoteSystemList = nil
  self.remoteSystemLookup = nil
  self.activeSystemListSize = 0
  self.endThreads = true
  self.isMainLoopThreadActive = false
  self.incomingDatagramEventHandler = nil
  self.occasionalPing = false
  self.allowInternalRouting = false
  for i in 0 .. maximumNumberOfInternalIds:
    self.ipList[i].assign(unassignedAddress)
  self.allowConnectionResponseIPMigration = false
  self.incomingPasswordLength = 0
  self.splitMessageProgressInterval = 0
  self.unreliableTimeout = 1000
  self.maxOutgoingBPS = 0
  self.firstExternalID.assign(unassignedAddress)
  self.myGuid = unassignedGuid
  self.userUpdateThreadPtr = nil
  self.userUpdateThreadData = nil
  self.defaultTimeoutTime = 10000
  self.bufferedCommands.setPageSize(0xd80)
  self.socketQueryOutput.setPageSize(0x60)
  self.packetAllocationPoolMutex.lock()
  self.packetAllocationPool.setPageSize(0x1480)
  self.packetAllocationPoolMutex.unlock()
  self.remoteSystemIndexPool.setPageSize(0x180)
  self.generateGUID()
  self.quitAndDataEvents.initEvent()
  self.limitConnectionFrequencyFromTheSameIP = false
  self.resetSendReceipt()

proc generateGUID(self: RakNetRakPeer) {.impl: "raknetrakpeer_generateGUID".} =
  var sec, usec: int32
  timeOfDay(sec, usec)
  self.myGuid.g = cast[uint64](int64(sec *% 1000000 +% usec))

proc resetSendReceipt(self: RakNetRakPeer) {.impl: "raknetrakpeer_resetSendReceipt".} =
  self.sendReceiptSerialMutex.lock()
  self.sendReceiptSerial = 1
  self.sendReceiptSerialMutex.unlock()

proc destruct(self: RakNetRakPeer) {.impl: "raknetrakpeer_destruct".} =
  RakNetRakPeer_shutdown(self, 0, 0, lowPriority)
  self.clearBanList()
  RakNetStringCompressor.removeReference()
  RakNetStringTable.removeReference()
  WSAStartupSingleton.Deref()
  self.quitAndDataEvents.closeEvent()
  destruct(self.sendReceiptSerialMutex)
  destruct(self.packetReturnQueue)
  destruct(self.packetReturnMutex)
  destruct(self.packetAllocationPool)
  destruct(self.packetAllocationPoolMutex)
  destruct(self.quitAndDataEvents)
  if self.securityExceptionList.allocationSize != 0 and self.securityExceptionList.listArray != nil:
    var i = self.securityExceptionList.allocationSize
    while i != 0:
      dec i
      destruct(self.securityExceptionList.listArray[i])
    destruct(self.securityExceptionList)
  destruct(self.socketList)
  destruct(self.securityExceptionMutex)
  destruct(self.socketQueryOutput)
  destruct(self.bufferedPacketsQueueMutex)
  destruct(self.bufferedPacketsQueue)
  destruct(self.bufferedPacketsFreePoolMutex)
  destruct(self.bufferedPacketsFreePool)
  destruct(self.bufferedCommands)
  destruct(self.requestedConnectionQueueMutex)
  destruct(self.requestedConnectionQueue)
  destruct(self.pluginListNTS)
  destruct(self.pluginListTS)
  destruct(self.banList)
  destruct(self.banListMutex)
  destruct(self.incomingQueueMutex)
  destruct(self.rakPeerMutexes[1])
  destruct(self.rakPeerMutexes[0])
  destruct(self.remoteSystemIndexPool)
  destruct(self.offlinePingResponse)

proc updateNetworkLoopEntry(arguments: pointer): pointer {.nimcall, raises: [].} =
  discard RakNet.updateNetworkLoop(arguments)
  nil

proc startup(self: RakNetRakPeer, a0: uint32, a1: ptr RakSocketDescriptor, a2: uint32, a3: int32): int32 {.impl: "raknetrakpeer_startup".} =
  if self.isActive():
    return 1
  if self.myGuid.g == 0:
    self.generateGUID()
    if self.myGuid.g == 0:
      return 10
  var threadPriority = a3
  if threadPriority == -99999:
    threadPriority = 1000
  self.fillIPList()
  self.fillAdapterList()
  if self.myGuid == unassignedGuid:
    RakNetRakPeer.rnr.seedMT(self.generateSeedFromGuid())
  if a1 == nil or a2 == 0:
    return 2
  if a0 == 0:
    return 3
  self.derefAllSockets()
  let descriptors = cast[ptr UncheckedArray[RakSocketDescriptor]](a1)
  var i = 0'u32
  while true:
    let r2 = RakNetRakNetSocket2Allocator.allocRNS2()
    r2.setUserConnectionSocketIndex(i)
    if r2.isBerkleySocket():
      var bbp: RakNetRNS2_BerkleyBindParameters
      bbp.port = descriptors[i].port
      bbp.hostAddress = cast[cstring](addr descriptors[i].hostAddress[0])
      bbp.addressFamily = descriptors[i].socketFamily
      bbp.kind = 2
      bbp.protocol = cast[ptr int32](addr descriptors[i].unk24[12])[]
      bbp.nonBlockingSocket = false
      bbp.setBroadcast = 1
      bbp.setIPHdrIncl = 0
      bbp.doNotFragment = 0
      bbp.pollingThreadPriority = threadPriority
      bbp.eventHandler = self.rns2EventHandler
      bbp.remotePortRakNetWasStartedOn = cast[ptr uint16](addr descriptors[i].unk24[0])[]
      let br = RakNetRNS2_Linux(r2).`bind`(addr bbp, rakPeerFile, 0x204)
      if br == 3:
        RakNetRakNetSocket2Allocator.deallocRNS2(r2)
        self.derefAllSockets()
        return 7
      elif br == 2:
        RakNetRakNetSocket2Allocator.deallocRNS2(r2)
        self.derefAllSockets()
        return 5
      elif br == 1:
        RakNetRakNetSocket2Allocator.deallocRNS2(r2)
        self.derefAllSockets()
        return 4
    self.socketList.push(r2, rakPeerFile, 0)
    inc i
    if i >= a2:
      break
  i = 0
  while true:
    if self.socketList[i].isBerkleySocket():
      RakNetRNS2_Berkley(self.socketList[i]).createRecvPollingThread(threadPriority)
    inc i
    if i == a2:
      break
  for j in 0 ..< maximumNumberOfInternalIds:
    if self.ipList[j] == unassignedAddress:
      break
    if self.socketList[0].isBerkleySocket():
      let port = self.socketList[0].getBoundAddress().getPort()
      self.ipList[j].setPortHostOrder(port)
  if self.maximumNumberOfPeers == 0:
    if self.maximumIncomingConnections > a0:
      self.maximumIncomingConnections = a0
    self.maximumNumberOfPeers = a0
    self.remoteSystemList = cast[ptr UncheckedArray[RemoteSystem]](rakNewArray(uint64(a0) * uint64(sizeof(RemoteSystem))))
    for k in 0'u32 ..< a0:
      construct(self.remoteSystemList[k])
    self.remoteSystemLookup = cast[ptr UncheckedArray[ptr RakNetRemoteSystemIndex]](rakNewArray(uint64(self.maximumNumberOfPeers * remoteSystemLookupHashMultiple) * uint64(sizeof(pointer))))
    self.activeSystemList = cast[ptr UncheckedArray[ptr RemoteSystem]](rakNewArray(uint64(self.maximumNumberOfPeers) * uint64(sizeof(pointer))))
    var k = 0'u32
    while k < self.maximumNumberOfPeers:
      let rs = self.at(k)
      rs.isActive = false
      rs.systemAddress.assign(unassignedAddress)
      rs.guid = unassignedGuid
      rs.myExternalSystemAddress.assign(unassignedAddress)
      rs.connectMode = ConnectMode.NO_ACTION
      rs.mtuSize = self.defaultMTUSize
      rs.remoteSystemIndex = uint16(k)
      self.activeSystemList[k] = rs
      inc k
    k = 0
    while k < self.maximumNumberOfPeers * remoteSystemLookupHashMultiple:
      self.remoteSystemLookup[k] = nil
      inc k
  if self.endThreads:
    self.updateCycleIsRunning = false
    self.endThreads = false
    self.firstExternalID.assign(unassignedAddress)
    self.clearBufferedCommands()
    self.clearBufferedPackets()
    self.clearSocketQueryOutput()
    if not self.isMainLoopThreadActive:
      let errorCode = RakNetRakThread.create(updateNetworkLoopEntry, cast[pointer](self), threadPriority)
      if errorCode != 0:
        self.shutdown(0, 0, lowPriority)
        return 9
    while not self.isMainLoopThreadActive:
      RakNet.rakSleep(10)
  var p = 0'u32
  while p < self.pluginListTS.size:
    self.pluginListTS[p].onRakPeerStartup()
    inc p
  p = 0
  while p < self.pluginListNTS.size:
    self.pluginListNTS[p].onRakPeerStartup()
    inc p
  0

proc fillIPList(self: RakNetRakPeer) {.impl: "raknetrakpeer_fillIPList".} =
  if self.ipList[0] != unassignedAddress:
    return
  RakNetRakNetSocket2.getMyIP(addr self.ipList[0])
  var startingIdx = 0
  while startingIdx < maximumNumberOfInternalIds - 1 and self.ipList[startingIdx] != unassignedAddress:
    var lowestIdx = startingIdx
    var curIdx = startingIdx + 1
    while curIdx < maximumNumberOfInternalIds - 1 and self.ipList[curIdx] != unassignedAddress:
      if self.ipList[curIdx] < self.ipList[startingIdx]:
        lowestIdx = curIdx
      inc curIdx
    if startingIdx != lowestIdx:
      var temp: RakSystemAddress
      copyMem(addr temp, addr self.ipList[startingIdx], sizeof(RakSystemAddress))
      self.ipList[startingIdx].assign(self.ipList[lowestIdx])
      self.ipList[lowestIdx].assign(temp)
    inc startingIdx

proc fillAdapterList(self: RakNetRakPeer) {.impl: "raknetrakpeer_fillAdapterList".} =
  if self.adapterList[0].interfaceIndex != -1:
    return
  RakNetRakNetSocket2(nil).getMyAdapters(addr self.adapterList[0])

proc generateSeedFromGuid(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_generateSeedFromGuid".} =
  uint32(self.myGuid.g shr 32) xor uint32(self.myGuid.g and 0xffffffff'u64)

proc derefAllSockets(self: RakNetRakPeer) {.impl: "raknetrakpeer_derefAllSockets".} =
  var i = 0'u32
  while i < self.socketList.size:
    let s = self.socketList[i]
    if s != nil:
      s.destruct()
    inc i
  self.socketList.clear(false, rakPeerFile, 0)

proc clearBufferedCommands(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearBufferedCommands".} =
  while true:
    let bcs = self.bufferedCommands.pop()
    if bcs == nil:
      break
    if bcs.data != nil:
      rakFreeEx(bcs.data, 0x11c7)
    self.bufferedCommands.memoryPoolMutex.lock()
    self.bufferedCommands.memoryPool.release(bcs, rakPeerFile, 0x11c9)
    self.bufferedCommands.memoryPoolMutex.unlock()
  self.bufferedCommands.clear(rakPeerFile, 0x11cb)

proc clearBufferedPackets(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearBufferedPackets".} =
  self.bufferedPacketsFreePoolMutex.lock()
  while self.bufferedPacketsFreePool.size > 0:
    deleteRecvStruct(self.bufferedPacketsFreePool.pop())
  self.bufferedPacketsFreePoolMutex.unlock()
  self.bufferedPacketsQueueMutex.lock()
  while self.bufferedPacketsQueue.size > 0:
    deleteRecvStruct(self.bufferedPacketsQueue.pop())
  self.bufferedPacketsQueueMutex.unlock()

proc clearSocketQueryOutput(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearSocketQueryOutput".} =
  self.socketQueryOutput.clear(rakPeerFile, 0x11d0)

proc updateNetworkLoop(T: typedesc[RakNet], a0: pointer): int32 {.impl: "raknetrakpeer_updateNetworkLoop".} =
  let rakPeer {.cursor.} = cast[RakNetRakPeer](a0)
  var updateBitStream: RakBitStream
  construct(updateBitStream, uint32(maximumMtuSize))
  rakPeer.isMainLoopThreadActive = true
  while not rakPeer.endThreads:
    if rakPeer.userUpdateThreadPtr != nil:
      rakPeer.userUpdateThreadPtr(rakPeer, rakPeer.userUpdateThreadData)
    discard rakPeer.runUpdateCycle(updateBitStream)
    rakPeer.quitAndDataEvents.waitOnEvent(10)
  rakPeer.isMainLoopThreadActive = false
  destruct(updateBitStream)
  0

proc initializeSecurity(self: RakNetRakPeer, a0: cstring, a1: cstring, a2: bool): bool {.impl: "raknetrakpeer_initializeSecurity".} =
  false

proc disableSecurity(self: RakNetRakPeer) {.impl: "raknetrakpeer_disableSecurity".} =
  discard

proc addToSecurityExceptionList(self: RakNetRakPeer, a0: cstring) {.impl: "raknetrakpeer_addToSecurityExceptionList".} =
  self.securityExceptionMutex.lock()
  var s: RakNetRakString
  construct(s, a0, nil)
  self.securityExceptionList.insert(s, rakPeerFile, 0x34d)
  destruct(s)
  self.securityExceptionMutex.unlock()

proc removeFromSecurityExceptionList(self: RakNetRakPeer, a0: cstring) {.impl: "raknetrakpeer_removeFromSecurityExceptionList".} =
  if self.securityExceptionList.size == 0:
    return
  self.securityExceptionMutex.lock()
  if a0 == nil:
    if self.securityExceptionList.allocationSize != 0:
      if self.securityExceptionList.listArray != nil:
        var i = self.securityExceptionList.allocationSize
        while i != 0:
          dec i
          destruct(self.securityExceptionList.listArray[i])
      self.securityExceptionList.clear(false, rakPeerFile, 0)
  else:
    var i = 0'u32
    while i < self.securityExceptionList.size:
      if self.securityExceptionList[i].ipAddressMatch(a0):
        discard self.securityExceptionList[i].assign(self.securityExceptionList[self.securityExceptionList.size - 1])
        self.securityExceptionList.removeAtIndex(self.securityExceptionList.size - 1)
      else:
        inc i
  self.securityExceptionMutex.unlock()

proc isInSecurityExceptionList(self: RakNetRakPeer, a0: cstring): bool {.impl: "raknetrakpeer_isInSecurityExceptionList".} =
  if self.securityExceptionList.size == 0:
    return false
  self.securityExceptionMutex.lock()
  var i = 0'u32
  while i < self.securityExceptionList.size:
    if self.securityExceptionList[i].ipAddressMatch(a0):
      self.securityExceptionMutex.unlock()
      return true
    inc i
  self.securityExceptionMutex.unlock()
  false

proc setMaximumIncomingConnections(self: RakNetRakPeer, a0: uint16) {.impl: "raknetrakpeer_setMaximumIncomingConnections".} =
  self.maximumIncomingConnections = uint32(a0)

proc getMaximumIncomingConnections(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getMaximumIncomingConnections".} =
  self.maximumIncomingConnections

proc numberOfConnections(self: RakNetRakPeer): uint16 {.impl: "raknetrakpeer_numberOfConnections".} =
  var addresses: DataStructuresList[RakSystemAddress]
  var guids: DataStructuresList[RakNetGuid]
  construct(addresses)
  construct(guids)
  self.getSystemList(addresses, guids)
  result = uint16(addresses.size and 0xffff)
  destruct(guids)
  destruct(addresses)

proc setIncomingPassword(self: RakNetRakPeer, a0: cstring, a1: int32) {.impl: "raknetrakpeer_setIncomingPassword".} =
  var n = a1
  if n > 255:
    n = 255
  if a0 == nil:
    n = 0
  if n > 0:
    copyMem(addr self.incomingPassword[0], a0, n)
  self.incomingPasswordLength = cast[uint8](n)

proc getIncomingPassword(self: RakNetRakPeer, a0: ptr char, a1: ptr int32) {.impl: "raknetrakpeer_getIncomingPassword".} =
  if a0 == nil:
    a1[] = int32(self.incomingPasswordLength)
    return
  if a1[] > int32(self.incomingPasswordLength):
    a1[] = int32(self.incomingPasswordLength)
  if a1[] > 0:
    copyMem(a0, addr self.incomingPassword[0], a1[])

proc connect(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: int32, a4: ptr RakNetPublicKey, a5: uint32, a6: uint32, a7: uint32, a8: uint32): int32 {.impl: "raknetrakpeer_connect".} =
  if a0 == nil or self.endThreads or a5 >= self.socketList.size:
    return 1
  let connectionSocketIndex = self.getRakNetSocketFromUserConnectionSocketIndex(a5)
  var passwordDataLength = a3
  if passwordDataLength > 255:
    passwordDataLength = 255
  if a2 == nil:
    passwordDataLength = 0
  self.sendConnectionRequest(a0, a1, a2, passwordDataLength, a4, connectionSocketIndex, 0, a6, a7, a8)

proc getRakNetSocketFromUserConnectionSocketIndex(self: RakNetRakPeer, a0: uint32): uint32 {.impl: "raknetrakpeer_getRakNetSocketFromUserConnectionSocketIndex".} =
  var i = 0'u32
  while i < self.socketList.size:
    if self.socketList[i].getUserConnectionSocketIndex() == a0:
      return i
    inc i
  0xffffffff'u32

proc newRequestedConnection(systemAddress: RakSystemAddress): ptr Rcs =
  result = createShared(Rcs)
  construct(result.systemAddress)
  result.systemAddress.assign(systemAddress)

proc queueRequestedConnection(self: RakNetRakPeer, rcs: ptr Rcs, systemAddress: RakSystemAddress, line: uint32): int32 =
  self.requestedConnectionQueueMutex.lock()
  var i = 0'u32
  while i < self.requestedConnectionQueue.size:
    if self.requestedConnectionQueue[i].systemAddress == systemAddress:
      self.requestedConnectionQueueMutex.unlock()
      deleteRequestedConnection(rcs)
      return 4
    inc i
  self.requestedConnectionQueue.push(rcs, rakPeerFile, line)
  self.requestedConnectionQueueMutex.unlock()
  0

proc sendConnectionRequest(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: int32, a4: ptr RakNetPublicKey, a5: uint32, a6: uint32, a7: uint32, a8: uint32, a9: uint32): int32 {.impl: "raknetrakpeer_sendConnectionRequest".} =
  var systemAddress: RakSystemAddress
  construct(systemAddress)
  if not systemAddress.fromStringExplicitPort(a0, a1, int32(self.socketList[a5].getBoundAddress().getIPVersion())):
    return 2
  if self.getRemoteSystemFromSystemAddress(systemAddress, false, true) != nil:
    return 3
  let rcs = newRequestedConnection(systemAddress)
  rcs.nextRequestTime = uint64(timeMS32())
  rcs.requestsMade = 0
  rcs.data = nil
  rcs.socket = nil
  rcs.extraData = a6
  rcs.socketIndex = a5
  rcs.actionToTake = 1
  rcs.sendConnectionAttemptCount = a7
  rcs.timeBetweenSendConnectionAttemptsMS = a8
  copyMem(addr rcs.outgoingPassword[0], a2, a3)
  rcs.outgoingPasswordLength = cast[uint8](a3)
  rcs.timeoutTime = a9
  self.queueRequestedConnection(rcs, systemAddress, 0xd74)

proc connectWithSocket(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: int32, a4: RakNetRakNetSocket2, a5: ptr RakNetPublicKey, a6: uint32, a7: uint32, a8: uint32): int32 {.impl: "raknetrakpeer_connectWithSocket".} =
  if a0 == nil or a4 == nil or self.endThreads:
    return 1
  var passwordDataLength = a3
  if passwordDataLength > 255:
    passwordDataLength = 255
  if a2 == nil:
    passwordDataLength = 0
  self.sendConnectionRequest(a0, a1, a2, passwordDataLength, a5, 0, 0, a6, a7, a8, a4)

proc sendConnectionRequest(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: int32, a4: ptr RakNetPublicKey, a5: uint32, a6: uint32, a7: uint32, a8: uint32, a9: uint32, a10: RakNetRakNetSocket2): int32 {.impl: "raknetrakpeer_sendConnectionRequestV2".} =
  var systemAddress: RakSystemAddress
  construct(systemAddress)
  discard systemAddress.fromStringExplicitPort(a0, a1, 0)
  if self.getRemoteSystemFromSystemAddress(systemAddress, false, true) != nil:
    return 3
  let rcs = newRequestedConnection(systemAddress)
  rcs.nextRequestTime = uint64(timeMS32())
  rcs.requestsMade = 0
  rcs.data = nil
  rcs.extraData = a6
  rcs.socketIndex = a5
  rcs.actionToTake = 1
  rcs.sendConnectionAttemptCount = a7
  rcs.timeBetweenSendConnectionAttemptsMS = a8
  copyMem(addr rcs.outgoingPassword[0], a2, a3)
  rcs.outgoingPasswordLength = cast[uint8](a3)
  rcs.timeoutTime = a9
  rcs.socket = a10
  self.queueRequestedConnection(rcs, systemAddress, 0xdaa)

proc shutdown(self: RakNetRakPeer, a0: uint32, a1: uint8, a2: PacketPriority) {.impl: "raknetrakpeer_shutdown".} =
  let systemListSize = self.maximumNumberOfPeers
  if a0 > 0:
    var i = 0'u32
    while i < systemListSize:
      if self.remoteSystemList[i].isActive:
        self.notifyAndFlagForShutdown(self.remoteSystemList[i].systemAddress, false, a1, a2)
      inc i
    var time = timeMS32()
    let startWaitingTime = time
    while time - startWaitingTime < a0:
      var anyActive = false
      var j = 0'u32
      while j < systemListSize:
        if self.remoteSystemList[j].isActive:
          anyActive = true
          break
        inc j
      if not anyActive:
        break
      RakNet.rakSleep(15)
      time = timeMS32()
  var i = 0'u32
  while i < self.pluginListTS.size:
    self.pluginListTS[i].onRakPeerShutdown()
    inc i
  i = 0
  while i < self.pluginListNTS.size:
    self.pluginListNTS[i].onRakPeerShutdown()
    inc i
  self.activeSystemListSize = 0
  self.quitAndDataEvents.setEvent()
  self.endThreads = true
  i = 0
  while i < self.socketList.size:
    if self.socketList[i].isBerkleySocket():
      RakNetRNS2_Berkley(self.socketList[i]).signalStopRecvPollingThread()
    inc i
  while self.isMainLoopThreadActive:
    self.endThreads = true
    RakNet.rakSleep(15)
  i = 0
  while i < self.socketList.size:
    if self.socketList[i].isBerkleySocket():
      RakNetRNS2_Berkley(self.socketList[i]).blockOnStopRecvPollingThread()
    inc i
  i = 0
  while i < systemListSize:
    let rs = self.at(i)
    rs.isActive = false
    rs.reliabilityLayer.reset(false, rs.mtuSize, false)
    rs.rakNetSocket = nil
    inc i
  self.maximumNumberOfPeers = 0
  self.packetReturnMutex.lock()
  i = 0
  while i < self.packetReturnQueue.size:
    self.deallocatePacket(self.packetReturnQueue[i])
    inc i
  self.packetReturnQueue.clear(rakPeerFile, 0)
  self.packetReturnMutex.unlock()
  self.packetAllocationPoolMutex.lock()
  self.packetAllocationPool.clear(rakPeerFile, 0x4a4)
  self.packetAllocationPoolMutex.unlock()
  self.derefAllSockets()
  self.clearBufferedCommands()
  self.clearBufferedPackets()
  self.clearSocketQueryOutput()
  self.bytesReceivedPerSecond = 0
  self.bytesSentPerSecond = 0
  self.clearRequestedConnectionList()
  let temp = self.remoteSystemList
  self.remoteSystemList = nil
  if temp != nil:
    var k = systemListSize
    while k != 0:
      dec k
      destruct(temp[k].reliabilityLayer)
    rakDeleteArray(temp)
  rakDeleteArray(self.activeSystemList)
  self.activeSystemList = nil
  self.clearRemoteSystemLookup()
  self.resetSendReceipt()

proc notifyAndFlagForShutdown(self: RakNetRakPeer, a0: RakSystemAddress, a1: bool, a2: uint8, a3: PacketPriority) {.impl: "raknetrakpeer_notifyAndFlagForShutdown".} =
  var temp: RakBitStream
  construct(temp, 1)
  temp.writeU8(idDisconnectionNotification)
  if a1:
    discard self.sendImmediate(cast[ptr char](temp.data), temp.numberOfBitsUsed, a3, reliableOrdered, char(a2), initAddressOrGuid(a0), false, false, RakNet.getTimeUS(), 0)
    let rss = self.getRemoteSystemFromSystemAddress(a0, true, true)
    rss.connectMode = ConnectMode.DISCONNECT_ASAP
  else:
    self.sendBuffered(cast[cstring](temp.data), temp.numberOfBitsUsed, a3, reliableOrdered, char(a2), initAddressOrGuid(a0), false, ConnectMode.DISCONNECT_ASAP, 0)
  destruct(temp)

proc clearRequestedConnectionList(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearRequestedConnectionList".} =
  var freeQueue: DataStructuresQueue[ptr Rcs]
  construct(freeQueue)
  self.requestedConnectionQueueMutex.lock()
  while self.requestedConnectionQueue.size != 0:
    freeQueue.push(self.requestedConnectionQueue.pop(), rakPeerFile, 0)
  self.requestedConnectionQueueMutex.unlock()
  var i = 0'u32
  while i < freeQueue.size:
    deleteRequestedConnection(freeQueue[i])
    inc i
  destruct(freeQueue)

proc clearRemoteSystemLookup(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearRemoteSystemLookup".} =
  self.remoteSystemIndexPool.clear(rakPeerFile, 0xfde)
  rakDeleteArray(self.remoteSystemLookup)
  self.remoteSystemLookup = nil

proc getConnectionList(self: RakNetRakPeer, a0: ptr RakSystemAddress, a1: ptr uint16): bool {.impl: "raknetrakpeer_getConnectionList".} =
  if a1 == nil:
    return false
  if self.remoteSystemList == nil or self.endThreads:
    a1[] = 0
    return false
  var addresses: DataStructuresList[RakSystemAddress]
  var guids: DataStructuresList[RakNetGuid]
  construct(addresses)
  construct(guids)
  self.getSystemList(addresses, guids)
  if a0 != nil:
    let remoteSystems = cast[ptr UncheckedArray[RakSystemAddress]](a0)
    var i = 0'u16
    while i < a1[] and uint32(i) < addresses.size:
      remoteSystems[i].assign(addresses[uint32(i)])
      inc i
    a1[] = i
  else:
    a1[] = uint16(addresses.size and 0xffff)
  destruct(guids)
  destruct(addresses)
  true

proc getNextSendReceipt(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getNextSendReceipt".} =
  self.sendReceiptSerialMutex.lock()
  result = self.sendReceiptSerial
  self.sendReceiptSerialMutex.unlock()

proc incrementNextSendReceipt(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_incrementNextSendReceipt".} =
  self.sendReceiptSerialMutex.lock()
  result = self.sendReceiptSerial
  inc self.sendReceiptSerial
  if self.sendReceiptSerial == 0:
    self.sendReceiptSerial = 1
  self.sendReceiptSerialMutex.unlock()

proc sendLoopbackReceipt(self: RakNetRakPeer) =
  var buff: array[5, uint8]
  buff[0] = idSndReceiptAcked
  self.sendReceiptSerialMutex.lock()
  copyMem(addr buff[1], addr self.sendReceiptSerial, 4)
  self.sendReceiptSerialMutex.unlock()
  self.sendLoopback(cast[cstring](addr buff[0]), 5)

proc send(self: RakNetRakPeer, a0: cstring, a1: int32, a2: PacketPriority, a3: PacketReliability, a4: char, a5: RakAddressOrGuid, a6: bool, a7: uint32): uint32 {.impl: "raknetrakpeer_send".} =
  if a0 == nil or a1 < 0:
    return 0
  if self.remoteSystemList == nil or self.endThreads:
    return 0
  if not a6 and a5.isUndefined():
    return 0
  var usedSendReceipt = a7
  if usedSendReceipt == 0:
    usedSendReceipt = self.incrementNextSendReceipt()
  if not a6 and self.isLoopbackAddress(a5, true):
    self.sendLoopback(a0, a1)
    if int32(a3) >= unreliableWithAckReceipt:
      self.sendLoopbackReceipt()
    return usedSendReceipt
  self.sendBuffered(a0, uint32(a1) * 8, a2, a3, a4, initAddressOrGuid(a5), a6, ConnectMode.NO_ACTION, usedSendReceipt)
  usedSendReceipt

proc isLoopbackAddress(self: RakNetRakPeer, a0: RakAddressOrGuid, a1: bool): bool {.impl: "raknetrakpeer_isLoopbackAddress".} =
  if a0.rakNetGuid != unassignedGuid:
    return a0.rakNetGuid == self.myGuid
  var i = 0
  while i < maximumNumberOfInternalIds and self.ipList[i] != unassignedAddress:
    if a1:
      if self.ipList[i] == a0.systemAddress:
        return true
    else:
      if self.ipList[i].equalsExcludingPort(a0.systemAddress):
        return true
    inc i
  if a1:
    a0.systemAddress == self.firstExternalID
  else:
    a0.systemAddress.equalsExcludingPort(self.firstExternalID)

proc sendBuffered(self: RakNetRakPeer, a0: cstring, a1: uint32, a2: PacketPriority, a3: PacketReliability, a4: char, a5: RakAddressOrGuid, a6: bool, a7: RakNetRakPeerRemoteSystemStructConnectMode, a8: uint32) {.impl: "raknetrakpeer_sendBuffered".} =
  self.bufferedCommands.memoryPoolMutex.lock()
  let bcs = self.bufferedCommands.memoryPool.allocate(rakPeerFile, 0x10e0)
  self.bufferedCommands.memoryPoolMutex.unlock()
  construct(bcs.systemIdentifier.rakNetGuid)
  construct(bcs.systemIdentifier.systemAddress)
  let n = (a1 + 7) shr 3
  bcs.data = rakMallocEx(n, 0x10e1)
  if bcs.data == nil:
    (RakNet.notifyOutOfMemory)(rakPeerFile, 0x10e4)
    self.bufferedCommands.memoryPoolMutex.lock()
    self.bufferedCommands.memoryPool.release(bcs, rakPeerFile, 0x10e5)
    self.bufferedCommands.memoryPoolMutex.unlock()
    return
  copyMem(bcs.data, a0, n)
  bcs.numberOfBitsToSend = a1
  bcs.priority = a2
  bcs.reliability = a3
  bcs.orderingChannel = a4
  bcs.systemIdentifier.rakNetGuid = a5.rakNetGuid
  bcs.systemIdentifier.systemAddress.assign(a5.systemAddress)
  bcs.broadcast = a6
  bcs.connectionMode = a7
  bcs.receipt = a8
  bcs.command = bcsSend
  self.bufferedCommands.push(bcs)
  if int32(a2) == int32(immediatePriority):
    self.quitAndDataEvents.setEvent()

proc sendLoopback(self: RakNetRakPeer, a0: cstring, a1: int32) {.impl: "raknetrakpeer_sendLoopback".} =
  if a0 == nil or a1 < 0:
    return
  let packet = self.allocPacket(uint32(a1), rakPeerFile, 0x554)
  copyMem(packet.data, a0, a1)
  packet.systemAddress.assign(self.getLoopbackAddress())
  packet.guid = self.myGuid
  self.pushBackPacket(packet, false)

proc getLoopbackAddress(self: RakNetRakPeer): RakSystemAddress {.impl: "raknetrakpeer_getLoopbackAddress".} =
  copyMem(addr result, addr self.ipList[0], sizeof(RakSystemAddress))

proc send(self: RakNetRakPeer, a0: ptr RakBitStream, a1: PacketPriority, a2: PacketReliability, a3: char, a4: RakAddressOrGuid, a5: bool, a6: uint32): uint32 {.impl: "raknetrakpeer_sendV2".} =
  if a0[].bytesUsed == 0:
    return 0
  if self.remoteSystemList == nil or self.endThreads:
    return 0
  if not a5 and a4.isUndefined():
    return 0
  var usedSendReceipt = a6
  if usedSendReceipt == 0:
    usedSendReceipt = self.incrementNextSendReceipt()
  if not a5 and self.isLoopbackAddress(a4, true):
    self.sendLoopback(cast[cstring](a0.data), int32(a0[].bytesUsed))
    if int32(a2) >= unreliableWithAckReceipt:
      self.sendLoopbackReceipt()
    return usedSendReceipt
  self.sendBuffered(cast[cstring](a0.data), a0.numberOfBitsUsed, a1, a2, a3, initAddressOrGuid(a4), a5, ConnectMode.NO_ACTION, usedSendReceipt)
  usedSendReceipt

proc sendList(self: RakNetRakPeer, a0: ptr UncheckedArray[cstring], a1: ptr UncheckedArray[int32], a2: int32, a3: PacketPriority, a4: PacketReliability, a5: char, a6: RakAddressOrGuid, a7: bool, a8: uint32): uint32 {.impl: "raknetrakpeer_sendList".} =
  if a0 == nil or a1 == nil:
    return 0
  if self.remoteSystemList == nil or self.endThreads:
    return 0
  if a2 == 0:
    return 0
  if not a7 and a6.isUndefined():
    return 0
  var usedSendReceipt = a8
  if usedSendReceipt == 0:
    usedSendReceipt = self.incrementNextSendReceipt()
  self.sendBufferedList(a0, a1, a2, a3, a4, a5, initAddressOrGuid(a6), a7, ConnectMode.NO_ACTION, usedSendReceipt)
  usedSendReceipt

proc sendBufferedList(self: RakNetRakPeer, a0: ptr UncheckedArray[cstring], a1: ptr UncheckedArray[int32], a2: int32, a3: PacketPriority, a4: PacketReliability, a5: char, a6: RakAddressOrGuid, a7: bool, a8: RakNetRakPeerRemoteSystemStructConnectMode, a9: uint32) {.impl: "raknetrakpeer_sendBufferedList".} =
  var totalLength = 0'u32
  for i in 0 ..< a2:
    if a1[i] > 0:
      totalLength += uint32(a1[i])
  if totalLength == 0:
    return
  let dataAggregate = rakMallocEx(totalLength, 0x110f)
  if dataAggregate == nil:
    (RakNet.notifyOutOfMemory)(rakPeerFile, 0x1112)
    return
  var lengthOffset = 0'u32
  for i in 0 ..< a2:
    if a1[i] > 0:
      copyMem(cast[pointer](cast[uint](dataAggregate) + uint(lengthOffset)), a0[i], a1[i])
      lengthOffset += uint32(a1[i])
  if not a7 and self.isLoopbackAddress(a6, true):
    self.sendLoopback(cast[cstring](dataAggregate), int32(totalLength))
    rakFreeEx(dataAggregate, 0x1121)
    return
  self.bufferedCommands.memoryPoolMutex.lock()
  let bcs = self.bufferedCommands.memoryPool.allocate(rakPeerFile, 0x1129)
  self.bufferedCommands.memoryPoolMutex.unlock()
  construct(bcs.systemIdentifier.rakNetGuid)
  construct(bcs.systemIdentifier.systemAddress)
  bcs.data = dataAggregate
  bcs.numberOfBitsToSend = totalLength shl 3
  bcs.priority = a3
  bcs.reliability = a4
  bcs.orderingChannel = a5
  bcs.systemIdentifier.rakNetGuid = a6.rakNetGuid
  bcs.systemIdentifier.systemAddress.assign(a6.systemAddress)
  bcs.broadcast = a7
  bcs.connectionMode = a8
  bcs.receipt = a9
  bcs.command = bcsSend
  self.bufferedCommands.push(bcs)
  if int32(a3) == int32(immediatePriority):
    self.quitAndDataEvents.setEvent()

proc receive(self: RakNetRakPeer): ptr RakPacket {.impl: "raknetrakpeer_receive".} =
  if not self.isActive():
    return nil
  var i = 0'u32
  while i < self.pluginListTS.size:
    self.pluginListTS[i].update()
    inc i
  i = 0
  while i < self.pluginListNTS.size:
    self.pluginListNTS[i].update()
    inc i
  var packet: ptr RakPacket
  while true:
    self.packetReturnMutex.lock()
    if self.packetReturnQueue.isEmpty():
      packet = nil
    else:
      packet = self.packetReturnQueue.pop()
    self.packetReturnMutex.unlock()
    if packet == nil:
      return nil
    if packet.length >= 9 and packet.data[0] == idTimestamp:
      self.shiftIncomingTimestamp(addr packet.data[1], packet.systemAddress)
    self.callPluginCallbacks(self.pluginListTS, packet)
    self.callPluginCallbacks(self.pluginListNTS, packet)
    i = 0
    while i < self.pluginListTS.size:
      let pluginResult = self.pluginListTS[i].onReceive(packet)
      if pluginResult == 0:
        self.deallocatePacket(packet)
        packet = nil
        break
      elif pluginResult == 2:
        packet = nil
        break
      inc i
    i = 0
    while i < self.pluginListNTS.size:
      let pluginResult = self.pluginListNTS[i].onReceive(packet)
      if pluginResult == 0:
        self.deallocatePacket(packet)
        packet = nil
        break
      elif pluginResult == 2:
        packet = nil
        break
      inc i
    if packet != nil:
      break
  packet

proc shiftIncomingTimestamp(self: RakNetRakPeer, a0: ptr uint8, a1: RakSystemAddress) {.impl: "raknetrakpeer_shiftIncomingTimestamp".} =
  var timeBS: RakBitStream
  construct(timeBS, a0, 8, false)
  var encodedTimestamp: uint64
  discard timeBS.readU64(encodedTimestamp)
  encodedTimestamp = encodedTimestamp - self.getBestClockDifferential(a1)
  timeBS.setWriteOffset(0)
  timeBS.writeU64(encodedTimestamp)
  destruct(timeBS)

proc callPluginCallbacks(self: RakNetRakPeer, a0: var DataStructuresList[RakNetPluginInterface2], a1: ptr RakPacket) {.impl: "raknetrakpeer_callPluginCallbacks".} =
  var i = 0'u32
  while i < a0.size:
    case a1.data[0]
    of idDisconnectionNotification:
      a0[i].onClosedConnection(a1.systemAddress, a1.guid, RakNetPI2_LostConnectionReason(1))
    of idConnectionLost:
      a0[i].onClosedConnection(a1.systemAddress, a1.guid, RakNetPI2_LostConnectionReason(2))
    of idNewIncomingConnection:
      a0[i].onNewConnection(a1.systemAddress, a1.guid, true)
    of idConnectionRequestAccepted:
      a0[i].onNewConnection(a1.systemAddress, a1.guid, false)
    of idConnectionAttemptFailed:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(0))
    of idRemoteSystemRequiresPublicKey:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(8))
    of idOurSystemRequiresSecurity:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(9))
    of idPublicKeyMismatch:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(10))
    of idAlreadyConnected:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(1))
    of idNoFreeIncomingConnections:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(2))
    of idConnectionBanned:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(4))
    of idInvalidPassword:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(5))
    of idIncompatibleProtocolVersion:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(6))
    of idIpRecentlyConnected:
      a0[i].onFailedConnectionAttempt(a1, RakNetPI2_FailedConnectionAttemptReason(7))
    else:
      discard
    inc i

proc deallocatePacket(self: RakNetRakPeer, a0: ptr RakPacket) {.impl: "raknetrakpeer_deallocatePacket".} =
  if a0 == nil:
    return
  if a0.deleteData:
    rakFreeEx(a0.data, 0x659)
    self.packetAllocationPoolMutex.lock()
    self.packetAllocationPool.release(a0, rakPeerFile, 0x65c)
    self.packetAllocationPoolMutex.unlock()
  else:
    rakFreeEx(a0, 0x661)

proc getMaximumNumberOfPeers(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getMaximumNumberOfPeers".} =
  self.maximumNumberOfPeers

proc closeConnection(self: RakNetRakPeer, a0: RakAddressOrGuid, a1: bool, a2: uint8, a3: PacketPriority) {.impl: "raknetrakpeer_closeConnection".} =
  self.closeConnectionInternal(a0, a1, false, a2, a3)
  if not a1 and self.getConnectionState(initAddressOrGuid(a0)) == 2:
    let packet = self.allocPacket(1, rakPeerFile, 0x68b)
    packet.data[0] = idConnectionLost
    packet.guid =
      if a0.rakNetGuid == unassignedGuid: self.getGuidFromSystemAddress(a0.systemAddress)
      else: a0.rakNetGuid
    if a0.systemAddress == unassignedAddress:
      packet.systemAddress.assign(self.getSystemAddressFromGuid(a0.rakNetGuid))
    else:
      packet.systemAddress.assign(a0.systemAddress)
    packet.systemAddress.systemIndex = cast[uint16](self.getIndexFromSystemAddress(packet.systemAddress))
    packet.guid.systemIndex = packet.systemAddress.systemIndex
    packet.wasGeneratedLocally = true
    self.addPacketToProducer(packet, 0x11e7)

proc closeConnectionInternal(self: RakNetRakPeer, a0: RakAddressOrGuid, a1: bool, a2: bool, a3: uint8, a4: PacketPriority) {.impl: "raknetrakpeer_closeConnectionInternal".} =
  if a0.isUndefined():
    return
  if self.remoteSystemList == nil or self.endThreads:
    return
  var target: RakSystemAddress
  construct(target)
  if a0.systemAddress != unassignedAddress:
    target.assign(a0.systemAddress)
  else:
    target.assign(self.getSystemAddressFromGuid(a0.rakNetGuid))
  if target != unassignedAddress and a2:
    target.fixForIPVersion(self.socketList[0].getBoundAddress())
  if a1:
    self.notifyAndFlagForShutdown(target, a2, a3, a4)
  elif a2:
    let index = self.getRemoteSystemIndex(target)
    if index != 0xffffffff'u32:
      if self.remoteSystemList[index].isActive:
        self.removeFromActiveSystemList(target)
        let rs = self.at(index)
        rs.isActive = false
        rs.guid = unassignedGuid
        rs.reliabilityLayer.reset(false, rs.mtuSize, false)
        rs.rakNetSocket = nil
  else:
    self.bufferedCommands.memoryPoolMutex.lock()
    let bcs = self.bufferedCommands.memoryPool.allocate(rakPeerFile, 0x10d1)
    self.bufferedCommands.memoryPoolMutex.unlock()
    construct(bcs.systemIdentifier.rakNetGuid)
    construct(bcs.systemIdentifier.systemAddress)
    bcs.command = bcsCloseConnection
    bcs.systemIdentifier.rakNetGuid = unassignedGuid
    bcs.systemIdentifier.systemAddress.assign(target)
    bcs.data = nil
    bcs.orderingChannel = char(a3)
    bcs.priority = a4
    self.bufferedCommands.push(bcs)

proc cancelConnectionAttempt(self: RakNetRakPeer, a0: RakSystemAddress) {.impl: "raknetrakpeer_cancelConnectionAttempt".} =
  self.requestedConnectionQueueMutex.lock()
  var i = 0'u32
  while i < self.requestedConnectionQueue.size:
    if self.requestedConnectionQueue[i].systemAddress == a0:
      deleteRequestedConnection(self.requestedConnectionQueue[i])
      self.requestedConnectionQueue.removeAtIndex(i)
      break
    inc i
  self.requestedConnectionQueueMutex.unlock()

proc getConnectionState(self: RakNetRakPeer, a0: RakAddressOrGuid): int32 {.impl: "raknetrakpeer_getConnectionState".} =
  if a0.systemAddress != unassignedAddress:
    self.requestedConnectionQueueMutex.lock()
    var i = 0'u32
    while i < self.requestedConnectionQueue.size:
      if self.requestedConnectionQueue[i].systemAddress == a0.systemAddress:
        self.requestedConnectionQueueMutex.unlock()
        return 0
      inc i
    self.requestedConnectionQueueMutex.unlock()
  var index: uint32
  if a0.systemAddress != unassignedAddress:
    index = self.getIndexFromSystemAddress(a0.systemAddress, false)
  else:
    index = self.getIndexFromGuid(a0.rakNetGuid)
  if index == 0xffffffff'u32:
    return 6
  if not self.remoteSystemList[index].isActive:
    return 5
  case self.remoteSystemList[index].connectMode
  of ConnectMode.DISCONNECT_ASAP: 3
  of ConnectMode.DISCONNECT_ASAP_SILENTLY: 4
  of ConnectMode.DISCONNECT_ON_NO_ACK: 3
  of ConnectMode.REQUESTED_CONNECTION: 1
  of ConnectMode.HANDLING_CONNECTION_REQUEST: 1
  of ConnectMode.UNVERIFIED_SENDER: 1
  of ConnectMode.CONNECTED: 2
  else: 6

proc getIndexFromSystemAddress(self: RakNetRakPeer, a0: RakSystemAddress, a1: bool): uint32 {.impl: "raknetrakpeer_getIndexFromSystemAddress".} =
  if a0 == unassignedAddress:
    return 0xffffffff'u32
  if a0.systemIndex != 0xffff'u16 and uint32(a0.systemIndex) < self.maximumNumberOfPeers and
      self.remoteSystemList[a0.systemIndex].systemAddress == a0 and self.remoteSystemList[a0.systemIndex].isActive:
    return uint32(a0.systemIndex)
  if a1:
    return self.getRemoteSystemIndex(a0)
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].isActive and self.remoteSystemList[i].systemAddress == a0:
      return i
    inc i
  i = 0
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].systemAddress == a0:
      return i
    inc i
  0xffffffff'u32

proc getIndexFromGuid(self: RakNetRakPeer, a0: RakNetGuid): uint32 {.impl: "raknetrakpeer_getIndexFromGuid".} =
  if a0 == unassignedGuid:
    return 0xffffffff'u32
  if a0.systemIndex != 0xffff'u16 and uint32(a0.systemIndex) < self.maximumNumberOfPeers and
      self.remoteSystemList[a0.systemIndex].guid == a0 and self.remoteSystemList[a0.systemIndex].isActive:
    return uint32(a0.systemIndex)
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].isActive and self.remoteSystemList[i].guid == a0:
      return i
    inc i
  i = 0
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].guid == a0:
      return i
    inc i
  0xffffffff'u32

proc getIndexFromSystemAddress(self: RakNetRakPeer, a0: RakSystemAddress): uint32 {.impl: "raknetrakpeer_getIndexFromSystemAddressV2".} =
  self.getIndexFromSystemAddress(a0, false)

proc getSystemAddressFromIndex(self: RakNetRakPeer, a0: uint32): RakSystemAddress {.impl: "raknetrakpeer_getSystemAddressFromIndex".} =
  if a0 < self.maximumNumberOfPeers:
    if self.remoteSystemList[a0].isActive and self.remoteSystemList[a0].connectMode == ConnectMode.CONNECTED:
      copyMem(addr result, addr self.remoteSystemList[a0].systemAddress, sizeof(RakSystemAddress))
      return
  copyMem(addr result, addr unassignedAddress, sizeof(RakSystemAddress))

proc getGUIDFromIndex(self: RakNetRakPeer, a0: uint32): RakNetGuid {.impl: "raknetrakpeer_getGUIDFromIndex".} =
  if a0 < self.maximumNumberOfPeers:
    if self.remoteSystemList[a0].isActive and self.remoteSystemList[a0].connectMode == ConnectMode.CONNECTED:
      return self.remoteSystemList[a0].guid
  unassignedGuid

proc getSystemList(self: RakNetRakPeer, a0: var DataStructuresList[RakSystemAddress], a1: var DataStructuresList[RakNetGuid]) {.impl: "raknetrakpeer_getSystemList".} =
  a0.clear(false, rakPeerFile, 0)
  a1.clear(false, rakPeerFile, 0)
  if self.remoteSystemList == nil or self.endThreads:
    return
  var i = 0'u32
  while i < self.activeSystemListSize:
    if self.activeSystemList[i].isActive and self.activeSystemList[i].connectMode == ConnectMode.CONNECTED:
      a0.insert(self.activeSystemList[i].systemAddress, rakPeerFile, 0x73b)
      a1.insert(self.activeSystemList[i].guid, rakPeerFile, 0x73c)
    inc i

proc addToBanList(self: RakNetRakPeer, a0: cstring, a1: uint32) {.impl: "raknetrakpeer_addToBanList".} =
  let time = timeMS32()
  if a0 == nil or a0[0] == '\0' or a0.len > 15:
    return
  self.banListMutex.lock()
  var index = 0'u32
  while index < self.banList.size:
    if a0 == self.banList[index].ip:
      if a1 == 0:
        self.banList[index].timeout = 0
      else:
        self.banList[index].timeout = time + a1
      self.banListMutex.unlock()
      return
    inc index
  self.banListMutex.unlock()
  let banStruct = createShared(RakNetRakPeerBanStruct)
  banStruct.ip = cast[cstring](rakMallocEx(16, 0x768))
  if a1 == 0:
    banStruct.timeout = 0
  else:
    banStruct.timeout = time + a1
  copyMem(banStruct.ip, a0, a0.len + 1)
  self.banListMutex.lock()
  self.banList.insert(banStruct, rakPeerFile, 0)
  self.banListMutex.unlock()

proc removeFromBanList(self: RakNetRakPeer, a0: cstring) {.impl: "raknetrakpeer_removeFromBanList".} =
  if a0 == nil or a0[0] == '\0' or a0.len > 15:
    return
  var temp: ptr RakNetRakPeerBanStruct = nil
  self.banListMutex.lock()
  var index = 0'u32
  while index < self.banList.size:
    if a0 == self.banList[index].ip:
      temp = self.banList[index]
      self.banList[index] = self.banList[self.banList.size - 1]
      self.banList.removeAtIndex(self.banList.size - 1)
      break
    inc index
  self.banListMutex.unlock()
  if temp != nil:
    rakFreeEx(temp.ip, 0x797)
    deallocShared(temp)

proc clearBanList(self: RakNetRakPeer) {.impl: "raknetrakpeer_clearBanList".} =
  self.banListMutex.lock()
  var index = 0'u32
  while index < self.banList.size:
    rakFreeEx(self.banList[index].ip, 0x7a9)
    if self.banList[index] != nil:
      deallocShared(self.banList[index])
    inc index
  self.banList.clear(false, rakPeerFile, 0)
  self.banListMutex.unlock()

proc setLimitIPConnectionFrequency(self: RakNetRakPeer, a0: bool) {.impl: "raknetrakpeer_setLimitIPConnectionFrequency".} =
  self.limitConnectionFrequencyFromTheSameIP = a0

proc isBanned(self: RakNetRakPeer, a0: cstring): bool {.impl: "raknetrakpeer_isBanned".} =
  if a0 == nil or a0[0] == '\0' or a0.len > 15:
    return false
  if self.banList.size == 0:
    return false
  let time = timeMS32()
  self.banListMutex.lock()
  var banListIndex = 0'u32
  while banListIndex < self.banList.size:
    if self.banList[banListIndex].timeout > 0 and self.banList[banListIndex].timeout < time:
      let temp = self.banList[banListIndex]
      self.banList[banListIndex] = self.banList[self.banList.size - 1]
      self.banList.removeAtIndex(self.banList.size - 1)
      rakFreeEx(temp.ip, 0x7dc)
      if temp != nil:
        deallocShared(temp)
    else:
      var characterIndex = 0
      while true:
        let b = self.banList[banListIndex].ip[characterIndex]
        let c = a0[characterIndex]
        if b == c:
          if c == '\0':
            self.banListMutex.unlock()
            return true
          inc characterIndex
        else:
          if b == '\0' or c == '\0':
            break
          if b == '*':
            self.banListMutex.unlock()
            return true
          break
      inc banListIndex
  self.banListMutex.unlock()
  false

proc ping(self: RakNetRakPeer, a0: RakSystemAddress) {.impl: "raknetrakpeer_ping".} =
  self.pingInternal(a0, false, unreliable)

proc pingInternal(self: RakNetRakPeer, a0: RakSystemAddress, a1: bool, a2: PacketReliability) {.impl: "raknetrakpeer_pingInternal".} =
  if not self.isActive():
    return
  var bitStream: RakBitStream
  construct(bitStream, 9)
  bitStream.writeU8(idConnectedPing)
  bitStream.writeU64(RakNet.getTime())
  if a1:
    discard self.sendImmediate(cast[ptr char](bitStream.data), bitStream.numberOfBitsUsed, immediatePriority, a2, '\0', initAddressOrGuid(a0), false, false, RakNet.getTimeUS(), 0)
  else:
    discard self.send(addr bitStream, immediatePriority, a2, '\0', initAddressOrGuid(a0), false, 0)
  destruct(bitStream)

proc directSocketSend(self: RakNetRakPeer, data: pointer, bits: uint32, address: RakSystemAddress) =
  var i = 0'u32
  while i < self.pluginListNTS.size:
    self.pluginListNTS[i].onDirectSocketSend(cast[cstring](data), bits, address)
    inc i

proc sendNatTraversalMessage(self: RakNetRakPeer, a0: RakSystemAddress) {.impl: "raknetrakpeer_sendNatTraversalMessage".} =
  if not self.isActive():
    return
  var bsOut: RakBitStream
  construct(bsOut, 0x11)
  bsOut.writeU8(idNatTraversalPing)
  bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
  let realIndex = self.getRakNetSocketFromUserConnectionSocketIndex(0)
  var bsp: RakNetRNS2_SendParameters
  construct(bsp.systemAddress)
  bsp.ttl = 0
  bsp.data = cast[ptr char](bsOut.data)
  bsp.length = int32(bsOut.bytesUsed)
  bsp.systemAddress.assign(a0)
  if bsp.systemAddress == unassignedAddress:
    destruct(bsOut)
    return
  bsp.systemAddress.fixForIPVersion(self.socketList[realIndex].getBoundAddress())
  self.directSocketSend(bsOut.data, bsOut.numberOfBitsUsed, bsp.systemAddress)
  discard self.socketList[realIndex].send(addr bsp, rakPeerFile, 0x837)
  destruct(bsOut)

proc ping(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: bool, a3: uint32): bool {.impl: "raknetrakpeer_pingV2".} =
  if a0 == nil:
    return false
  var bitStream: RakBitStream
  construct(bitStream, 9)
  if a2:
    bitStream.writeU8(idUnconnectedPingOpenConnections)
  else:
    bitStream.writeU8(idUnconnectedPing)
  bitStream.writeU64(RakNet.getTime())
  bitStream.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
  bitStream.writeU64(self.getMyGUID().g)
  let realIndex = self.getRakNetSocketFromUserConnectionSocketIndex(a3)
  if realIndex == 0xffffffff'u32:
    destruct(bitStream)
    return false
  var bsp: RakNetRNS2_SendParameters
  construct(bsp.systemAddress)
  bsp.ttl = 0
  bsp.data = cast[ptr char](bitStream.data)
  bsp.length = int32(bitStream.bytesUsed)
  discard bsp.systemAddress.fromStringExplicitPort(a0, a1, int32(self.socketList[realIndex].getBoundAddress().getIPVersion()))
  if bsp.systemAddress == unassignedAddress:
    destruct(bitStream)
    return false
  bsp.systemAddress.fixForIPVersion(self.socketList[realIndex].getBoundAddress())
  if bsp.systemAddress.getIPVersion() == 6 and bsp.systemAddress.isMulticastAddress():
    let adapterCount = self.getNumberOfAdapters()
    var j = 0'u32
    while j != adapterCount:
      let adapter = self.getLocalAdapter(j)
      if not adapter.isDisabled:
        self.socketList[realIndex].setMulticastInterface(adapter.interfaceIndex)
        self.directSocketSend(bitStream.data, bitStream.numberOfBitsUsed, bsp.systemAddress)
        let sendResult = self.socketList[realIndex].send(addr bsp, rakPeerFile, 0x889)
        if sendResult < 0:
          adapter.isDisabled = true
          if RakNet.rakDebugLogCallback != nil:
            discard (RakNet.rakDebugLogCallback)("Disabling Network Adapter Index %d from multicasting", [fmtArg(adapter.interfaceIndex)])
      inc j
    if adapterCount == 0:
      self.socketList[realIndex].setMulticastInterface(0)
      self.directSocketSend(bitStream.data, bitStream.numberOfBitsUsed, bsp.systemAddress)
      discard self.socketList[realIndex].send(addr bsp, rakPeerFile, 0x899)
  else:
    self.directSocketSend(bitStream.data, bitStream.numberOfBitsUsed, bsp.systemAddress)
    discard self.socketList[realIndex].send(addr bsp, rakPeerFile, 0x8a1)
  destruct(bitStream)
  true

proc getAveragePing(self: RakNetRakPeer, a0: RakAddressOrGuid): int32 {.impl: "raknetrakpeer_getAveragePing".} =
  let remoteSystem = self.getRemoteSystem(initAddressOrGuid(a0), false, false)
  if remoteSystem == nil:
    return -1
  var sum = 0'u32
  var quantity = 0'i32
  while quantity < 5:
    if remoteSystem.pingAndClockDifferential[quantity].pingTime == 65535:
      break
    sum += uint32(remoteSystem.pingAndClockDifferential[quantity].pingTime)
    inc quantity
  if quantity > 0:
    return int32(sum div uint32(quantity))
  -1

proc getRemoteSystem(self: RakNetRakPeer, a0: RakAddressOrGuid, a1: bool, a2: bool): ptr RakNetRakPeerRemoteSystemStruct {.impl: "raknetrakpeer_getRemoteSystem".} =
  if a0.rakNetGuid != unassignedGuid:
    return self.getRemoteSystemFromGUID(a0.rakNetGuid, a2)
  self.getRemoteSystemFromSystemAddress(a0.systemAddress, a1, a2)

proc getLastPing(self: RakNetRakPeer, a0: RakAddressOrGuid): int32 {.impl: "raknetrakpeer_getLastPing".} =
  let remoteSystem = self.getRemoteSystem(initAddressOrGuid(a0), false, false)
  if remoteSystem == nil:
    return -1
  if remoteSystem.pingAndClockDifferentialWriteIndex == 0:
    return int32(remoteSystem.pingAndClockDifferential[4].pingTime)
  int32(remoteSystem.pingAndClockDifferential[uint32(remoteSystem.pingAndClockDifferentialWriteIndex) - 1].pingTime)

proc getLowestPing(self: RakNetRakPeer, a0: RakAddressOrGuid): int32 {.impl: "raknetrakpeer_getLowestPing".} =
  let remoteSystem = self.getRemoteSystem(initAddressOrGuid(a0), false, false)
  if remoteSystem == nil:
    return -1
  int32(remoteSystem.lowestPing)

proc setOccasionalPing(self: RakNetRakPeer, a0: bool) {.impl: "raknetrakpeer_setOccasionalPing".} =
  self.occasionalPing = a0

proc getClockDifferential(self: RakNetRakPeer, a0: RakAddressOrGuid): uint64 {.impl: "raknetrakpeer_getClockDifferential".} =
  let remoteSystem = self.getRemoteSystem(initAddressOrGuid(a0), false, false)
  if remoteSystem == nil:
    return 0
  self.getClockDifferentialInt(remoteSystem)

proc getClockDifferentialInt(self: RakNetRakPeer, a0: ptr RakNetRakPeerRemoteSystemStruct): uint64 {.impl: "raknetrakpeer_getClockDifferentialInt".} =
  var clockDifferential = 0'u64
  var lowestPingSoFar = 65535'i32
  for counter in 0 ..< 5:
    if a0.pingAndClockDifferential[counter].pingTime == 65535:
      break
    if int32(a0.pingAndClockDifferential[counter].pingTime) < lowestPingSoFar:
      clockDifferential = a0.pingAndClockDifferential[counter].clockDifferential
      lowestPingSoFar = int32(a0.pingAndClockDifferential[counter].pingTime)
  clockDifferential

proc setOfflinePingResponse(self: RakNetRakPeer, a0: cstring, a1: uint32) {.impl: "raknetrakpeer_setOfflinePingResponse".} =
  self.rakPeerMutexes[1].lock()
  self.offlinePingResponse.reset()
  if a0 != nil and a1 > 0:
    self.offlinePingResponse.write(a0, a1)
  self.rakPeerMutexes[1].unlock()

proc getOfflinePingResponse(self: RakNetRakPeer, a0: ptr pointer, a1: ptr uint32) {.impl: "raknetrakpeer_getOfflinePingResponse".} =
  self.rakPeerMutexes[1].lock()
  a0[] = self.offlinePingResponse.data
  a1[] = self.offlinePingResponse.bytesUsed
  self.rakPeerMutexes[1].unlock()

proc getInternalID(self: RakNetRakPeer, a0: RakSystemAddress, a1: int32): RakSystemAddress {.impl: "raknetrakpeer_getInternalID".} =
  if a0 == unassignedAddress:
    copyMem(addr result, addr self.ipList[a1], sizeof(RakSystemAddress))
    return
  let remoteSystem = self.getRemoteSystemFromSystemAddress(a0, false, true)
  if remoteSystem == nil:
    copyMem(addr result, addr unassignedAddress, sizeof(RakSystemAddress))
    return
  copyMem(addr result, addr remoteSystem.theirInternalSystemAddress[a1], sizeof(RakSystemAddress))

proc getRemoteSystemFromSystemAddress(self: RakNetRakPeer, a0: RakSystemAddress, a1: bool, a2: bool): ptr RakNetRakPeerRemoteSystemStruct {.impl: "raknetrakpeer_getRemoteSystemFromSystemAddress".} =
  if a0 == unassignedAddress:
    return nil
  if a1:
    let index = self.getRemoteSystemIndex(a0)
    if index != 0xffffffff'u32:
      if not a2 or self.remoteSystemList[index].isActive:
        return self.at(index)
  else:
    var deadConnectionIndex = 0xffffffff'u32
    var i = 0'u32
    while i < self.maximumNumberOfPeers:
      if self.remoteSystemList[i].systemAddress == a0:
        if self.remoteSystemList[i].isActive:
          return self.at(i)
        elif deadConnectionIndex == 0xffffffff'u32:
          deadConnectionIndex = i
      inc i
    if deadConnectionIndex != 0xffffffff'u32 and not a2:
      return self.at(deadConnectionIndex)
  nil

proc setInternalID(self: RakNetRakPeer, a0: RakSystemAddress, a1: int32) {.impl: "raknetrakpeer_setInternalID".} =
  self.ipList[a1].assign(a0)

proc getExternalID(self: RakNetRakPeer, a0: RakSystemAddress): RakSystemAddress {.impl: "raknetrakpeer_getExternalID".} =
  var inactiveExternalId: RakSystemAddress
  construct(inactiveExternalId)
  inactiveExternalId.assign(unassignedAddress)
  if a0 == unassignedAddress:
    copyMem(addr result, addr self.firstExternalID, sizeof(RakSystemAddress))
    return
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].systemAddress == a0:
      if self.remoteSystemList[i].isActive:
        copyMem(addr result, addr self.remoteSystemList[i].myExternalSystemAddress, sizeof(RakSystemAddress))
        return
      elif self.remoteSystemList[i].myExternalSystemAddress != unassignedAddress:
        inactiveExternalId.assign(self.remoteSystemList[i].myExternalSystemAddress)
    inc i
  copyMem(addr result, addr inactiveExternalId, sizeof(RakSystemAddress))

proc getMyGUID(self: RakNetRakPeer): RakNetGuid {.impl: "raknetrakpeer_getMyGUID".} =
  self.myGuid

proc resetMyGUID(self: RakNetRakPeer) {.impl: "raknetrakpeer_resetMyGUID".} =
  if not self.isActive():
    self.generateGUID()

proc getMyBoundAddress(self: RakNetRakPeer, a0: int32): RakSystemAddress {.impl: "raknetrakpeer_getMyBoundAddress".} =
  var sockets: DataStructuresList[RakNetRakNetSocket2]
  construct(sockets)
  self.getSockets(sockets)
  if sockets.size > 0:
    result = sockets[uint32(a0)].getBoundAddress()
  else:
    copyMem(addr result, addr unassignedAddress, sizeof(RakSystemAddress))
  destruct(sockets)

proc getGuidFromSystemAddress(self: RakNetRakPeer, a0: RakSystemAddress): RakNetGuid {.impl: "raknetrakpeer_getGuidFromSystemAddress".} =
  if a0 == unassignedAddress:
    return self.myGuid
  if a0.systemIndex != 0xffff'u16 and uint32(a0.systemIndex) < self.maximumNumberOfPeers and
      self.remoteSystemList[a0.systemIndex].systemAddress == a0:
    return self.remoteSystemList[a0.systemIndex].guid
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].systemAddress == a0:
      self.remoteSystemList[i].guid.systemIndex = uint16(i and 0xffff)
      return self.remoteSystemList[i].guid
    inc i
  unassignedGuid

proc getSystemIndexFromGuid(self: RakNetRakPeer, a0: RakNetGuid): uint32 {.impl: "raknetrakpeer_getSystemIndexFromGuid".} =
  if a0 == unassignedGuid:
    return 0xffffffff'u32
  if a0 == self.myGuid:
    return 0xffffffff'u32
  if a0.systemIndex != 0xffff'u16 and uint32(a0.systemIndex) < self.maximumNumberOfPeers and
      self.remoteSystemList[a0.systemIndex].guid == a0:
    return uint32(a0.systemIndex)
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].guid == a0:
      self.remoteSystemList[i].guid.systemIndex = uint16(i and 0xffff)
      return i
    inc i
  0xffffffff'u32

proc getSystemAddressFromGuid(self: RakNetRakPeer, a0: RakNetGuid): RakSystemAddress {.impl: "raknetrakpeer_getSystemAddressFromGuid".} =
  if a0 == unassignedGuid:
    copyMem(addr result, addr unassignedAddress, sizeof(RakSystemAddress))
    return
  if a0 == self.myGuid:
    return self.getInternalID(unassignedAddress, 0)
  if a0.systemIndex != 0xffff'u16 and uint32(a0.systemIndex) < self.maximumNumberOfPeers and
      self.remoteSystemList[a0.systemIndex].guid == a0:
    copyMem(addr result, addr self.remoteSystemList[a0.systemIndex].systemAddress, sizeof(RakSystemAddress))
    return
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].guid == a0:
      self.remoteSystemList[i].guid.systemIndex = uint16(i and 0xffff)
      copyMem(addr result, addr self.remoteSystemList[i].systemAddress, sizeof(RakSystemAddress))
      return
    inc i
  copyMem(addr result, addr unassignedAddress, sizeof(RakSystemAddress))

proc getClientPublicKeyFromSystemAddress(self: RakNetRakPeer, a0: RakSystemAddress, a1: ptr char): bool {.impl: "raknetrakpeer_getClientPublicKeyFromSystemAddress".} =
  false

proc setTimeoutTime(self: RakNetRakPeer, a0: uint32, a1: RakSystemAddress) {.impl: "raknetrakpeer_setTimeoutTime".} =
  if a1 == unassignedAddress:
    self.defaultTimeoutTime = a0
    var i = 0'u32
    while i < self.maximumNumberOfPeers:
      if self.remoteSystemList[i].isActive:
        self.remoteSystemList[i].reliabilityLayer.setTimeoutTime(a0)
      inc i
  else:
    let remoteSystem = self.getRemoteSystemFromSystemAddress(a1, false, true)
    if remoteSystem != nil:
      remoteSystem.reliabilityLayer.setTimeoutTime(a0)

proc getTimeoutTime(self: RakNetRakPeer, a0: RakSystemAddress): uint32 {.impl: "raknetrakpeer_getTimeoutTime".} =
  if a0 == unassignedAddress:
    return self.defaultTimeoutTime
  let remoteSystem = self.getRemoteSystemFromSystemAddress(a0, false, true)
  if remoteSystem != nil:
    discard remoteSystem.reliabilityLayer.getTimeoutTime()
  self.defaultTimeoutTime

proc getMTUSize(self: RakNetRakPeer, a0: RakSystemAddress): int32 {.impl: "raknetrakpeer_getMTUSize".} =
  if a0 != unassignedAddress:
    let rss = self.getRemoteSystemFromSystemAddress(a0, false, true)
    if rss != nil:
      return rss.mtuSize
  self.defaultMTUSize

proc getNumberOfAdapters(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getNumberOfAdapters".} =
  if not self.isActive():
    self.fillAdapterList()
  var i = 0'u32
  while self.adapterList[i].interfaceIndex != -1:
    inc i
  i

proc getLocalAdapter(self: RakNetRakPeer, a0: uint32): ptr RakNetNetworkAdapter {.impl: "raknetrakpeer_getLocalAdapter".} =
  if not self.isActive():
    self.fillAdapterList()
  addr self.adapterList[a0]

proc getNumberOfAddresses(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getNumberOfAddresses".} =
  if not self.isActive():
    self.fillIPList()
  var i = 0'u32
  while self.ipList[i] != unassignedAddress:
    inc i
  i

proc getLocalIP(self: RakNetRakPeer, a0: uint32): cstring {.impl: "raknetrakpeer_getLocalIP".} =
  if not self.isActive():
    self.fillIPList()
  self.ipList[a0].toString(false, cast[ptr char](addr RakNetRakPeer.getLocalIPStr[0]), '|')
  cast[cstring](addr RakNetRakPeer.getLocalIPStr[0])

proc isLocalIP(self: RakNetRakPeer, a0: cstring): bool {.impl: "raknetrakpeer_isLocalIP".} =
  if a0 == nil or a0[0] == '\0':
    return false
  if a0 == cstring("127.0.0.1") or a0 == cstring("localhost"):
    return true
  let num = int32(self.getNumberOfAddresses())
  var i = 0'i32
  while i < num:
    if a0 == self.getLocalIP(uint32(i)):
      return true
    inc i
  false

proc allowConnectionResponseIPMigration(self: RakNetRakPeer, a0: bool) {.impl: "raknetrakpeer_allowConnectionResponseIPMigration".} =
  self.allowConnectionResponseIPMigration = a0

proc advertiseSystem(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: int32, a4: uint32): bool {.impl: "raknetrakpeer_advertiseSystem".} =
  var bs: RakBitStream
  construct(bs)
  bs.writeU8(idAdvertiseSystem)
  bs.writeAlignedBytes(cast[ptr uint8](a2), uint32(a3))
  result = self.sendOutOfBand(a0, a1, cast[cstring](bs.data), bs.bytesUsed, a4)
  destruct(bs)

proc setSplitMessageProgressInterval(self: RakNetRakPeer, a0: int32) {.impl: "raknetrakpeer_setSplitMessageProgressInterval".} =
  self.splitMessageProgressInterval = a0
  var i = 0'u16
  while uint32(i) < self.maximumNumberOfPeers:
    self.remoteSystemList[i].reliabilityLayer.setSplitMessageProgressInterval(self.splitMessageProgressInterval)
    i = i + 1

proc getSplitMessageProgressInterval(self: RakNetRakPeer): int32 {.impl: "raknetrakpeer_getSplitMessageProgressInterval".} =
  self.splitMessageProgressInterval

proc setUnreliableTimeout(self: RakNetRakPeer, a0: uint32) {.impl: "raknetrakpeer_setUnreliableTimeout".} =
  self.unreliableTimeout = a0
  var i = 0'u16
  while uint32(i) < self.maximumNumberOfPeers:
    self.remoteSystemList[i].reliabilityLayer.setUnreliableTimeout(self.unreliableTimeout)
    i = i + 1

proc sendTTL(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: int32, a3: uint32) {.impl: "raknetrakpeer_sendTTL".} =
  var fakeData: array[2, char]
  fakeData[0] = '\0'
  fakeData[1] = '\x01'
  let realIndex = self.getRakNetSocketFromUserConnectionSocketIndex(a3)
  if self.socketList[realIndex].isBerkleySocket():
    var bsp: RakNetRNS2_SendParameters
    construct(bsp.systemAddress)
    bsp.ttl = 0
    bsp.data = addr fakeData[0]
    bsp.length = 2
    discard bsp.systemAddress.fromStringExplicitPort(a0, a1, int32(self.socketList[realIndex].getBoundAddress().getIPVersion()))
    bsp.systemAddress.fixForIPVersion(self.socketList[realIndex].getBoundAddress())
    bsp.ttl = a2
    self.directSocketSend(bsp.data, uint32(bsp.length) shl 3, bsp.systemAddress)
    discard self.socketList[realIndex].send(addr bsp, rakPeerFile, 0xb3c)

proc attachPlugin(self: RakNetRakPeer, a0: RakNetPluginInterface2) {.impl: "raknetrakpeer_attachPlugin".} =
  let isNotThreadsafe = a0.usesReliabilityLayer()
  if isNotThreadsafe:
    if self.pluginListNTS.getIndexOf(a0) == 0xffffffff'u32:
      a0.setRakPeerInterface(self)
      a0.onAttach()
      self.pluginListNTS.insert(a0, rakPeerFile, 0)
  else:
    if self.pluginListTS.getIndexOf(a0) == 0xffffffff'u32:
      a0.setRakPeerInterface(self)
      a0.onAttach()
      self.pluginListTS.insert(a0, rakPeerFile, 0)

proc detachPlugin(self: RakNetRakPeer, a0: RakNetPluginInterface2) {.impl: "raknetrakpeer_detachPlugin".} =
  if a0 == nil:
    return
  let isNotThreadsafe = a0.usesReliabilityLayer()
  if isNotThreadsafe:
    let index = self.pluginListNTS.getIndexOf(a0)
    if index != 0xffffffff'u32:
      self.pluginListNTS[index] = self.pluginListNTS[self.pluginListNTS.size - 1]
      self.pluginListNTS.removeFromEnd(1)
  else:
    let index = self.pluginListTS.getIndexOf(a0)
    if index != 0xffffffff'u32:
      self.pluginListTS[index] = self.pluginListTS[self.pluginListTS.size - 1]
      self.pluginListTS.removeFromEnd(1)
  a0.onDetach()
  a0.setRakPeerInterface(nil)

proc pushBackPacket(self: RakNetRakPeer, a0: ptr RakPacket, a1: bool) {.impl: "raknetrakpeer_pushBackPacket".} =
  if a0 == nil:
    return
  var i = 0'u32
  while i < self.pluginListTS.size:
    self.pluginListTS[i].onPushBackPacket(cast[cstring](a0.data), a0.bitSize, a0.systemAddress)
    inc i
  i = 0
  while i < self.pluginListNTS.size:
    self.pluginListNTS[i].onPushBackPacket(cast[cstring](a0.data), a0.bitSize, a0.systemAddress)
    inc i
  self.packetReturnMutex.lock()
  if a1:
    self.packetReturnQueue.pushAtHead(a0, 0, rakPeerFile, 0xb96)
  else:
    self.packetReturnQueue.push(a0, rakPeerFile, 0xb98)
  self.packetReturnMutex.unlock()

proc allocateBufferedCommand(self: RakNetRakPeer, line: uint32): ptr Bcs =
  self.bufferedCommands.memoryPoolMutex.lock()
  result = self.bufferedCommands.memoryPool.allocate(rakPeerFile, line)
  self.bufferedCommands.memoryPoolMutex.unlock()
  construct(result.systemIdentifier.rakNetGuid)
  construct(result.systemIdentifier.systemAddress)

proc changeSystemAddress(self: RakNetRakPeer, a0: RakNetGuid, a1: RakSystemAddress) {.impl: "raknetrakpeer_changeSystemAddress".} =
  let bcs = self.allocateBufferedCommand(0xba1)
  bcs.data = nil
  bcs.systemIdentifier.systemAddress.assign(a1)
  bcs.systemIdentifier.rakNetGuid = a0
  bcs.command = bcsChangeSystemAddress
  self.bufferedCommands.push(bcs)

proc allocatePacket(self: RakNetRakPeer, a0: uint32): ptr RakPacket {.impl: "raknetrakpeer_allocatePacket".} =
  self.allocPacket(a0, rakPeerFile, 0xbab)

proc deallocateSocketQueryOutput(self: RakNetRakPeer, sqo: ptr RakNetRakPeerSocketQueryOutput, line: uint32) =
  destruct(sqo.sockets)
  self.socketQueryOutput.memoryPoolMutex.lock()
  self.socketQueryOutput.memoryPool.release(sqo, rakPeerFile, line)
  self.socketQueryOutput.memoryPoolMutex.unlock()

proc getSocket(self: RakNetRakPeer, a0: RakSystemAddress): RakNetRakNetSocket2 {.impl: "raknetrakpeer_getSocket".} =
  let bcs = self.allocateBufferedCommand(0xbb2)
  bcs.command = bcsGetSocket
  bcs.systemIdentifier.rakNetGuid = unassignedGuid
  bcs.systemIdentifier.systemAddress.assign(a0)
  bcs.data = nil
  self.bufferedCommands.push(bcs)
  let stopWaiting = timeMS32() + 1000
  var output: DataStructuresList[RakNetRakNetSocket2]
  construct(output)
  while timeMS32() < stopWaiting:
    if not self.isMainLoopThreadActive:
      destruct(output)
      return nil
    RakNet.rakSleep(0)
    let sqo = self.socketQueryOutput.pop()
    if sqo != nil:
      output.assign(sqo.sockets)
      sqo.sockets.clear(false, rakPeerFile, 0)
      self.deallocateSocketQueryOutput(sqo, 0xbc8)
      if output.size != 0:
        result = output[0]
        destruct(output)
        return
      break
  destruct(output)
  nil

proc getSockets(self: RakNetRakPeer, a0: var DataStructuresList[RakNetRakNetSocket2]) {.impl: "raknetrakpeer_getSockets".} =
  a0.clear(false, rakPeerFile, 0)
  let bcs = self.allocateBufferedCommand(0xbd8)
  bcs.command = bcsGetSocket
  bcs.systemIdentifier.rakNetGuid = unassignedGuid
  bcs.systemIdentifier.systemAddress.assign(unassignedAddress)
  bcs.data = nil
  self.bufferedCommands.push(bcs)
  while true:
    if not self.isMainLoopThreadActive:
      return
    RakNet.rakSleep(0)
    let sqo = self.socketQueryOutput.pop()
    if sqo != nil:
      a0.assign(sqo.sockets)
      sqo.sockets.clear(false, rakPeerFile, 0)
      self.deallocateSocketQueryOutput(sqo, 0xbed)
      return

proc releaseSockets(self: RakNetRakPeer, a0: var DataStructuresList[RakNetRakNetSocket2]) {.impl: "raknetrakpeer_releaseSockets".} =
  a0.clear(false, rakPeerFile, 0)

proc applyNetworkSimulator(self: RakNetRakPeer, a0: float32, a1: uint16, a2: uint16) {.impl: "raknetrakpeer_applyNetworkSimulator".} =
  discard

proc setPerConnectionOutgoingBandwidthLimit(self: RakNetRakPeer, a0: uint32) {.impl: "raknetrakpeer_setPerConnectionOutgoingBandwidthLimit".} =
  self.maxOutgoingBPS = a0

proc isNetworkSimulatorActive(self: RakNetRakPeer): bool {.impl: "raknetrakpeer_isNetworkSimulatorActive".} =
  false

proc writeOutOfBandHeader(self: RakNetRakPeer, a0: ptr RakBitStream) {.impl: "raknetrakpeer_writeOutOfBandHeader".} =
  a0[].writeU8(idOutOfBandInternal)
  a0[].writeU64(self.myGuid.g)
  a0[].writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)

proc setUserUpdateThread(self: RakNetRakPeer, a0: proc (a0: RakNetRakPeerInterface, a1: pointer) {.nimcall, raises: [].}, a1: pointer) {.impl: "raknetrakpeer_setUserUpdateThread".} =
  self.userUpdateThreadPtr = a0
  self.userUpdateThreadData = a1

proc setIncomingDatagramEventHandler(self: RakNetRakPeer, a0: proc (a0: ptr RakNetRNS2RecvStruct): bool {.nimcall, raises: [].}) {.impl: "raknetrakpeer_setIncomingDatagramEventHandler".} =
  self.incomingDatagramEventHandler = a0

proc sendOutOfBand(self: RakNetRakPeer, a0: cstring, a1: uint16, a2: cstring, a3: uint32, a4: uint32): bool {.impl: "raknetrakpeer_sendOutOfBand".} =
  if not self.isActive():
    return false
  if a0 == nil or a0[0] == '\0':
    return false
  var bitStream: RakBitStream
  construct(bitStream)
  self.writeOutOfBandHeader(addr bitStream)
  if a3 > 0:
    bitStream.write(a2, a3)
  let realIndex = self.getRakNetSocketFromUserConnectionSocketIndex(a4)
  var bsp: RakNetRNS2_SendParameters
  construct(bsp.systemAddress)
  bsp.ttl = 0
  bsp.data = cast[ptr char](bitStream.data)
  bsp.length = int32(bitStream.bytesUsed)
  discard bsp.systemAddress.fromStringExplicitPort(a0, a1, int32(self.socketList[realIndex].getBoundAddress().getIPVersion()))
  bsp.systemAddress.fixForIPVersion(self.socketList[realIndex].getBoundAddress())
  self.directSocketSend(bsp.data, uint32(bsp.length) shl 3, bsp.systemAddress)
  discard self.socketList[realIndex].send(addr bsp, rakPeerFile, 0xc64)
  destruct(bitStream)
  true

proc statisticsAdd(dst: ptr RakNetStatistics, src: ptr RakNetStatistics) =
  for j in 0 ..< 4:
    dst.messageInSendBuffer[j] = dst.messageInSendBuffer[j] + src.messageInSendBuffer[j]
    dst.bytesInSendBuffer[j] = dst.bytesInSendBuffer[j] + src.bytesInSendBuffer[j]
  for j in 0 ..< 7:
    dst.valueOverLastSecond[j] = dst.valueOverLastSecond[j] + src.valueOverLastSecond[j]
    dst.runningTotal[j] = dst.runningTotal[j] + src.runningTotal[j]

proc getStatistics(self: RakNetRakPeer, a0: RakSystemAddress, a1: ptr RakNetStatistics): ptr RakNetStatistics {.impl: "raknetrakpeer_getStatistics".} =
  var systemStats = a1
  if systemStats == nil:
    systemStats = addr RakNetRakPeer.staticStatistics
  if a0 == unassignedAddress:
    var firstWrite = false
    var rnsTemp: RakNetStatistics
    var i = 0'u16
    while uint32(i) < self.maximumNumberOfPeers:
      if self.remoteSystemList[i].isActive:
        drop self.remoteSystemList[i].reliabilityLayer.getStatistics(addr rnsTemp)
        if not firstWrite:
          systemStats[] = rnsTemp
          firstWrite = true
        else:
          statisticsAdd(systemStats, addr rnsTemp)
      i = i + 1
    return systemStats
  let rss = self.getRemoteSystemFromSystemAddress(a0, false, false)
  if rss != nil and not self.endThreads:
    drop rss.reliabilityLayer.getStatistics(systemStats)
    return systemStats
  nil

proc getStatisticsList(self: RakNetRakPeer, a0: var DataStructuresList[RakSystemAddress], a1: var DataStructuresList[RakNetGuid], a2: var DataStructuresList[RakNetStatistics]) {.impl: "raknetrakpeer_getStatisticsList".} =
  a0.clear(false, rakPeerFile, 0)
  a1.clear(false, rakPeerFile, 0)
  a2.clear(false, rakPeerFile, 0)
  if self.remoteSystemList == nil or self.endThreads:
    return
  var i = 0'u32
  while i < self.activeSystemListSize:
    if self.activeSystemList[i].isActive and self.activeSystemList[i].connectMode == ConnectMode.CONNECTED:
      a0.insert(self.activeSystemList[i].systemAddress, rakPeerFile, 0xca6)
      a1.insert(self.activeSystemList[i].guid, rakPeerFile, 0xca7)
      var rns: RakNetStatistics
      drop self.activeSystemList[i].reliabilityLayer.getStatistics(addr rns)
      a2.insert(rns, rakPeerFile, 0)
    inc i

proc getStatistics(self: RakNetRakPeer, a0: uint32, a1: ptr RakNetStatistics): bool {.impl: "raknetrakpeer_getStatisticsV2".} =
  if a0 < self.maximumNumberOfPeers and self.remoteSystemList[a0].isActive:
    drop self.remoteSystemList[a0].reliabilityLayer.getStatistics(a1)
    return true
  false

proc getReceiveBufferSize(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getReceiveBufferSize".} =
  self.packetReturnMutex.lock()
  result = self.packetReturnQueue.size
  self.packetReturnMutex.unlock()

proc getRemoteSystemIndex(self: RakNetRakPeer, a0: RakSystemAddress): uint32 {.impl: "raknetrakpeer_getRemoteSystemIndex".} =
  let hashIndex = self.remoteSystemLookupHashIndex(a0)
  var cur = self.remoteSystemLookup[hashIndex]
  while cur != nil:
    if self.remoteSystemList[cur.index].systemAddress == a0:
      return cur.index
    cur = cur.next
  0xffffffff'u32

proc validateRemoteSystemLookup(self: RakNetRakPeer) {.impl: "raknetrakpeer_validateRemoteSystemLookup".} =
  discard

proc getRemoteSystemFromGUID(self: RakNetRakPeer, a0: RakNetGuid, a1: bool): ptr RakNetRakPeerRemoteSystemStruct {.impl: "raknetrakpeer_getRemoteSystemFromGUID".} =
  if a0 == unassignedGuid:
    return nil
  var i = 0'u32
  while i < self.maximumNumberOfPeers:
    if self.remoteSystemList[i].guid == a0 and (not a1 or self.remoteSystemList[i].isActive):
      return self.at(i)
    inc i
  nil

proc parseConnectionRequestPacket(self: RakNetRakPeer, a0: ptr RakNetRakPeerRemoteSystemStruct, a1: RakSystemAddress, a2: cstring, a3: int32) {.impl: "raknetrakpeer_parseConnectionRequestPacket".} =
  var bs: RakBitStream
  construct(bs, cast[ptr uint8](a2), uint32(a3), false)
  bs.ignoreBytes(1)
  var guid: RakNetGuid
  construct(guid)
  discard bs.readU64(guid.g)
  var incomingTimestamp: uint64
  discard bs.readU64(incomingTimestamp)
  var doSecurity: uint8
  discard bs.readU8(doSecurity)
  let readBytes = (bs.readOffset + 7) shr 3
  let password = cast[pointer](cast[uint](bs.data) + uint(readBytes))
  let passwordLength = uint32(a3) - readBytes
  if uint32(self.incomingPasswordLength) != passwordLength or
      not equalMem(password, addr self.incomingPassword[0], int(passwordLength)):
    var bitStream: RakBitStream
    construct(bitStream)
    bitStream.writeU8(idInvalidPassword)
    bitStream.writeU64(self.getGuidFromSystemAddress(unassignedAddress).g)

    discard self.sendImmediate(cast[ptr char](bitStream.data), bitStream.bytesUsed, immediatePriority, reliable, '\0', initAddressOrGuid(a1), false, false, RakNet.getTimeUS(), 0)
    a0.connectMode = ConnectMode.DISCONNECT_ASAP_SILENTLY
    destruct(bitStream)
    destruct(bs)
    return
  a0.connectMode = ConnectMode.HANDLING_CONNECTION_REQUEST
  self.onConnectionRequest(a0, incomingTimestamp)
  destruct(bs)

proc sendImmediate(self: RakNetRakPeer, a0: ptr char, a1: uint32, a2: PacketPriority, a3: PacketReliability, a4: char, a5: RakAddressOrGuid, a6: bool, a7: bool, a8: uint64, a9: uint32): bool {.impl: "raknetrakpeer_sendImmediate".} =
  var remoteSystemIndex: uint32
  if a5.systemAddress != unassignedAddress:
    remoteSystemIndex = self.getIndexFromSystemAddress(a5.systemAddress, true)
  elif a5.rakNetGuid != unassignedGuid:
    remoteSystemIndex = self.getSystemIndexFromGuid(a5.rakNetGuid)
  else:
    remoteSystemIndex = 0xffffffff'u32
  var sendList: seq[uint32]
  if not a6:
    if remoteSystemIndex == 0xffffffff'u32:
      return false
    let rs = self.at(remoteSystemIndex)
    if rs.isActive and rs.connectMode != ConnectMode.DISCONNECT_ASAP and rs.connectMode != ConnectMode.DISCONNECT_ASAP_SILENTLY and
        rs.connectMode != ConnectMode.DISCONNECT_ON_NO_ACK:
      sendList.add(remoteSystemIndex)
  else:
    var idx = 0'u32
    while idx < self.maximumNumberOfPeers:
      if remoteSystemIndex != 0xffffffff'u32 and idx == remoteSystemIndex:
        inc idx
        continue
      if self.remoteSystemList[idx].isActive and self.remoteSystemList[idx].systemAddress != unassignedAddress:
        sendList.add(idx)
      inc idx
  if sendList.len == 0:
    return false
  var callerDataAllocationUsed = false
  let rel = int32(a3)
  for sendListIndex in 0 ..< sendList.len:
    let useData = a7 and not callerDataAllocationUsed and sendListIndex + 1 == sendList.len
    let rs = self.at(sendList[sendListIndex])
    discard rs.reliabilityLayer.send(a0, a1, a2, a3, uint8(a4), not useData, rs.mtuSize, a8, a9)
    if useData:
      callerDataAllocationUsed = true
    if rel == 2 or rel == 3 or rel == 4 or rel == 6 or rel == 7:
      rs.lastReliableSend = uint64(uint32(a8 div 1000))
  callerDataAllocationUsed

proc onConnectionRequest(self: RakNetRakPeer, a0: ptr RakNetRakPeerRemoteSystemStruct, a1: uint64) {.impl: "raknetrakpeer_onConnectionRequest".} =
  var bitStream: RakBitStream
  construct(bitStream)
  bitStream.writeU8(idConnectionRequestAccepted)
  bitStream.write(a0.systemAddress)
  let systemIndex = cast[uint16](self.getIndexFromSystemAddress(a0.systemAddress, true))
  bitStream.writeU16(systemIndex)
  for i in 0 ..< maximumNumberOfInternalIds:
    bitStream.write(self.ipList[i])
  bitStream.writeU64(a1)
  bitStream.writeU64(RakNet.getTime())
  discard self.sendImmediate(cast[ptr char](bitStream.data), bitStream.numberOfBitsUsed, immediatePriority, reliableOrdered, '\0', initAddressOrGuid(a0.systemAddress), false, false, RakNet.getTimeUS(), 0)
  destruct(bitStream)

proc getNumberOfRemoteInitiatedConnections(self: RakNetRakPeer): uint32 {.impl: "raknetrakpeer_getNumberOfRemoteInitiatedConnections".} =
  if self.remoteSystemList == nil or self.endThreads:
    return 0
  var numberOfIncomingConnections = 0'u32
  var i = 0'u32
  while i < self.activeSystemListSize:
    let rs = self.activeSystemList[i]
    if rs.isActive and rs.connectMode == ConnectMode.CONNECTED and not rs.weInitiatedTheConnection:
      inc numberOfIncomingConnections
    inc i
  numberOfIncomingConnections

proc assignSystemAddressToRemoteSystemList(self: RakNetRakPeer, a0: RakSystemAddress, a1: RakNetRakPeerRemoteSystemStructConnectMode, a2: RakNetRakNetSocket2, a3: ptr bool, a4: RakSystemAddress, a5: int32, a6: RakNetGuid, a7: bool): ptr RakNetRakPeerRemoteSystemStruct {.impl: "raknetrakpeer_assignSystemAddressToRemoteSystemList".} =
  let time = timeMS32()
  if self.limitConnectionFrequencyFromTheSameIP:
    if not self.isLoopbackAddress(initAddressOrGuid(a0), false):
      var i = 0'u32
      while i < self.maximumNumberOfPeers:
        let rs = self.at(i)
        if rs.isActive and rs.systemAddress.equalsExcludingPort(a0) and uint64(time) >= rs.connectionTime and
            uint64(time) - rs.connectionTime < 100:
          a3[] = true
          return nil
        inc i
  var bindingAddress = a4
  bindingAddress.copyPort(a2.getBoundAddress())
  a3[] = false
  var assignedIndex = 0'u32
  while assignedIndex < self.maximumNumberOfPeers:
    if not self.remoteSystemList[assignedIndex].isActive:
      let remoteSystem = self.at(assignedIndex)
      self.referenceRemoteSystem(a0, assignedIndex)
      remoteSystem.mtuSize = self.defaultMTUSize
      remoteSystem.guid = a6
      remoteSystem.isActive = true
      if a5 > remoteSystem.mtuSize:
        remoteSystem.mtuSize = a5
      remoteSystem.reliabilityLayer.reset(true, remoteSystem.mtuSize, a7)
      remoteSystem.reliabilityLayer.setSplitMessageProgressInterval(self.splitMessageProgressInterval)
      remoteSystem.reliabilityLayer.setUnreliableTimeout(self.unreliableTimeout)
      remoteSystem.reliabilityLayer.setTimeoutTime(self.defaultTimeoutTime)
      self.addToActiveSystemList(assignedIndex)
      if a2.getBoundAddress() == bindingAddress:
        remoteSystem.rakNetSocket = a2
      else:
        var str: array[256, char]
        bindingAddress.toString(true, addr str[0], '|')

        var ipListIndex = 0
        while ipListIndex < maximumNumberOfInternalIds:
          if self.ipList[ipListIndex] == unassignedAddress:
            break
          if bindingAddress.equalsExcludingPort(self.ipList[ipListIndex]):
            break
          inc ipListIndex
        remoteSystem.rakNetSocket = a2
      for j in 0 ..< 5:
        remoteSystem.pingAndClockDifferential[j].pingTime = 65535
        remoteSystem.pingAndClockDifferential[j].clockDifferential = 0
      remoteSystem.connectMode = a1
      remoteSystem.pingAndClockDifferentialWriteIndex = 0
      remoteSystem.lowestPing = 65535
      remoteSystem.nextPingTime = 0
      remoteSystem.weInitiatedTheConnection = false
      remoteSystem.connectionTime = uint64(time)
      remoteSystem.myExternalSystemAddress.assign(unassignedAddress)
      remoteSystem.lastReliableSend = uint64(time)
      return remoteSystem
    inc assignedIndex
  nil

proc referenceRemoteSystem(self: RakNetRakPeer, a0: RakSystemAddress, a1: uint32) {.impl: "raknetrakpeer_referenceRemoteSystem".} =
  var oldAddress: RakSystemAddress
  copyMem(addr oldAddress, addr self.remoteSystemList[a1].systemAddress, sizeof(RakSystemAddress))
  if oldAddress != unassignedAddress:
    if self.getRemoteSystem(oldAddress) == self.at(a1):
      self.dereferenceRemoteSystem(oldAddress)
  self.dereferenceRemoteSystem(a0)
  self.remoteSystemList[a1].systemAddress.assign(a0)
  let hashIndex = self.remoteSystemLookupHashIndex(a0)
  var rsi = self.remoteSystemIndexPool.allocate(rakPeerFile, 0xf8a)
  if self.remoteSystemLookup[hashIndex] == nil:
    rsi.next = nil
    rsi.index = a1
    self.remoteSystemLookup[hashIndex] = rsi
  else:
    var cur = self.remoteSystemLookup[hashIndex]
    while cur.next != nil:
      cur = cur.next
    rsi = self.remoteSystemIndexPool.allocate(rakPeerFile, 0xf99)
    rsi.next = nil
    rsi.index = a1
    cur.next = rsi

proc addToActiveSystemList(self: RakNetRakPeer, a0: uint32) {.impl: "raknetrakpeer_addToActiveSystemList".} =
  self.activeSystemList[self.activeSystemListSize] = self.at(a0)
  inc self.activeSystemListSize

proc getBestClockDifferential(self: RakNetRakPeer, a0: RakSystemAddress): uint64 {.impl: "raknetrakpeer_getBestClockDifferential".} =
  let remoteSystem = self.getRemoteSystemFromSystemAddress(a0, true, true)
  if remoteSystem == nil:
    return 0
  self.getClockDifferentialInt(remoteSystem)

proc remoteSystemLookupHashIndex(self: RakNetRakPeer, a0: RakSystemAddress): uint32 {.impl: "raknetrakpeer_remoteSystemLookupHashIndex".} =
  RakSystemAddress.toInteger(a0) mod (self.maximumNumberOfPeers * remoteSystemLookupHashMultiple)

proc getRemoteSystem(self: RakNetRakPeer, a0: RakSystemAddress): ptr RakNetRakPeerRemoteSystemStruct {.impl: "raknetrakpeer_getRemoteSystemV2".} =
  let remoteSystemIndex = self.getRemoteSystemIndex(a0)
  if remoteSystemIndex == 0xffffffff'u32:
    return nil
  self.at(remoteSystemIndex)

proc dereferenceRemoteSystem(self: RakNetRakPeer, a0: RakSystemAddress) {.impl: "raknetrakpeer_dereferenceRemoteSystem".} =
  let hashIndex = self.remoteSystemLookupHashIndex(a0)
  var cur = self.remoteSystemLookup[hashIndex]
  var last: ptr RakNetRemoteSystemIndex = nil
  while cur != nil:
    if self.remoteSystemList[cur.index].systemAddress == a0:
      if last == nil:
        self.remoteSystemLookup[hashIndex] = cur.next
      else:
        last.next = cur.next
      self.remoteSystemIndexPool.release(cur, rakPeerFile, 0xfbf)
      break
    last = cur
    cur = cur.next

proc removeFromActiveSystemList(self: RakNetRakPeer, a0: RakSystemAddress) {.impl: "raknetrakpeer_removeFromActiveSystemList".} =
  var i = 0'u32
  while i < self.activeSystemListSize:
    if self.activeSystemList[i].systemAddress == a0:
      self.activeSystemList[i] = self.activeSystemList[self.activeSystemListSize - 1]
      dec self.activeSystemListSize
      return
    inc i

proc allowIncomingConnections(self: RakNetRakPeer): bool {.impl: "raknetrakpeer_allowIncomingConnections".} =
  self.getNumberOfRemoteInitiatedConnections() < self.getMaximumIncomingConnections()

proc deallocRNS2RecvStruct(self: RakNetRakPeer, a0: ptr RakNetRNS2RecvStruct, a1: cstring, a2: uint32) {.impl: "raknetrakpeer_deallocRNS2RecvStruct".} =
  self.bufferedPacketsFreePoolMutex.lock()
  self.bufferedPacketsFreePool.push(a0, a1, a2)
  self.bufferedPacketsFreePoolMutex.unlock()

proc allocRNS2RecvStruct(self: RakNetRakPeer, a0: cstring, a1: uint32): ptr RakNetRNS2RecvStruct {.impl: "raknetrakpeer_allocRNS2RecvStruct".} =
  self.bufferedPacketsFreePoolMutex.lock()
  if self.bufferedPacketsFreePool.size > 0:
    result = self.bufferedPacketsFreePool.pop()
    self.bufferedPacketsFreePoolMutex.unlock()
  else:
    self.bufferedPacketsFreePoolMutex.unlock()
    result = createShared(RakNetRNS2RecvStruct)
    construct(result.systemAddress)

proc setupBufferedPackets(self: RakNetRakPeer) {.impl: "raknetrakpeer_setupBufferedPackets".} =
  discard

proc pushBufferedPacket(self: RakNetRakPeer, a0: ptr RakNetRNS2RecvStruct) {.impl: "raknetrakpeer_pushBufferedPacket".} =
  self.bufferedPacketsQueueMutex.lock()
  self.bufferedPacketsQueue.push(a0, rakPeerFile, 0x1075)
  self.bufferedPacketsQueueMutex.unlock()

proc popBufferedPacket(self: RakNetRakPeer): ptr RakNetRNS2RecvStruct {.impl: "raknetrakpeer_popBufferedPacket".} =
  self.bufferedPacketsQueueMutex.lock()
  if self.bufferedPacketsQueue.size > 0:
    result = self.bufferedPacketsQueue.pop()
    self.bufferedPacketsQueueMutex.unlock()
    return
  self.bufferedPacketsQueueMutex.unlock()
  nil

proc onConnectedPong(self: RakNetRakPeer, a0: uint64, a1: uint64, a2: ptr RakNetRakPeerRemoteSystemStruct) {.impl: "raknetrakpeer_onConnectedPong".} =
  let time = RakNet.getTime()
  var ping: uint64
  if time > a0:
    ping = time - a0
  else:
    ping = 0
  let writeIndex = uint32(a2.pingAndClockDifferentialWriteIndex and 0xffffffff'u64)
  a2.pingAndClockDifferential[writeIndex].pingTime = uint16(ping and 0xffff)
  a2.pingAndClockDifferential[writeIndex].clockDifferential = a1 - (time shr 1) - (a0 shr 1)
  if a2.lowestPing == 0xffff'u16 or int32(a2.lowestPing) > cast[int32](uint32(ping and 0xffffffff'u64)):
    a2.lowestPing = uint16(ping and 0xffff)
  inc a2.pingAndClockDifferentialWriteIndex
  if a2.pingAndClockDifferentialWriteIndex == 5:
    a2.pingAndClockDifferentialWriteIndex = 0

proc readBool(bs: var RakBitStream, v: var bool): bool =
  if bs.readOffset + 1 > bs.numberOfBitsUsed:
    return false
  v = (bs.data[bs.readOffset shr 3] and (0x80'u8 shr (bs.readOffset and 7))) != 0
  inc bs.readOffset
  true

proc readAddress(bs: var RakBitStream, v: var RakSystemAddress): bool =
  var ipVersion: uint8
  discard bs.readU8(ipVersion)
  if ipVersion == 4:
    cast[ptr uint16](addr v.address[0])[] = 2
    var binaryAddress: uint32
    discard bs.readBits(cast[ptr uint8](addr binaryAddress), 32, true)
    cast[ptr uint32](addr v.address[4])[] = not binaryAddress
    result = bs.readBits(addr v.address[2], 16, true)
  else:
    result = bs.readBits(addr v.address[0], 0xe0, true)
  v.debugPort = (uint16(v.address[2]) shl 8) or uint16(v.address[3])

proc directSocketReceive(rakPeer: RakNetRakPeer, data: cstring, length: int32, systemAddress: RakSystemAddress) =
  var i = 0'u32
  while i < rakPeer.pluginListNTS.size:
    rakPeer.pluginListNTS[i].onDirectSocketReceive(data, uint32(length) * 8, systemAddress)
    inc i

proc sendOffline(rakPeer: RakNetRakPeer, rakNetSocket: RakNetRakNetSocket2, bs: var RakBitStream, pluginLength: uint32, pluginAddress: RakSystemAddress, systemAddress: RakSystemAddress, line: uint32) =
  rakPeer.directSocketSend(bs.data, pluginLength, pluginAddress)
  var bsp: RakNetRNS2_SendParameters
  construct(bsp.systemAddress)
  bsp.ttl = 0
  bsp.data = cast[ptr char](bs.data)
  bsp.length = int32(bs.bytesUsed)
  bsp.systemAddress.assign(systemAddress)
  discard rakNetSocket.send(addr bsp, rakPeerFile, line)

proc produceWithIndex(rakPeer: RakNetRakPeer, packet: ptr RakPacket, systemAddress: RakSystemAddress) =
  packet.systemAddress.systemIndex = cast[uint16](rakPeer.getIndexFromSystemAddress(systemAddress, true))
  packet.guid.systemIndex = packet.systemAddress.systemIndex
  rakPeer.addPacketToProducer(packet, 0x11e7)

proc removeRequestedConnection(rakPeer: RakNetRakPeer, systemAddress: RakSystemAddress) =
  rakPeer.requestedConnectionQueueMutex.lock()
  var k = 0'u32
  while k < rakPeer.requestedConnectionQueue.size:
    if rakPeer.requestedConnectionQueue[k].systemAddress == systemAddress:
      rakPeer.requestedConnectionQueue.removeAtIndex(k)
      break
    inc k
  rakPeer.requestedConnectionQueueMutex.unlock()

proc processOfflineNetworkPacket(T: typedesc[RakNet], a0: RakSystemAddress, a1: cstring, a2: int32, a3: RakNetRakPeer, a4: RakNetRakNetSocket2, a5: ptr bool, a6: uint64): bool {.impl: "raknetrakpeer_processOfflineNetworkPacket".} =
  let systemAddress = a0
  let data = cast[ptr UncheckedArray[uint8]](a1)
  let length = a2
  let rakPeer = a3
  let rakNetSocket = a4
  var str1: array[64, char]
  systemAddress.toString(false, addr str1[0], '|')
  if rakPeer.isBanned(cast[cstring](addr str1[0])):
    directSocketReceive(rakPeer, a1, length, systemAddress)
    var bs: RakBitStream
    construct(bs)
    bs.writeU8(idConnectionBanned)
    bs.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
    bs.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
    sendOffline(rakPeer, rakNetSocket, bs, bs.numberOfBitsUsed, systemAddress, systemAddress, 0x1256)
    destruct(bs)
    return true
  if length <= 2:
    a5[] = true
  else:
    let id = data[0]
    let ulen = uint32(length)
    var magic: ptr UncheckedArray[uint8] = nil
    if (id == idUnconnectedPing or id == idUnconnectedPingOpenConnections) and ulen >= 25:
      magic = cast[ptr UncheckedArray[uint8]](addr data[9])
    elif id == idUnconnectedPong and ulen >= 29:
      magic = cast[ptr UncheckedArray[uint8]](addr data[17])
    elif id == idOutOfBandInternal and ulen >= 25:
      magic = cast[ptr UncheckedArray[uint8]](addr data[9])
    elif (id == idOpenConnectionReply1 or id == idOpenConnectionReply2 or id == idOpenConnectionRequest1 or
        id == idOpenConnectionRequest2 or id == idConnectionAttemptFailed or id == idNoFreeIncomingConnections or
        id == idConnectionBanned or id == idAlreadyConnected or id == idIpRecentlyConnected) and ulen >= 25:
      magic = cast[ptr UncheckedArray[uint8]](addr data[1])
    elif id == idIncompatibleProtocolVersion and ulen == 26:
      magic = cast[ptr UncheckedArray[uint8]](addr data[2])
    elif id == idPongAddressInfo and ulen >= 17:
      magic = cast[ptr UncheckedArray[uint8]](addr data[1])
    elif (id == idNatTraversalPing or id == idNatTraversalPong) and ulen >= 17:
      magic = cast[ptr UncheckedArray[uint8]](addr data[1])
    elif id == idRequestWebsocketConnection and ulen >= 62:
      magic = cast[ptr UncheckedArray[uint8]](addr data[1])
    elif id == idAckFailedWebsocketRequest and ulen >= 17:
      magic = cast[ptr UncheckedArray[uint8]](addr data[1])
    if magic == nil:
      a5[] = false
    else:
      a5[] = equalMem(magic, unsafeAddr offlineMessageDataId[0], 16)
  if not a5[]:
    return false
  directSocketReceive(rakPeer, a1, length, systemAddress)
  let id = data[0]
  if (id == idUnconnectedPingOpenConnections or id == idUnconnectedPing) and uint32(length) >= 25:
    if id == idUnconnectedPing or rakPeer.allowIncomingConnections():
      var inBitStream: RakBitStream
      construct(inBitStream, cast[ptr uint8](a1), uint32(length), false)
      inBitStream.ignoreBits(8)
      var sendPingTime: uint64
      discard inBitStream.readU64(sendPingTime)
      inBitStream.ignoreBytes(16)
      var remoteGuid = unassignedGuid
      discard inBitStream.readU64(remoteGuid.g)
      var outBitStream: RakBitStream
      construct(outBitStream)
      outBitStream.writeU8(idUnconnectedPong)
      outBitStream.writeU64(sendPingTime)
      outBitStream.writeU64(rakPeer.myGuid.g)
      outBitStream.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
      rakPeer.rakPeerMutexes[1].lock()
      outBitStream.write(cast[cstring](rakPeer.offlinePingResponse.data), rakPeer.offlinePingResponse.bytesUsed)
      rakPeer.rakPeerMutexes[1].unlock()

      sendOffline(rakPeer, rakNetSocket, outBitStream, outBitStream.bytesUsed, systemAddress, systemAddress, 0x12d1)
      let packet = rakPeer.allocPacket(1, rakPeerFile, 0x12d5)
      packet.data[0] = data[0]
      packet.systemAddress.assign(systemAddress)
      packet.guid = remoteGuid
      produceWithIndex(rakPeer, packet, systemAddress)
      destruct(outBitStream)
      destruct(inBitStream)
  elif id == idUnconnectedPong and uint32(length) >= 33 and uint32(length) < 33 + 400:
    let packet = rakPeer.allocPacket(uint32(length) - 28, rakPeerFile, 0x12e1)
    var bsIn: RakBitStream
    construct(bsIn, cast[ptr uint8](a1), uint32(length), false)
    bsIn.ignoreBytes(1)
    var ping: uint64
    discard bsIn.readU64(ping)
    discard bsIn.readU64(packet.guid.g)
    var bsOut: RakBitStream
    construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
    bsOut.resetWritePointer()
    bsOut.writeU8(idUnconnectedPong)
    bsOut.writeU32(uint32(ping and 0xffffffff'u64))
    bsOut.writeAlignedBytes(addr data[33], uint32(length) - 33)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    destruct(bsOut)
    destruct(bsIn)
  elif id == idOutOfBandInternal and uint32(length) > 25 and uint32(length) < 400 + 25:
    let dataLength = uint32(length) - 25
    let packet = rakPeer.allocPacket(dataLength + 1, rakPeerFile, 0x12fd)
    var bs2: RakBitStream
    construct(bs2, cast[ptr uint8](a1), uint32(length), false)
    bs2.ignoreBytes(1)
    discard bs2.readU64(packet.guid.g)
    if data[25] == idAdvertiseSystem:
      dec packet.length
      packet.bitSize = packet.length shl 3
      packet.data[0] = idAdvertiseSystem
      copyMem(addr packet.data[1], addr data[26], dataLength - 1)
    else:
      packet.data[0] = idOutOfBandInternal
      copyMem(addr packet.data[1], addr data[25], dataLength)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    destruct(bs2)
  elif id == idOpenConnectionReply1:
    directSocketReceive(rakPeer, a1, length, systemAddress)
    var bsIn: RakBitStream
    construct(bsIn, cast[ptr uint8](a1), uint32(length), false)
    bsIn.ignoreBytes(1)
    bsIn.ignoreBytes(16)
    var serverGuid: RakNetGuid
    construct(serverGuid)
    discard bsIn.readU64(serverGuid.g)
    var serverHasSecurity: uint8
    var cookie: uint32
    discard bsIn.readU8(serverHasSecurity)
    if serverHasSecurity != 0:
      discard bsIn.readU32(cookie)
    var bsOut: RakBitStream
    construct(bsOut)
    bsOut.writeU8(idOpenConnectionRequest2)
    bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
    if serverHasSecurity != 0:
      bsOut.writeU32(cookie)
    rakPeer.requestedConnectionQueueMutex.lock()
    var i = 0'u32
    while i < rakPeer.requestedConnectionQueue.size:
      let rcs = rakPeer.requestedConnectionQueue[i]
      if rcs.systemAddress == systemAddress:
        if serverHasSecurity != 0:
          bsOut.writeU8(0)
        var mtu: uint16
        discard bsIn.readU16(mtu)
        bsOut.write(rcs.systemAddress)
        rakPeer.requestedConnectionQueueMutex.unlock()
        bsOut.writeU16(mtu)
        bsOut.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
        sendOffline(rakPeer, rakNetSocket, bsOut, bsOut.numberOfBitsUsed, rcs.systemAddress, systemAddress, 0x1395)
        destruct(bsOut)
        destruct(bsIn)
        return true
      inc i
    rakPeer.requestedConnectionQueueMutex.unlock()
    destruct(bsOut)
    destruct(bsIn)
  elif id == idOpenConnectionReply2:
    directSocketReceive(rakPeer, a1, length, systemAddress)
    var bs: RakBitStream
    construct(bs, cast[ptr uint8](a1), uint32(length), false)
    bs.ignoreBytes(1)
    bs.ignoreBytes(16)
    var guid: RakNetGuid
    construct(guid)
    discard bs.readU64(guid.g)
    var bindingAddress: RakSystemAddress
    construct(bindingAddress)
    discard bs.readAddress(bindingAddress)
    var mtu: uint16
    discard bs.readU16(mtu)
    var doSecurity = false
    discard bs.readBool(doSecurity)
    var unlock = true
    rakPeer.requestedConnectionQueueMutex.lock()
    var i = 0'u32
    while i < rakPeer.requestedConnectionQueue.size:
      let rcs = rakPeer.requestedConnectionQueue[i]
      if rcs.systemAddress == systemAddress:
        rakPeer.requestedConnectionQueueMutex.unlock()
        unlock = false
        var thisIPConnectedRecently = false
        var remoteSystem = rakPeer.getRemoteSystemFromSystemAddress(systemAddress, true, true)
        if remoteSystem == nil:
          if rcs.socket == nil:
            remoteSystem = rakPeer.assignSystemAddressToRemoteSystemList(systemAddress, ConnectMode.UNVERIFIED_SENDER, rakNetSocket, addr thisIPConnectedRecently, bindingAddress, int32(mtu), guid, doSecurity)
          else:
            remoteSystem = rakPeer.assignSystemAddressToRemoteSystemList(systemAddress, ConnectMode.UNVERIFIED_SENDER, rcs.socket, addr thisIPConnectedRecently, bindingAddress, int32(mtu), guid, doSecurity)
        if not thisIPConnectedRecently:
          if remoteSystem != nil:
            remoteSystem.weInitiatedTheConnection = true
            remoteSystem.connectMode = ConnectMode.REQUESTED_CONNECTION
            if rcs.timeoutTime != 0:
              remoteSystem.reliabilityLayer.setTimeoutTime(rcs.timeoutTime)
            var temp: RakBitStream
            construct(temp)
            temp.writeU8(idConnectionRequest)
            temp.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
            temp.writeU64(RakNet.getTime())
            temp.writeU8(0)
            if rcs.outgoingPasswordLength > 0:
              temp.write(cast[cstring](addr rcs.outgoingPassword[0]), uint32(rcs.outgoingPasswordLength))
            discard rakPeer.sendImmediate(cast[ptr char](temp.data), temp.numberOfBitsUsed, immediatePriority, reliable, '\0', initAddressOrGuid(systemAddress), false, false, a6, 0)
            destruct(temp)
          else:
            let packet = rakPeer.allocPacket(1, rakPeerFile, 0x1443)
            packet.data[0] = idConnectionAttemptFailed
            packet.bitSize = 8
            packet.systemAddress.assign(rcs.systemAddress)
            packet.guid = guid
            rakPeer.addPacketToProducer(packet, 0x11e7)
        removeRequestedConnection(rakPeer, systemAddress)
        deleteRequestedConnection(rcs)
        break
      inc i
    if unlock:
      rakPeer.requestedConnectionQueueMutex.unlock()
    destruct(bs)
    return true
  elif id == idConnectionAttemptFailed or id == idNoFreeIncomingConnections or id == idConnectionBanned or
      id == idAlreadyConnected or id == idInvalidPassword or id == idIpRecentlyConnected or
      id == idIncompatibleProtocolVersion:
    var bs: RakBitStream
    construct(bs, cast[ptr uint8](a1), uint32(length), false)
    bs.ignoreBytes(1)
    bs.ignoreBytes(16)
    if id == idIncompatibleProtocolVersion:
      bs.ignoreBytes(1)
    var guid: RakNetGuid
    construct(guid)
    discard bs.readU64(guid.g)
    var connectionAttemptCancelled = false
    rakPeer.requestedConnectionQueueMutex.lock()
    var i = 0'u32
    while i < rakPeer.requestedConnectionQueue.size:
      let rcs = rakPeer.requestedConnectionQueue[i]
      if rcs.actionToTake == 1 and rcs.systemAddress == systemAddress:
        connectionAttemptCancelled = true
        rakPeer.requestedConnectionQueue.removeAtIndex(i)
        deleteRequestedConnection(rcs)
        break
      inc i
    rakPeer.requestedConnectionQueueMutex.unlock()
    if connectionAttemptCancelled:
      var packetSize = 1'u32
      if data[0] == idIncompatibleProtocolVersion:
        packetSize += 1
      let packet = rakPeer.allocPacket(packetSize, rakPeerFile, 0x1498)
      packet.data[0] = data[0]
      if data[0] == idIncompatibleProtocolVersion:
        packet.data[1] = data[1]
      packet.bitSize = 8
      packet.systemAddress.assign(systemAddress)
      packet.guid = guid
      rakPeer.addPacketToProducer(packet, 0x11e7)
    destruct(bs)
  elif id == idOpenConnectionRequest1 and length > 17:
    let remoteProtocol = data[17]
    if remoteProtocol != raknetProtocolVersion:
      var bs: RakBitStream
      construct(bs)
      bs.writeU8(idIncompatibleProtocolVersion)
      bs.writeU8(raknetProtocolVersion)
      bs.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
      bs.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
      sendOffline(rakPeer, rakNetSocket, bs, bs.numberOfBitsUsed, systemAddress, systemAddress, 0x14bf)
      destruct(bs)
      return true
    directSocketReceive(rakPeer, a1, length, systemAddress)
    var bsOut: RakBitStream
    construct(bsOut)
    bsOut.writeU8(idOpenConnectionReply1)
    bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
    bsOut.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
    bsOut.writeU8(0)
    if length + 28 > maximumMtuSize:
      bsOut.writeU16(uint16(maximumMtuSize))
    else:
      bsOut.writeU16(cast[uint16](int16((length + 28) and 0xffff)))
    sendOffline(rakPeer, rakNetSocket, bsOut, bsOut.numberOfBitsUsed, systemAddress, systemAddress, 0x14e7)
    destruct(bsOut)
  elif id == idOpenConnectionRequest2:
    var bindingAddress: RakSystemAddress
    construct(bindingAddress)
    var guid: RakNetGuid
    construct(guid)
    var bsOut: RakBitStream
    construct(bsOut)
    var bs: RakBitStream
    construct(bs, cast[ptr uint8](a1), uint32(length), false)
    bs.ignoreBytes(1)
    bs.ignoreBytes(16)
    let requiresSecurityOfThisClient = false
    discard bs.readAddress(bindingAddress)
    var mtu: uint16
    discard bs.readU16(mtu)
    discard bs.readU64(guid.g)
    var rssFromSA = rakPeer.getRemoteSystemFromSystemAddress(systemAddress, true, true)
    let ipAddrInUse = rssFromSA != nil and rssFromSA.isActive
    let rssFromGuid = rakPeer.getRemoteSystemFromGUID(guid, true)
    let guidInUse = rssFromGuid != nil and rssFromGuid.isActive
    var outcome: int32
    if ipAddrInUse and guidInUse:
      if rssFromSA == rssFromGuid and rssFromSA.connectMode == ConnectMode.UNVERIFIED_SENDER:
        outcome = 1
      else:
        outcome = 2
    elif not ipAddrInUse and guidInUse:
      outcome = 3
    elif ipAddrInUse and not guidInUse:
      outcome = 4
    else:
      outcome = 0
    var bsAnswer: RakBitStream
    construct(bsAnswer)
    bsAnswer.writeU8(idOpenConnectionReply2)
    bsAnswer.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
    bsAnswer.writeU64(rakPeer.getGuidFromSystemAddress(unassignedAddress).g)
    bsAnswer.write(systemAddress)
    bsAnswer.writeU16(mtu)
    bsAnswer.writeBool(requiresSecurityOfThisClient)
    if outcome == 1:
      sendOffline(rakPeer, rakNetSocket, bsAnswer, bsAnswer.numberOfBitsUsed, systemAddress, systemAddress, 0x156b)
    elif outcome != 0:
      bsOut.writeU8(idAlreadyConnected)
      bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
      bsOut.writeU64(rakPeer.myGuid.g)
      sendOffline(rakPeer, rakNetSocket, bsOut, bsOut.numberOfBitsUsed, systemAddress, systemAddress, 0x157b)
    elif not rakPeer.allowIncomingConnections():
      bsOut.writeU8(idNoFreeIncomingConnections)
      bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
      bsOut.writeU64(rakPeer.myGuid.g)
      sendOffline(rakPeer, rakNetSocket, bsOut, bsOut.numberOfBitsUsed, systemAddress, systemAddress, 0x158c)
    else:
      var thisIPConnectedRecently = false
      rssFromSA = rakPeer.assignSystemAddressToRemoteSystemList(systemAddress, ConnectMode.UNVERIFIED_SENDER, rakNetSocket, addr thisIPConnectedRecently, bindingAddress, int32(mtu), guid, requiresSecurityOfThisClient)
      if thisIPConnectedRecently:
        bsOut.writeU8(idIpRecentlyConnected)
        bsOut.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
        bsOut.writeU64(rakPeer.myGuid.g)
        sendOffline(rakPeer, rakNetSocket, bsOut, bsOut.numberOfBitsUsed, systemAddress, systemAddress, 0x15a1)
      else:
        sendOffline(rakPeer, rakNetSocket, bsAnswer, bsAnswer.numberOfBitsUsed, systemAddress, systemAddress, 0x15c4)
    destruct(bsAnswer)
    destruct(bs)
    destruct(bsOut)
  elif id == idPongAddressInfo:
    var bsIn: RakBitStream
    construct(bsIn, cast[ptr uint8](a1), uint32(length), false)
    bsIn.ignoreBytes(1)
    bsIn.ignoreBytes(16)
    var ourExternalAddress: RakSystemAddress
    construct(ourExternalAddress)
    discard bsIn.readAddress(ourExternalAddress)
    let packet = rakPeer.allocPacket(uint32(length) - 16, rakPeerFile, 0x15d1)
    var bsOut: RakBitStream
    construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
    bsOut.resetWritePointer()
    bsOut.writeU8(idPongAddressInfo)
    bsOut.write(ourExternalAddress)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    destruct(bsOut)
    destruct(bsIn)
  elif id == idNatTraversalPing:
    let packet = rakPeer.allocPacket(1, rakPeerFile, 0x15e2)
    var bsOut: RakBitStream
    construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
    bsOut.resetWritePointer()
    bsOut.writeU8(idNatTraversalPing)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    var bsPong: RakBitStream
    construct(bsPong)
    bsPong.writeU8(idNatTraversalPong)
    bsPong.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
    var bsp: RakNetRNS2_SendParameters
    construct(bsp.systemAddress)
    bsp.ttl = 0
    bsp.data = cast[ptr char](bsPong.data)
    bsp.length = int32(bsPong.bytesUsed)
    bsp.systemAddress.assign(systemAddress)
    discard rakNetSocket.send(addr bsp, rakPeerFile, 0x15f5)
    destruct(bsPong)
    destruct(bsOut)
  elif id == idNatTraversalPong:
    let packet = rakPeer.allocPacket(1, rakPeerFile, 0x15f9)
    var bsOut: RakBitStream
    construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
    bsOut.resetWritePointer()
    bsOut.writeU8(idNatTraversalPong)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    destruct(bsOut)
  elif id == idRequestWebsocketConnection and uint32(length) >= 62:
    var bsIn: RakBitStream
    construct(bsIn, cast[ptr uint8](a1), uint32(length), false)
    bsIn.ignoreBytes(1)
    bsIn.ignoreBytes(16)
    var websocketServer: RakSystemAddress
    construct(websocketServer)
    var addressBuffer: array[45, char]
    discard bsIn.read(addr addressBuffer[0], 45)
    if websocketServer.fromString(cast[cstring](addr addressBuffer[0]), '|', 0):
      let unread = (bsIn.numberOfBitsUsed - bsIn.readOffset) shr 3
      var buffer = newString(int(unread))
      var empty: char
      let dest = if unread > 0: addr buffer[0] else: addr empty
      discard bsIn.read(dest, unread)
      let packet = rakPeer.allocPacket(uint32(length) - 16, rakPeerFile, 0x1618)
      var bsOut: RakBitStream
      construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
      bsOut.resetWritePointer()
      bsOut.writeU8(idRequestWebsocketConnection)
      bsOut.write(cast[cstring](addr addressBuffer[0]), 45)
      bsOut.write(cstring(buffer), uint32(buffer.len))
      packet.systemAddress.assign(systemAddress)
      produceWithIndex(rakPeer, packet, systemAddress)
      destruct(bsOut)
    destruct(bsIn)
  elif id == idAckFailedWebsocketRequest and uint32(length) >= 17:
    let packet = rakPeer.allocPacket(uint32(length) - 16, rakPeerFile, 0x162a)
    var bsOut: RakBitStream
    construct(bsOut, cast[ptr uint8](packet.data), packet.length, false)
    bsOut.resetWritePointer()
    bsOut.writeU8(idAckFailedWebsocketRequest)
    packet.systemAddress.assign(systemAddress)
    produceWithIndex(rakPeer, packet, systemAddress)
    destruct(bsOut)
  true

proc processNetworkPacket(T: typedesc[RakNet], a0: RakSystemAddress, a1: cstring, a2: int32, a3: RakNetRakPeer, a4: uint64, a5: var RakBitStream) {.impl: "raknetrakpeer_processNetworkPacket".} =
  RakNet.processNetworkPacket(a0, a1, a2, a3, a3.socketList[0], a4, a5)

proc processNetworkPacket(T: typedesc[RakNet], a0: RakSystemAddress, a1: cstring, a2: int32, a3: RakNetRakPeer, a4: RakNetRakNetSocket2, a5: uint64, a6: var RakBitStream) {.impl: "raknetrakpeer_processNetworkPacketV2".} =
  var isOfflineMessage: bool
  if RakNet.processOfflineNetworkPacket(a0, a1, a2, a3, a4, addr isOfflineMessage, a5):
    return
  let remoteSystem = a3.getRemoteSystemFromSystemAddress(a0, true, true)
  if remoteSystem != nil:
    if not isOfflineMessage:
      var systemAddress = a0
      discard remoteSystem.reliabilityLayer.handleSocketReceiveFromConnectedPlayer(a1, uint32(a2), systemAddress, a3.pluginListNTS, remoteSystem.mtuSize, a4, addr RakNetRakPeer.rnr, a5, a6)

proc produceFromRemoteSystem(self: RakNetRakPeer, remoteSystem: ptr RemoteSystem, systemAddress: RakSystemAddress, data: ptr UncheckedArray[uint8], byteSize: uint32, bitSize: uint32, line: uint32) =
  let packet = self.allocPacket(byteSize, cast[ptr uint8](data), rakPeerFile, line)
  packet.bitSize = bitSize
  packet.systemAddress.assign(systemAddress)
  packet.systemAddress.systemIndex = remoteSystem.remoteSystemIndex
  packet.guid = remoteSystem.guid
  packet.guid.systemIndex = packet.systemAddress.systemIndex
  self.addPacketToProducer(packet, 0x11e7)

proc noteFirstExternalID(self: RakNetRakPeer, externalID: RakSystemAddress) =
  if self.firstExternalID == unassignedAddress:
    self.firstExternalID.assign(externalID)
    self.firstExternalID.debugPort = (uint16(self.firstExternalID.address[2]) shl 8) or uint16(self.firstExternalID.address[3])

proc runUpdateCycle(self: RakNetRakPeer, a0: var RakBitStream): bool {.impl: "raknetrakpeer_runUpdateCycle".} =
  var systemAddress: RakSystemAddress
  construct(systemAddress)
  var timeNS = 0'u64
  var timeMS = 0'u32
  while true:
    let recvFromStruct = self.popBufferedPacket()
    if recvFromStruct == nil:
      break
    RakNet.processNetworkPacket(recvFromStruct.systemAddress, cast[cstring](addr recvFromStruct.data[0]), recvFromStruct.bytesRead, self, recvFromStruct.socket, recvFromStruct.timeRead, a0)
    self.deallocRNS2RecvStruct(recvFromStruct, rakPeerFile, 0x16fa)
  while true:
    let bcs = self.bufferedCommands.popInaccurate()
    if bcs == nil:
      break
    if bcs.command == bcsSend:
      if timeNS == 0:
        timeNS = RakNet.getTimeUS()
        timeMS = uint32(timeNS div 1000)
      let callerDataAllocationUsed = self.sendImmediate(cast[ptr char](bcs.data), bcs.numberOfBitsToSend, bcs.priority, bcs.reliability, bcs.orderingChannel, initAddressOrGuid(bcs.systemIdentifier), bcs.broadcast, true, timeNS, bcs.receipt)
      if not callerDataAllocationUsed:
        rakFreeEx(bcs.data, 0x170a)
      if bcs.connectionMode != ConnectMode.NO_ACTION:
        let remoteSystem = self.getRemoteSystem(initAddressOrGuid(bcs.systemIdentifier), true, true)
        if remoteSystem != nil:
          remoteSystem.connectMode = bcs.connectionMode
    elif bcs.command == bcsCloseConnection:
      self.closeConnectionInternal(bcs.systemIdentifier, false, true, uint8(bcs.orderingChannel), bcs.priority)
    elif bcs.command == bcsChangeSystemAddress:
      var byGuid: RakAddressOrGuid
      construct(byGuid.rakNetGuid)
      construct(byGuid.systemAddress)
      byGuid.rakNetGuid = bcs.systemIdentifier.rakNetGuid
      byGuid.systemAddress.assign(unassignedAddress)
      let rssFromGuid = self.getRemoteSystem(byGuid, true, true)
      if rssFromGuid != nil:
        let existingSystemIndex = self.getRemoteSystemIndex(rssFromGuid.systemAddress)
        self.referenceRemoteSystem(bcs.systemIdentifier.systemAddress, existingSystemIndex)
    elif bcs.command == bcsGetSocket:
      if bcs.systemIdentifier.isUndefined():
        self.socketQueryOutput.memoryPoolMutex.lock()
        let sqo = self.socketQueryOutput.memoryPool.allocate(rakPeerFile, 0x1727)
        self.socketQueryOutput.memoryPoolMutex.unlock()
        construct(sqo.sockets)
        sqo.sockets.assign(self.socketList)
        self.socketQueryOutput.push(sqo)
      else:
        let remoteSystem = self.getRemoteSystem(initAddressOrGuid(bcs.systemIdentifier), true, true)
        self.socketQueryOutput.memoryPoolMutex.lock()
        let sqo = self.socketQueryOutput.memoryPool.allocate(rakPeerFile, 0x172e)
        self.socketQueryOutput.memoryPoolMutex.unlock()
        construct(sqo.sockets)
        sqo.sockets.clear(false, rakPeerFile, 0)
        if remoteSystem != nil:
          sqo.sockets.push(remoteSystem.rakNetSocket, rakPeerFile, 0)
        self.socketQueryOutput.push(sqo)
    self.bufferedCommands.memoryPoolMutex.lock()
    self.bufferedCommands.memoryPool.release(bcs, rakPeerFile, 0x1742)
    self.bufferedCommands.memoryPoolMutex.unlock()
  if not self.requestedConnectionQueue.isEmpty():
    if timeNS == 0:
      timeNS = RakNet.getTimeUS()
      timeMS = uint32(timeNS div 1000)
    var requestedConnectionQueueIndex = 0'u32
    self.requestedConnectionQueueMutex.lock()
    while requestedConnectionQueueIndex < self.requestedConnectionQueue.size:
      let rcs = self.requestedConnectionQueue[requestedConnectionQueueIndex]
      self.requestedConnectionQueueMutex.unlock()
      if rcs.nextRequestTime < uint64(timeMS):
        let condition1 = uint32(rcs.requestsMade) == rcs.sendConnectionAttemptCount + 1
        let condition2 = rcs.systemAddress == unassignedAddress
        if condition1 or condition2:
          if rcs.data != nil:
            rakFreeEx(rcs.data, 0x175e)
            rcs.data = nil
          if condition1 and not condition2 and rcs.actionToTake == 1:
            let packet = self.allocPacket(1, rakPeerFile, 0x1765)
            packet.data[0] = idConnectionAttemptFailed
            packet.bitSize = 8
            packet.systemAddress.assign(rcs.systemAddress)
            self.addPacketToProducer(packet, 0x11e7)
          deleteRequestedConnection(rcs)
          self.requestedConnectionQueueMutex.lock()
          var k = 0'u32
          while k < self.requestedConnectionQueue.size:
            if self.requestedConnectionQueue[k] == rcs:
              self.requestedConnectionQueue.removeAtIndex(k)
              break
            inc k
          self.requestedConnectionQueueMutex.unlock()
        else:

          var mtuSizeIndex = int32(uint32(rcs.requestsMade) div (rcs.sendConnectionAttemptCount div 3))
          if mtuSizeIndex >= 3:
            mtuSizeIndex = 2
          rcs.requestsMade = rcs.requestsMade + 1
          rcs.nextRequestTime = uint64(timeMS) + uint64(rcs.timeBetweenSendConnectionAttemptsMS)
          var bitStream: RakBitStream
          construct(bitStream)
          bitStream.writeU8(idOpenConnectionRequest1)
          bitStream.writeAlignedBytes(unsafeAddr offlineMessageDataId[0], 16)
          bitStream.writeU8(raknetProtocolVersion)
          bitStream.padWithZeroToByteLength(uint32(mtuSizes[mtuSizeIndex] - 28))
          var str: array[256, char]
          rcs.systemAddress.toString(true, addr str[0], '|')
          self.directSocketSend(bitStream.data, bitStream.numberOfBitsUsed, rcs.systemAddress)
          var socketToUse: RakNetRakNetSocket2
          if rcs.socket == nil:
            socketToUse = self.socketList[rcs.socketIndex]
          else:
            socketToUse = rcs.socket
          rcs.systemAddress.fixForIPVersion(socketToUse.getBoundAddress())
          if socketToUse.isBerkleySocket():
            RakNetRNS2_Berkley(socketToUse).setDoNotFragment(1)
          let sendToStart = RakNet.getTime()
          var bsp: RakNetRNS2_SendParameters
          construct(bsp.systemAddress)
          bsp.ttl = 0
          bsp.data = cast[ptr char](bitStream.data)
          bsp.length = int32(bitStream.bytesUsed)
          bsp.systemAddress.assign(rcs.systemAddress)
          if socketToUse.send(addr bsp, rakPeerFile, 0x17a9) == 10040:
            rcs.requestsMade = uint8(((uint32(mtuSizeIndex) + 1) * (rcs.sendConnectionAttemptCount div 3)) and 0xff)
            rcs.nextRequestTime = uint64(timeMS)
          else:
            let sendToEnd = RakNet.getTime()
            if sendToEnd - sendToStart > 100:
              let lowestMtuIndex = int32(rcs.sendConnectionAttemptCount div 3 * 2)
              if lowestMtuIndex > int32(rcs.requestsMade):
                rcs.requestsMade = uint8(uint32(lowestMtuIndex) and 0xff)
                rcs.nextRequestTime = uint64(timeMS)
              else:
                rcs.requestsMade = uint8((rcs.sendConnectionAttemptCount + 1) and 0xff)
          if socketToUse.isBerkleySocket():
            RakNetRNS2_Berkley(socketToUse).setDoNotFragment(0)
          destruct(bitStream)
          inc requestedConnectionQueueIndex
      else:
        inc requestedConnectionQueueIndex
      self.requestedConnectionQueueMutex.lock()
    self.requestedConnectionQueueMutex.unlock()
  var activeSystemListIndex = 0'u32
  while activeSystemListIndex < self.activeSystemListSize:
    let remoteSystem = self.activeSystemList[activeSystemListIndex]
    inc activeSystemListIndex
    systemAddress.assign(remoteSystem.systemAddress)
    if timeNS == 0:
      timeNS = RakNet.getTimeUS()
      timeMS = uint32(timeNS div 1000)
    if uint64(timeMS) > remoteSystem.lastReliableSend and
        uint64(timeMS) - remoteSystem.lastReliableSend > uint64(uint32(remoteSystem.reliabilityLayer.getTimeoutTime()) shr 1) and
        remoteSystem.connectMode == ConnectMode.CONNECTED:
      var rakNetStatistics: RakNetStatistics
      drop remoteSystem.reliabilityLayer.getStatistics(addr rakNetStatistics)
      if rakNetStatistics.messagesInResendBuffer == 0:
        self.pingInternal(systemAddress, true, reliable)
        remoteSystem.lastReliableSend = uint64(timeMS)
    drop remoteSystem.reliabilityLayer.update(remoteSystem.rakNetSocket, systemAddress, remoteSystem.mtuSize, timeNS, self.maxOutgoingBPS, self.pluginListNTS, addr RakNetRakPeer.rnr, a0)
    if isSet(remoteSystem.reliabilityLayer.isDeadConnection()) or
        ((remoteSystem.connectMode == ConnectMode.DISCONNECT_ASAP or remoteSystem.connectMode == ConnectMode.DISCONNECT_ASAP_SILENTLY) and
          not remoteSystem.reliabilityLayer.isOutgoingDataWaiting()) or
        (remoteSystem.connectMode == ConnectMode.DISCONNECT_ON_NO_ACK and
          (not remoteSystem.reliabilityLayer.areAcksWaiting() or remoteSystem.reliabilityLayer.ackTimeout(uint64(timeMS)))) or
        ((remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION or remoteSystem.connectMode == ConnectMode.HANDLING_CONNECTION_REQUEST or
          remoteSystem.connectMode == ConnectMode.UNVERIFIED_SENDER) and
          uint64(timeMS) > remoteSystem.connectionTime and uint64(timeMS) - remoteSystem.connectionTime > 10000):
      if remoteSystem.connectMode == ConnectMode.CONNECTED or remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION or
          remoteSystem.connectMode == ConnectMode.DISCONNECT_ASAP or remoteSystem.connectMode == ConnectMode.DISCONNECT_ON_NO_ACK:
        let packet = self.allocPacket(1, rakPeerFile, 0x1813)
        if remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION:
          packet.data[0] = idConnectionAttemptFailed
        elif remoteSystem.connectMode == ConnectMode.CONNECTED:
          packet.data[0] = idConnectionLost
        else:
          packet.data[0] = idDisconnectionNotification
        packet.guid = remoteSystem.guid
        packet.systemAddress.assign(systemAddress)
        packet.systemAddress.systemIndex = remoteSystem.remoteSystemIndex
        packet.guid.systemIndex = packet.systemAddress.systemIndex
        self.addPacketToProducer(packet, 0x11e7)
      self.closeConnectionInternal(initAddressOrGuid(systemAddress), false, true, 0, lowPriority)
      continue
    if remoteSystem.connectMode == ConnectMode.CONNECTED and uint64(timeMS) > remoteSystem.nextPingTime and
        (self.occasionalPing or remoteSystem.lowestPing == 0xffff'u16):
      remoteSystem.nextPingTime = uint64(timeMS) + 5000
      self.pingInternal(systemAddress, true, unreliable)
      self.quitAndDataEvents.setEvent()
    var data: ptr UncheckedArray[uint8]
    var bitSize = uint32(remoteSystem.reliabilityLayer.receive(cast[ptr ptr uint8](addr data)))
    while bitSize > 0:
      if data[0] == idConnectionAttemptFailed:
        break
      let byteSize = (bitSize + 7) shr 3
      let id = data[0]
      if remoteSystem.connectMode == ConnectMode.UNVERIFIED_SENDER:
        if id == idConnectionRequest:
          self.parseConnectionRequestPacket(remoteSystem, systemAddress, cast[cstring](data), int32(byteSize))
          rakFreeEx(data, 0x1852)
        else:
          self.closeConnectionInternal(initAddressOrGuid(systemAddress), false, true, 0, lowPriority)
          var str1: array[64, char]
          systemAddress.toString(false, addr str1[0], '|')
          self.addToBanList(cast[cstring](addr str1[0]), uint32(remoteSystem.reliabilityLayer.getTimeoutTime()))
          rakFreeEx(data, 0x1860)
      elif id == idConnectionRequest:
        if remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION:
          self.parseConnectionRequestPacket(remoteSystem, systemAddress, cast[cstring](data), int32(byteSize))
        else:
          var bs: RakBitStream
          construct(bs, cast[ptr uint8](data), byteSize, false)
          bs.ignoreBytes(1)
          bs.ignoreBytes(16)
          bs.ignoreBytes(8)
          var incomingTimestamp: uint64
          discard bs.readU64(incomingTimestamp)
          self.onConnectionRequest(remoteSystem, incomingTimestamp)
          destruct(bs)
        rakFreeEx(data, 0x187d)
      elif id == idNewIncomingConnection and byteSize > 23:
        if remoteSystem.connectMode == ConnectMode.HANDLING_CONNECTION_REQUEST:
          remoteSystem.connectMode = ConnectMode.CONNECTED
          self.pingInternal(systemAddress, true, unreliable)
          self.quitAndDataEvents.setEvent()
          var inBitStream: RakBitStream
          construct(inBitStream, cast[ptr uint8](data), byteSize, false)
          var bsSystemAddress: RakSystemAddress
          construct(bsSystemAddress)
          inBitStream.ignoreBits(8)
          discard inBitStream.readAddress(bsSystemAddress)
          for i in 0 ..< maximumNumberOfInternalIds:
            discard inBitStream.readAddress(remoteSystem.theirInternalSystemAddress[i])
          var sendPingTime, sendPongTime: uint64
          discard inBitStream.readU64(sendPingTime)
          discard inBitStream.readU64(sendPongTime)
          self.onConnectedPong(sendPingTime, sendPongTime, remoteSystem)
          remoteSystem.myExternalSystemAddress.assign(bsSystemAddress)
          self.noteFirstExternalID(bsSystemAddress)
          self.produceFromRemoteSystem(remoteSystem, systemAddress, data, byteSize, bitSize, 0x18a7)
          destruct(inBitStream)

      elif id == idConnectedPong and byteSize == 17:
        var sendPingTime, sendPongTime: uint64
        var inBitStream: RakBitStream
        construct(inBitStream, cast[ptr uint8](data), byteSize, false)
        inBitStream.ignoreBits(8)
        discard inBitStream.readU64(sendPingTime)
        discard inBitStream.readU64(sendPongTime)
        self.onConnectedPong(sendPingTime, sendPongTime, remoteSystem)
        rakFreeEx(data, 0x18c5)
        destruct(inBitStream)
      elif id == idConnectedPing and byteSize == 9:
        var inBitStream: RakBitStream
        construct(inBitStream, cast[ptr uint8](data), byteSize, false)
        inBitStream.ignoreBits(8)
        var sendPingTime: uint64
        discard inBitStream.readU64(sendPingTime)
        var outBitStream: RakBitStream
        construct(outBitStream)
        outBitStream.writeU8(idConnectedPong)
        outBitStream.writeU64(sendPingTime)
        outBitStream.writeU64(RakNet.getTime())
        discard self.sendImmediate(cast[ptr char](outBitStream.data), outBitStream.numberOfBitsUsed, immediatePriority, unreliable, '\0', initAddressOrGuid(systemAddress), false, false, RakNet.getTimeUS(), 0)
        self.quitAndDataEvents.setEvent()
        rakFreeEx(data, 0x18d7)
        destruct(outBitStream)
        destruct(inBitStream)
      elif id == idDisconnectionNotification:
        remoteSystem.connectMode = ConnectMode.DISCONNECT_ON_NO_ACK
        rakFreeEx(data, 0x18dd)
      elif id == idDetectLostConnections and byteSize == 1:
        rakFreeEx(data, 0x18e4)
      elif id == idInvalidPassword:
        if remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION:
          self.produceFromRemoteSystem(remoteSystem, systemAddress, data, byteSize, bitSize, 0x18ea)
          remoteSystem.connectMode = ConnectMode.DISCONNECT_ASAP_SILENTLY
        else:
          rakFreeEx(data, 0x18f6)
      elif id == idConnectionRequestAccepted:
        if byteSize > 25:
          let allowConnection = remoteSystem.connectMode == ConnectMode.HANDLING_CONNECTION_REQUEST or
            remoteSystem.connectMode == ConnectMode.REQUESTED_CONNECTION or self.allowConnectionResponseIPMigration
          let alreadyConnected = remoteSystem.connectMode == ConnectMode.HANDLING_CONNECTION_REQUEST
          if allowConnection:
            var externalID: RakSystemAddress
            construct(externalID)
            var systemIndex: uint16
            var inBitStream: RakBitStream
            construct(inBitStream, cast[ptr uint8](data), byteSize, false)
            inBitStream.ignoreBits(8)
            discard inBitStream.readAddress(externalID)
            discard inBitStream.readU16(systemIndex)
            for i in 0 ..< maximumNumberOfInternalIds:
              discard inBitStream.readAddress(remoteSystem.theirInternalSystemAddress[i])
            var sendPingTime, sendPongTime: uint64
            discard inBitStream.readU64(sendPingTime)
            discard inBitStream.readU64(sendPongTime)
            self.onConnectedPong(sendPingTime, sendPongTime, remoteSystem)
            remoteSystem.myExternalSystemAddress.assign(externalID)
            remoteSystem.connectMode = ConnectMode.CONNECTED
            self.noteFirstExternalID(externalID)
            let packet = self.allocPacket(byteSize, cast[ptr uint8](data), rakPeerFile, 0x1933)
            packet.bitSize = byteSize * 8
            packet.systemAddress.assign(systemAddress)
            packet.systemAddress.systemIndex = cast[uint16](self.getIndexFromSystemAddress(systemAddress, true))
            packet.guid = remoteSystem.guid
            packet.guid.systemIndex = packet.systemAddress.systemIndex
            self.addPacketToProducer(packet, 0x11e7)
            var outBitStream: RakBitStream
            construct(outBitStream)
            outBitStream.writeU8(idNewIncomingConnection)
            outBitStream.write(systemAddress)
            for i in 0 ..< maximumNumberOfInternalIds:
              outBitStream.write(self.ipList[i])
            outBitStream.writeU64(sendPongTime)
            outBitStream.writeU64(RakNet.getTime())
            discard self.sendImmediate(cast[ptr char](outBitStream.data), outBitStream.numberOfBitsUsed, immediatePriority, reliableOrdered, '\0', initAddressOrGuid(systemAddress), false, false, RakNet.getTimeUS(), 0)
            if not alreadyConnected:
              self.pingInternal(systemAddress, true, unreliable)
            destruct(outBitStream)
            destruct(inBitStream)
          else:
            rakFreeEx(data, 0x194d)
        else:
          rakFreeEx(data, 0x1954)
      else:
        if (id >= idTimestamp or id == idSndReceiptAcked or id == idSndReceiptLoss) and remoteSystem.isActive:
          self.produceFromRemoteSystem(remoteSystem, systemAddress, data, byteSize, bitSize, 0x1960)
        else:
          rakFreeEx(data, 0x196a)
      bitSize = uint32(remoteSystem.reliabilityLayer.receive(cast[ptr ptr uint8](addr data)))
  true

proc onRNS2Recv(self: RakNetRakPeer, a0: ptr RakNetRNS2RecvStruct) {.impl: "raknetrakpeer_onRNS2Recv".} =
  if self.incomingDatagramEventHandler != nil:
    if not self.incomingDatagramEventHandler(a0):
      return
  self.pushBufferedPacket(a0)
  self.quitAndDataEvents.setEvent()

proc isActive(self: RakNetRakPeer): bool {.impl: "raknetrakpeer_isActive".} =
  not self.endThreads

proc construct(self: var RakNetRakPeerRemoteSystemStruct) {.impl: "raknetrakpeer_constructV2".} =
  construct(self.systemAddress)
  construct(self.myExternalSystemAddress)
  for i in 0 ..< maximumNumberOfInternalIds:
    construct(self.theirInternalSystemAddress[i])
  construct(self.reliabilityLayer)
  construct(self.guid)
