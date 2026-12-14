import api

proc setOptionWord(fd: int32, level: int32, name: int32, value: uint32) =
  var word = value
  discard libcSetsockopt(fd, level, name, addr word, 4)

proc setCommonOptions(fd: int32) =
  setOptionWord(fd, 1, 8, 0x40000)
  setOptionWord(fd, 1, 0xd, 0)
  setOptionWord(fd, 1, 7, 0x4000)

proc setSocketOptions(self: RakNetRNS2_Berkley) {.impl: "raknetrns2berkley_setSocketOptions".} =
  setOptionWord(self.rns2Socket, 1, 8, 0x40000)
  setOptionWord(self.rns2Socket, 1, 0xd, 0)
  setOptionWord(self.rns2Socket, 1, 7, 0x4000)

proc setNonBlockingSocket(self: RakNetRNS2_Berkley, a0: uint32) {.impl: "raknetrns2berkley_setNonBlockingSocket".} =
  if a0 != 0:
    discard libcFcntl(self.rns2Socket, 4, 0x800)

proc setBroadcastSocket(self: RakNetRNS2_Berkley, a0: int32) {.impl: "raknetrns2berkley_setBroadcastSocket".} =
  setOptionWord(self.rns2Socket, 1, 6, cast[uint32](a0))
  var bound: RakSystemAddress
  construct(bound)
  RakNetRNS2_Berkley.getSystemAddressIPV4And6(self.rns2Socket, addr bound)
  if bound.getIPVersion() != 6:
    return
  var group: RakSystemAddress
  construct(group)
  discard fromString(group, "FF02::1", '|', 6)
  var adapters: array[11, RakNetNetworkAdapter]
  for i in 0 ..< 11:
    construct(adapters[i])
  RakNetSocketLayer.getMyAdapters(addr adapters[0])
  var count = 0'u32
  while adapters[int(count)].interfaceIndex != -1:
    inc count
  if count == 0:
    adapters[0].interfaceIndex = 0
    adapters[0].attributeFlags = adapters[0].attributeFlags and 1
    count = 1
  for i in 0 ..< int(count):

    var request: array[20, uint8]
    for k in 0 ..< 16:
      request[k] = group.address[8 + k]
    let index = cast[uint32](adapters[i].interfaceIndex)
    request[16] = uint8(index)
    request[17] = uint8(index shr 8)
    request[18] = uint8(index shr 16)
    request[19] = uint8(index shr 24)
    if a0 == 0:
      discard libcSetsockopt(self.rns2Socket, 0x29, 0x15, addr request[0], 0x14)
    else:
      discard libcSetsockopt(self.rns2Socket, 0x29, 0x14, addr request[0], 0x14)
      let log = RakNet.rakDebugLogCallback
      if not log.isNil:
        discard log("[IPv6] multicast listen on interface %d\n", [fmtArg(cast[int32](index))])
  if a0 != 0:
    setOptionWord(self.rns2Socket, 0x29, 0x12, 1)
    var off = 0'u8
    discard libcSetsockopt(self.rns2Socket, 0x29, 0x22, addr off, 1)

proc getSystemAddressIPV4And6(T: typedesc[RakNetRNS2_Berkley], a0: int32, a1: ptr RakSystemAddress) {.impl: "raknetrns2berkley_getSystemAddressIPV4And6".} =
  var sa: array[128, uint8]
  var length = 0x80'u32
  if libcGetsockname(a0, addr sa[0], length) == 0:
    if sa[0] == 2 and sa[1] == 0:

      for i in 0 ..< 16:
        a1.address[i] = sa[i]
      a1.address[0] = 2
      a1.address[1] = 0
      a1.debugPort = rakSwap16(rakAddrU16(a1[], 2))
      if rakAddrU32(a1[], 4) != 0:
        return
      a1[].setToLoopback(4)
    else:
      for i in 0 ..< 28:
        a1.address[i] = sa[i]
      a1.debugPort = rakSwap16(rakAddrU16(a1[], 2))
      var zero = true
      for i in 4 ..< 20:
        if a1.address[i] != 0:
          zero = false
          break
      if not zero:
        return
      a1[].setToLoopback(6)
  else:
    discard fromString(a1[], nil, '|', 0)

proc setMulticastInterface(self: RakNetRNS2_Berkley, a0: int32) {.impl: "raknetrns2berkley_setMulticastInterface".} =
  setOptionWord(self.rns2Socket, 0x29, 0x11, cast[uint32](a0))

proc setIPHdrIncl(self: RakNetRNS2_Berkley, a0: int32) {.impl: "raknetrns2berkley_setIPHdrIncl".} =
  setOptionWord(self.rns2Socket, 0, 3, cast[uint32](a0))

proc setDoNotFragment(self: RakNetRNS2_Berkley, a0: int32) {.impl: "raknetrns2berkley_setDoNotFragment".} =
  discard

proc getSystemAddressIPV4(T: typedesc[RakNetRNS2_Berkley], a0: int32, a1: ptr RakSystemAddress) {.impl: "raknetrns2berkley_getSystemAddressIPV4".} =
  var sa: array[16, uint8]
  var length = 0x10'u32
  discard libcGetsockname(a0, addr sa[0], length)
  rakAddrSetU16(a1[], 2, uint16(sa[2]) or (uint16(sa[3]) shl 8))
  a1.debugPort = rakSwap16(rakAddrU16(a1[], 2))
  rakAddrSetU32(a1[], 4, uint32(sa[4]) or (uint32(sa[5]) shl 8) or (uint32(sa[6]) shl 16) or (uint32(sa[7]) shl 24))
  if rakAddrU32(a1[], 4) == 0:
    rakAddrSetU32(a1[], 4, libcInetAddr("127.0.0.1"))

proc bindSharedIPV4(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2_BerkleyBindParameters, a1: cstring, a2: uint32): int32 {.impl: "raknetrns2berkley_bindSharedIPV4".} =
  for i in 0 ..< 16:
    self.boundAddress.address[i] = 0
  rakAddrSetU16(self.boundAddress, 2, rakSwap16(a0.port))
  self.rns2Socket = libcSocket(int32(a0.addressFamily), a0.kind, a0.protocol)
  if self.rns2Socket == -1:
    return 2
  setCommonOptions(self.rns2Socket)
  if a0.nonBlockingSocket:
    discard libcFcntl(self.rns2Socket, 4, 0x800)
  setBroadcastSocket(self, a0.setBroadcast)
  setOptionWord(self.rns2Socket, 0, 3, cast[uint32](a0.setIPHdrIncl))
  rakAddrSetU16(self.boundAddress, 0, 2)
  if a0.hostAddress.isNil or a0.hostAddress[0] == '\0':
    rakAddrSetU32(self.boundAddress, 4, 0)
  else:
    rakAddrSetU32(self.boundAddress, 4, libcInetAddr($a0.hostAddress))
  let rc = libcBind(self.rns2Socket, addr self.boundAddress.address[0], 0x10)
  if rc < 0:
    discard libcClose(self.rns2Socket)
    self.rns2Socket = -1
    let log = RakNet.rakDebugLogCallback
    if not log.isNil:
      discard log("Unknown bind__() error %i.\n", [fmtArg(int32(rc))])
    return 2
  var sa: array[16, uint8]
  var length = 0x10'u32
  discard libcGetsockname(self.rns2Socket, addr sa[0], length)
  rakAddrSetU16(self.boundAddress, 2, uint16(sa[2]) or (uint16(sa[3]) shl 8))
  self.boundAddress.debugPort = rakSwap16(rakAddrU16(self.boundAddress, 2))
  rakAddrSetU32(self.boundAddress, 4, uint32(sa[4]) or (uint32(sa[5]) shl 8) or (uint32(sa[6]) shl 16) or (uint32(sa[7]) shl 24))
  if rakAddrU32(self.boundAddress, 4) == 0:
    rakAddrSetU32(self.boundAddress, 4, libcInetAddr("127.0.0.1"))
  0

proc bindSharedIPV4And6(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2_BerkleyBindParameters, a1: cstring, a2: uint32): int32 {.impl: "raknetrns2berkley_bindSharedIPV4And6".} =
  var service = ""
  var buffer: array[32, char]
  discard RakNet.itoa(int32(a0.port), addr buffer[0], 10)
  service = $cast[cstring](addr buffer[0])
  var node: cstring = nil
  if not a0.hostAddress.isNil:
    if RakNet.stricmp(a0.hostAddress, "UNASSIGNED_SYSTEM_ADDRESS") == 0 or a0.hostAddress[0] == '\0':
      node = nil
    else:
      node = a0.hostAddress
  var entries: seq[LibcAddrInfo]
  discard libcGetaddrinfoHints(node, cstring(service), 1, int32(a0.addressFamily), 2, 0, entries)
  var result = 2'i32
  for entry in entries:
    self.rns2Socket = libcSocket(entry.family, entry.socktype, entry.protocol)
    if self.rns2Socket == -1:
      break
    if libcBind(self.rns2Socket, unsafeAddr entry.address[0], entry.addressLength) >= 0:

      for i in 0 ..< 16:
        self.boundAddress.address[i] = entry.address[i]
      setCommonOptions(self.rns2Socket)
      if a0.nonBlockingSocket:
        discard libcFcntl(self.rns2Socket, 4, 0x800)
      setBroadcastSocket(self, a0.setBroadcast)
      setOptionWord(self.rns2Socket, 0, 3, cast[uint32](a0.setIPHdrIncl))
      RakNetRNS2_Berkley.getSystemAddressIPV4And6(self.rns2Socket, addr self.boundAddress)
      result = 0
      break
    discard libcClose(self.rns2Socket)
    self.rns2Socket = -1
  result

proc recvAndFill(self: RakNetRNS2_Berkley, recvStruct: ptr RakNetRNS2RecvStruct) =
  var sa: array[128, uint8]
  var length = 0x80'u32
  let n = libcRecvfrom(self.rns2Socket, addr recvStruct.data[0], 0x5d4, 0, addr sa[0], length)
  recvStruct.bytesRead = n
  if 0 < n:
    recvStruct.timeRead = RakNet.getTimeUS()
    if not (sa[0] == 2 and sa[1] == 0):
      for i in 16 ..< 28:
        recvStruct.systemAddress.address[i] = sa[i]
    for i in 0 ..< 16:
      recvStruct.systemAddress.address[i] = sa[i]
    recvStruct.systemAddress.debugPort = rakSwap16(rakAddrU16(recvStruct.systemAddress, 2))

proc recvFromBlockingIPV4And6(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2RecvStruct) {.impl: "raknetrns2berkley_recvFromBlockingIPV4And6".} =
  recvAndFill(self, a0)

proc recvFromBlockingIPV4(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2RecvStruct) {.impl: "raknetrns2berkley_recvFromBlockingIPV4".} =
  var sa: array[16, uint8]
  sa[0] = 2
  var length = 0x10'u32
  let n = libcRecvfrom(self.rns2Socket, addr a0.data[0], 0x5d4, 0, addr sa[0], length)
  a0.bytesRead = n
  if 0 < n:
    a0.timeRead = RakNet.getTimeUS()
    rakAddrSetU16(a0.systemAddress, 2, uint16(sa[2]) or (uint16(sa[3]) shl 8))
    a0.systemAddress.debugPort = rakSwap16(rakAddrU16(a0.systemAddress, 2))
    rakAddrSetU32(a0.systemAddress, 4, uint32(sa[4]) or (uint32(sa[5]) shl 8) or (uint32(sa[6]) shl 16) or (uint32(sa[7]) shl 24))

proc getSocket(self: RakNetRNS2_Berkley): int32 {.impl: "raknetrns2berkley_getSocket".} =
  self.rns2Socket

proc recvFromBlocking(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2RecvStruct) {.impl: "raknetrns2berkley_recvFromBlocking".} =
  recvAndFill(self, a0)

proc bindShared(self: RakNetRNS2_Berkley, a0: ptr RakNetRNS2_BerkleyBindParameters, a1: cstring, a2: uint32): int32 {.impl: "raknetrns2berkley_bindShared".} =
  let res = bindSharedIPV4And6(self, a0, a1, a2)
  if res != 0:
    return res
  bindSendTest(self, a0, a1, a2)

proc recvFromLoop(T: typedesc[RakNetRNS2_Berkley], a0: pointer): int32 {.impl: "raknetrns2berkley_recvFromLoop".} =
  discard recvFromLoopInt(cast[RakNetRNS2_Berkley](a0))
  0

proc rns2BerkleyRecvStep*(self: RakNetRNS2_Berkley) =
  let recvStruct = self.binding.eventHandler.allocRNS2RecvStruct(sock2File, 0x171)
  if not recvStruct.isNil:
    recvStruct.socket = self
    recvAndFill(self, recvStruct)
    if recvStruct.bytesRead < 1:
      RakNet.rakSleep(0)
      self.binding.eventHandler.deallocRNS2RecvStruct(recvStruct, sock2File, 0x17f)
    else:
      self.binding.eventHandler.onRNS2Recv(recvStruct)

proc recvFromLoopInt(self: RakNetRNS2_Berkley): int32 {.impl: "raknetrns2berkley_recvFromLoopInt".} =
  discard self.isRecvFromLoopThreadActive.increment()
  while not self.endThreads:
    rns2BerkleyRecvStep(self)
  discard self.isRecvFromLoopThreadActive.decrement()
  0

proc construct(self: RakNetRNS2_Berkley) {.impl: "raknetrns2berkley_construct".} =
  construct(RakNetRakNetSocket2(self))
  construct(self.isRecvFromLoopThreadActive)
  self.rns2Socket = -1

proc createRecvPollingThread(self: RakNetRNS2_Berkley, a0: int32) {.impl: "raknetrns2berkley_createRecvPollingThread".} =
  let self {.cursor.} = self
  self.endThreads = false
  discard RakNetRakThread.create(proc (arg: pointer): pointer {.nimcall, raises: [].} =
    discard RakNetRNS2_Berkley.recvFromLoop(arg)
    nil, cast[pointer](self), a0)

proc signalStopRecvPollingThread(self: RakNetRNS2_Berkley) {.impl: "raknetrns2berkley_signalStopRecvPollingThread".} =
  self.endThreads = true

proc blockOnStopRecvPollingThread(self: RakNetRNS2_Berkley) {.impl: "raknetrns2berkley_blockOnStopRecvPollingThread".} =
  self.endThreads = true
  var test = 0'u32
  var send: RakNetRNS2_SendParameters
  construct(send.systemAddress)
  send.data = cast[ptr char](addr test)
  send.length = 4
  send.systemAddress = self.boundAddress
  send.ttl = 0
  discard RakNetRNS2_Linux(self).send(addr send, sock2File, 0x1bc)
  let start = uint32(RakNet.getTimeMS())
  if self.isRecvFromLoopThreadActive.value != 0:
    while true:
      let now = uint32(RakNet.getTimeMS())
      if start + 1000 <= now:
        break
      discard RakNetRNS2_Linux(self).send(addr send, sock2File, 0x1c2)
      RakNet.rakSleep(0x1e)
      if self.isRecvFromLoopThreadActive.value == 0:
        break

proc getBindings(self: RakNetRNS2_Berkley): ptr RakNetRNS2_BerkleyBindParameters {.impl: "raknetrns2berkley_getBindings".} =
  addr self.binding

proc destruct(self: RakNetRNS2_Berkley) {.impl: "raknetrns2berkley_destruct".} =
  if self.rns2Socket != -1:
    discard libcClose(self.rns2Socket)
  destruct(self.isRecvFromLoopThreadActive.lock)
