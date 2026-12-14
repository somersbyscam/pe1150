import api

type

  TcpConnectionAttempt = object
    tcp: pointer
    systemAddress: RakSystemAddress
    bindAddress: array[33, char]
    socketFamily: uint16

proc getInstance(T: typedesc[RakNetTCPInterface]): RakNetTCPInterface {.impl: "raknettcpinterface_getInstance".} =
  new(result)
  construct(result)

proc destroyInstance(T: typedesc[RakNetTCPInterface], a0: RakNetTCPInterface) {.impl: "raknettcpinterface_destroyInstance".} =
  if a0 != nil:
    destruct(a0)

proc construct(self: RakNetTCPInterface) {.impl: "raknettcpinterface_construct".} =
  construct(self.messageHandlerList)
  construct(self.isStarted)
  construct(self.threadRunning)
  construct(self.headPush)
  construct(self.tailPush)
  construct(self.incomingMessages)
  setPageSize(self.incomingMessages, 0x4000)
  construct(self.newIncomingConnections)
  setPageSize(self.newIncomingConnections, 0x4000)
  construct(self.lostConnections)
  setPageSize(self.lostConnections, 0x4000)
  construct(self.requestedCloseConnections)
  setPageSize(self.requestedCloseConnections, 0x4000)
  construct(self.newRemoteClients)
  setPageSize(self.newRemoteClients, 0x4000)
  construct(self.completedConnectionAttemptMutex)
  construct(self.failedConnectionAttemptMutex)
  construct(self.completedConnectionAttempts)
  construct(self.failedConnectionAttempts)
  construct(self.blockingSocketList)
  construct(self.blockingSocketListMutex)
  self.listenSocket = 0
  self.remoteClients = nil
  self.remoteClientsLength = 0
  RakNetStringCompressor.addReference()
  RakNetStringTable.addReference()

proc destruct(self: RakNetTCPInterface) {.impl: "raknettcpinterface_destruct".} =
  stop(self)
  if not self.remoteClients.isNil:
    tcpClientsDestroy(self.remoteClients)
  RakNetStringCompressor.removeReference()
  RakNetStringTable.removeReference()
  destruct(self.blockingSocketListMutex)
  if self.blockingSocketList.allocationSize != 0 and not self.blockingSocketList.listArray.isNil:
    rakDeleteArray(self.blockingSocketList.listArray)
  if self.failedConnectionAttempts.allocationSize != 0 and not self.failedConnectionAttempts.queueArray.isNil:
    rakDeleteArray(self.failedConnectionAttempts.queueArray)
  if self.completedConnectionAttempts.allocationSize != 0 and not self.completedConnectionAttempts.queueArray.isNil:
    rakDeleteArray(self.completedConnectionAttempts.queueArray)
  destruct(self.failedConnectionAttemptMutex)
  destruct(self.completedConnectionAttemptMutex)
  tcpTaqDestruct(self.newRemoteClients)
  destruct(self.requestedCloseConnections)
  destruct(self.lostConnections)
  destruct(self.newIncomingConnections)
  tcpTaqDestruct(self.incomingMessages)
  if self.tailPush.allocationSize != 0 and not self.tailPush.queueArray.isNil:
    rakDeleteArray(self.tailPush.queueArray)
  if self.headPush.allocationSize != 0 and not self.headPush.queueArray.isNil:
    rakDeleteArray(self.headPush.queueArray)
  destruct(self.threadRunning.lock)
  destruct(self.isStarted.lock)
  if self.messageHandlerList.allocationSize != 0 and not self.messageHandlerList.listArray.isNil:
    rakDeleteArray(self.messageHandlerList.listArray)

proc stop(self: RakNetTCPInterface) {.impl: "raknettcpinterface_stop".} =
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    self.messageHandlerList[i].onRakPeerShutdown()
    inc i
  if self.isStarted.value != 0:
    discard self.isStarted.decrement()
    if self.listenSocket != 0:
      discard libcShutdown(self.listenSocket, 2)
      discard libcClose(self.listenSocket)
    lock(self.blockingSocketListMutex)
    i = 0
    while i < self.blockingSocketList.listSize:
      discard libcClose(self.blockingSocketList.listArray[int(i)])
      inc i
    unlock(self.blockingSocketListMutex)
    while self.threadRunning.value != 0:
      RakNet.rakSleep(0xf)
    RakNet.rakSleep(100)
    self.listenSocket = 0
    if self.remoteClientsLength != 0:
      i = 0
      while i < uint32(self.remoteClientsLength):
        discard libcClose(self.remoteClients[int(i)].socket)
        inc i
    self.remoteClientsLength = 0
    if not self.remoteClients.isNil:
      tcpClientsDestroy(self.remoteClients)
    self.remoteClients = nil
    clear(self.incomingMessages, tcpFile, 0x135)
    clear(self.newIncomingConnections, tcpFile, 0x136)
    clear(self.newRemoteClients, tcpFile, 0x137)
    clear(self.lostConnections, tcpFile, 0x138)
    clear(self.requestedCloseConnections, tcpFile, 0x139)

    var stale = 0'u32
    if self.failedConnectionAttempts.allocationSize != 0:
      stale = self.failedConnectionAttempts.allocationSize
      if 0x20'u32 < stale:
        if not self.failedConnectionAttempts.queueArray.isNil:
          rakDeleteArray(self.failedConnectionAttempts.queueArray)
        self.failedConnectionAttempts.allocationSize = 0
        stale = 0
      self.failedConnectionAttempts.head = 0
      self.failedConnectionAttempts.tail = 0
    if self.completedConnectionAttempts.allocationSize != 0:
      if 0x20'u32 < self.completedConnectionAttempts.allocationSize:
        if not self.completedConnectionAttempts.queueArray.isNil:
          rakDeleteArray(self.completedConnectionAttempts.queueArray)
          stale = self.failedConnectionAttempts.allocationSize
        self.completedConnectionAttempts.allocationSize = 0
      self.completedConnectionAttempts.head = 0
      self.completedConnectionAttempts.tail = 0
    if stale != 0:
      if 0x20'u32 < stale:
        if not self.failedConnectionAttempts.queueArray.isNil:
          rakDeleteArray(self.failedConnectionAttempts.queueArray)
        self.failedConnectionAttempts.allocationSize = 0
      self.failedConnectionAttempts.head = 0
      self.failedConnectionAttempts.tail = 0

    i = 0
    while true:
      let head = self.headPush.head
      let tail = self.headPush.tail
      var count = tail - head
      if tail < head:
        count = count + self.headPush.allocationSize
      if count <= i:
        break
      let wrap = if i + head < self.headPush.allocationSize: 0'u32 else: self.headPush.allocationSize
      let packet = self.headPush.queueArray[int((head - wrap) + i)]
      if packet != nil:
        tcpFreePacket(self, packet)
      inc i
    if self.headPush.allocationSize != 0:
      if 0x20'u32 < self.headPush.allocationSize:
        if not self.headPush.queueArray.isNil:
          rakDeleteArray(self.headPush.queueArray)
        self.headPush.allocationSize = 0
      self.headPush.head = 0
      self.headPush.tail = 0
    i = 0
    while true:
      let head = self.tailPush.head
      let tail = self.tailPush.tail
      var count = tail - head
      if tail < head:
        count = count + self.tailPush.allocationSize
      if count <= i:
        break
      let wrap = if i + head < self.tailPush.allocationSize: 0'u32 else: self.tailPush.allocationSize
      let packet = self.tailPush.queueArray[int((head - wrap) + i)]
      if packet != nil:
        tcpFreePacket(self, packet)
      inc i
    if self.tailPush.allocationSize != 0:
      if 0x20'u32 < self.tailPush.allocationSize:
        if not self.tailPush.queueArray.isNil:
          rakDeleteArray(self.tailPush.queueArray)
        self.tailPush.allocationSize = 0
      self.tailPush.head = 0
      self.tailPush.tail = 0

proc createListenSocket(self: RakNetTCPInterface, a0: uint16, a1: uint16, a2: uint16, a3: cstring): bool {.impl: "raknettcpinterface_createListenSocket".} =
  var service: array[32, char]
  discard RakNet.itoa(int32(a0), addr service[0], 10)
  var entries: seq[LibcAddrInfo]
  discard libcGetaddrinfoHints(nil, cast[cstring](addr service[0]), 1, int32(a2), 1, 0, entries)
  for entry in entries:
    let sock = libcSocket(entry.family, entry.socktype, entry.protocol)
    self.listenSocket = sock
    if sock != 0:
      if libcBind(sock, unsafeAddr entry.address[0], entry.addressLength) >= 0:
        break
      discard libcClose(self.listenSocket)
      self.listenSocket = 0
  let sock = self.listenSocket
  if sock != 0:
    RakNetSocketLayer.setSocketOptions(sock, false, false)
    discard libcListen(self.listenSocket, int32(a1))
  sock != 0

proc start(self: RakNetTCPInterface, a0: uint16, a1: uint16, a2: uint16, a3: int32, a4: uint16, a5: cstring): bool {.impl: "raknettcpinterface_start".} =
  let self {.cursor.} = self
  if self.isStarted.value != 0:
    return false
  var priority = 1000'i32
  if a3 != -99999:
    priority = a3
  self.threadPriority = priority
  discard self.isStarted.increment()
  var maxConnections = a2
  if maxConnections == 0:
    maxConnections = a1
  let count = if maxConnections == 0: 1'u32 else: uint32(maxConnections)
  self.remoteClientsLength = int32(count)
  self.remoteClients = tcpClientsCreate(count)
  self.listenSocket = 0
  if a1 != 0:
    discard createListenSocket(self, a0, a1, a4, nil)
  let error = RakNetRakThread.create(proc (arg: pointer): pointer {.nimcall, raises: [].} =
    discard RakNet.updateTCPInterfaceLoop(arg)
    nil, cast[pointer](self), self.threadPriority)
  if error != 0:
    return false
  while self.threadRunning.value == 0:
    RakNet.rakSleep(0)
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    self.messageHandlerList[i].onRakPeerStartup()
    inc i
  true

proc tcpInterfaceUpdateStep*(self: RakNetTCPInterface, buffer: ptr char, timeout: var LibcTimeval, addressLength: var uint32): bool =
  var readSet, writeSet, exceptSet: LibcFdSet
  var maxFd = 0'i32
  if self.listenSocket != 0:
    tcpFdSet(readSet, self.listenSocket)
    tcpFdSet(exceptSet, self.listenSocket)
    maxFd = self.listenSocket
  var i = 0'u32
  if self.remoteClientsLength != 0:
    while true:
      lock(self.remoteClients[int(i)].isActiveMutex)
      if self.remoteClients[int(i)].isActive and self.remoteClients[int(i)].socket != 0:
        let fd = self.remoteClients[int(i)].socket
        tcpFdSet(readSet, fd)
        tcpFdSet(exceptSet, fd)
        if getBytesWritten(self.remoteClients[int(i)].outgoingData) != 0:
          tcpFdSet(writeSet, fd)
        if maxFd <= fd:
          maxFd = fd
      unlock(self.remoteClients[int(i)].isActiveMutex)
      inc i
      if i >= uint32(self.remoteClientsLength):
        break
  if libcSelect(maxFd + 1, addr readSet, addr writeSet, addr exceptSet, timeout) <= 0:
    return false

  if self.listenSocket != 0 and tcpFdIsSet(readSet, self.listenSocket):
    var sockaddrBuffer: array[128, uint8]
    let sock = libcAccept(self.listenSocket, addr sockaddrBuffer[0], addressLength)
    if sock != 0 and 0 < self.remoteClientsLength:
      var index = 0'i32
      while true:
        lock(self.remoteClients[int(index)].isActiveMutex)
        if not self.remoteClients[int(index)].isActive:
          self.remoteClients[int(index)].socket = sock

          for k in 0 ..< 16:
            self.remoteClients[int(index)].systemAddress.address[k] = sockaddrBuffer[k]
          if (uint16(sockaddrBuffer[0]) or (uint16(sockaddrBuffer[1]) shl 8)) != 2:
            for k in 16 ..< 28:
              self.remoteClients[int(index)].systemAddress.address[k] = sockaddrBuffer[k]
          setActive(self.remoteClients[int(index)], true)
          unlock(self.remoteClients[int(index)].isActiveMutex)
          tcpQueueAddress(self, self.newIncomingConnections, self.remoteClients[int(index)].systemAddress, 0x461)
          break
        unlock(self.remoteClients[int(index)].isActiveMutex)
        inc index
        if index >= self.remoteClientsLength:
          break
      if index == -1:
        discard libcClose(self.listenSocket)

  if self.remoteClientsLength != 0:
    i = 0
    while true:
      var lost = false
      if self.remoteClients[int(i)].isActive and self.remoteClients[int(i)].socket != 0:
        let fd = self.remoteClients[int(i)].socket
        if tcpFdIsSet(exceptSet, fd):
          tcpQueueAddress(self, self.lostConnections, self.remoteClients[int(i)].systemAddress, 0x49f)
          lost = true
        else:
          if tcpFdIsSet(readSet, fd):
            let n = libcRecv(self.remoteClients[int(i)].socket, buffer, 0x100000, 0)
            if n < 1:
              tcpQueueAddress(self, self.lostConnections, self.remoteClients[int(i)].systemAddress, 0x4cc)
              lost = true
            else:
              lock(self.incomingMessages.memoryPoolMutex)
              let packet = allocate(self.incomingMessages.memoryPool, tcpFile, 0x4b4)
              unlock(self.incomingMessages.memoryPoolMutex)
              construct(packet.systemAddress)
              construct(packet.guid)
              let data = cast[ptr UncheckedArray[uint8]](rakMallocEx(uint32(n) + 1, tcpFile, 0x4b5))
              packet.data = data
              copyMem(data, buffer, int(n))
              data[int(n)] = 0
              packet.length = uint32(n)
              packet.deleteData = true
              assign(packet.systemAddress, self.remoteClients[int(i)].systemAddress)
              push[RakPacket](self.incomingMessages, packet)
          if not lost and tcpFdIsSet(writeSet, fd):
            lock(self.remoteClients[int(i)].outgoingDataMutex)
            let written = getBytesWritten(self.remoteClients[int(i)].outgoingData)
            if written != 0:
              var contiguous = 0'u32
              var sendFrom: pointer
              var sendLength: uint32
              let peeked = peekContiguousBytes(self.remoteClients[int(i)].outgoingData, addr contiguous)
              if contiguous > 0xfffff'u32 or contiguous >= written:
                sendFrom = peeked
                sendLength = contiguous
              else:
                sendLength = written
                if sendLength > 0x100000'u32:
                  sendLength = 0x100000'u32
                discard readBytes(self.remoteClients[int(i)].outgoingData, buffer, sendLength, true)
                sendFrom = buffer
              let sent = libcSend(self.remoteClients[int(i)].socket, sendFrom, sendLength, 0)
              if 0 < sent:
                discard incrementReadOffset(self.remoteClients[int(i)].outgoingData, uint32(sent))
              discard getBytesWritten(self.remoteClients[int(i)].outgoingData)
            unlock(self.remoteClients[int(i)].outgoingDataMutex)
      if lost:
        tcpDeactivate(self.remoteClients[int(i)])

        if uint32(self.remoteClientsLength) <= i:
          break
        continue
      inc i
      if i >= uint32(self.remoteClientsLength):
        break
  true

proc updateTCPInterfaceLoop(T: typedesc[RakNet], a0: pointer): int32 {.impl: "raknettcpinterface_updateTCPInterfaceLoop".} =
  let buffer = cast[ptr char](rakMallocEx(0x100000, tcpFile, 0x3cc))
  discard cast[RakNetTCPInterface](a0).threadRunning.increment()
  var addressLength = 0x80'u32
  var timeout = LibcTimeval(sec: 0, usec: 30000)
  if cast[RakNetTCPInterface](a0).isStarted.value != 0:
    while true:
      timeout.sec = 0
      timeout.usec = 30000
      while tcpInterfaceUpdateStep(cast[RakNetTCPInterface](a0), buffer, timeout, addressLength):
        discard
      RakNet.rakSleep(0x1e)
      if cast[RakNetTCPInterface](a0).isStarted.value == 0:
        break
  discard cast[RakNetTCPInterface](a0).threadRunning.decrement()
  rakFreeEx(buffer, tcpFile, 0x501)
  0

proc deallocatePacket(self: RakNetTCPInterface, a0: ptr RakPacket) {.impl: "raknettcpinterface_deallocatePacket".} =
  if a0 != nil:
    tcpFreePacket(self, a0)

proc socketConnect(self: RakNetTCPInterface, a0: cstring, a1: uint16, a2: uint16, a3: cstring): int32 {.impl: "raknettcpinterface_socketConnect".} =
  var service: array[32, char]
  discard RakNet.itoa(int32(a1), addr service[0], 10)
  var entries: seq[LibcAddrInfo]
  discard libcGetaddrinfoHints(a0, cast[cstring](addr service[0]), 0, int32(a2), 1, 0, entries)
  if entries.len == 0:
    return 0
  let first = entries[0]
  let sock = libcSocket(first.family, first.socktype, first.protocol)
  var bufferSize = 0x40000'i32
  discard libcSetsockopt(sock, 1, 8, addr bufferSize, 4)
  lock(self.blockingSocketListMutex)
  push(self.blockingSocketList, sock, tcpFile, 0)
  unlock(self.blockingSocketListMutex)
  let connected = libcConnect(sock, unsafeAddr first.address[0], first.addressLength)
  if connected == -1:
    lock(self.blockingSocketListMutex)
    let size = self.blockingSocketList.listSize
    var k = 0'u32
    while k < size:
      if self.blockingSocketList.listArray[int(k)] == sock:
        self.blockingSocketList.listSize = size - 1
        self.blockingSocketList.listArray[int(k)] = self.blockingSocketList.listArray[int(size - 1)]
        break
      inc k
    unlock(self.blockingSocketListMutex)
    discard libcClose(sock)
    return 0
  sock

proc connect(self: RakNetTCPInterface, a0: cstring, a1: uint16, a2: bool, a3: uint16, a4: cstring): RakSystemAddress {.impl: "raknettcpinterface_connect".} =
  let self {.cursor.} = self
  result.assign(RakNetTCPInterface.unassignedSystemAddress)
  if self.threadRunning.value == 0:
    return

  var index = 0'i32
  if 0 < self.remoteClientsLength:
    while true:
      lock(self.remoteClients[int(index)].isActiveMutex)
      if not self.remoteClients[int(index)].isActive:
        setActive(self.remoteClients[int(index)], true)
        unlock(self.remoteClients[int(index)].isActiveMutex)
        break
      unlock(self.remoteClients[int(index)].isActiveMutex)
      inc index
      if index >= self.remoteClientsLength:
        break
    if index == -1:
      return
  if not a2:
    let attempt = createShared(TcpConnectionAttempt)
    construct(attempt.systemAddress)
    let ipVersion = if a3 == 2: 4'i32 elif a3 == 10: 6'i32 else: 0'i32
    if attempt.systemAddress.fromStringExplicitPort(a0, a1, ipVersion):
      attempt.systemAddress.systemIndex = uint16(index)
      if a4.isNil:
        attempt.bindAddress[0] = '\0'
      else:
        var k = 0
        while a4[k] != '\0':
          attempt.bindAddress[k] = a4[k]
          inc k
        attempt.bindAddress[k] = '\0'
      attempt.tcp = cast[pointer](self)
      attempt.socketFamily = a3
      let error = RakNetRakThread.create(proc (arg: pointer): pointer {.nimcall, raises: [].} =
        discard RakNet.connectionAttemptLoop(arg)
        nil, attempt, self.threadPriority)
      if error == 0:
        return
    tcpDeactivate(self.remoteClients[int(index)])
    lock(self.failedConnectionAttemptMutex)
    push(self.failedConnectionAttempts, attempt.systemAddress, tcpFile, 0x1a9)
    unlock(self.failedConnectionAttemptMutex)
    deallocShared(attempt)
    return
  var address: RakSystemAddress
  construct(address)
  discard address.fromString(a0, '|', 0)
  address.setPortHostOrder(a1)
  address.systemIndex = uint16(index)
  var host: array[128, char]
  address.toString(false, addr host[0], '|')
  let sock = socketConnect(self, cast[cstring](addr host[0]), a1, a3, nil)
  if sock != 0:
    self.remoteClients[int(index)].socket = sock
    assign(self.remoteClients[int(index)].systemAddress, address)
    lock(self.completedConnectionAttemptMutex)
    push(self.completedConnectionAttempts, self.remoteClients[int(index)].systemAddress, tcpFile, 0x182)
    unlock(self.completedConnectionAttemptMutex)
    result = self.remoteClients[int(index)].systemAddress
    return
  tcpDeactivate(self.remoteClients[int(index)])
  lock(self.failedConnectionAttemptMutex)
  push(self.failedConnectionAttempts, address, tcpFile, 0x178)
  unlock(self.failedConnectionAttemptMutex)

proc connectionAttemptLoop(T: typedesc[RakNet], a0: pointer): int32 {.impl: "raknettcpinterface_connectionAttemptLoop".} =
  let args = cast[ptr TcpConnectionAttempt](a0)
  var address = args.systemAddress
  let family = args.socketFamily

  let tcp = args.tcp
  deallocShared(args)
  var host: array[64, char]
  address.toString(false, addr host[0], '|')
  let port = address.getPort()
  let sock = socketConnect(cast[RakNetTCPInterface](tcp), cast[cstring](addr host[0]), port, family, nil)
  let index = int(address.systemIndex)
  if sock == 0:
    tcpDeactivate(cast[RakNetTCPInterface](tcp).remoteClients[index])
    lock(cast[RakNetTCPInterface](tcp).failedConnectionAttemptMutex)
    push(cast[RakNetTCPInterface](tcp).failedConnectionAttempts, address, tcpFile, 0x3aa)
    unlock(cast[RakNetTCPInterface](tcp).failedConnectionAttemptMutex)
  else:
    cast[RakNetTCPInterface](tcp).remoteClients[index].socket = sock
    assign(cast[RakNetTCPInterface](tcp).remoteClients[index].systemAddress, address)
    if cast[RakNetTCPInterface](tcp).threadRunning.value == 0:
      return 0
    lock(cast[RakNetTCPInterface](tcp).completedConnectionAttemptMutex)
    push(cast[RakNetTCPInterface](tcp).completedConnectionAttempts, address, tcpFile, 0x3b6)
    unlock(cast[RakNetTCPInterface](tcp).completedConnectionAttemptMutex)
  0

proc send(self: RakNetTCPInterface, a0: cstring, a1: uint32, a2: RakSystemAddress, a3: bool) {.impl: "raknettcpinterface_send".} =
  var data = a0
  var length = a1
  discard sendList(self, cast[ptr UncheckedArray[cstring]](addr data), addr length, 1, a2, a3)

proc sendList(self: RakNetTCPInterface, a0: ptr UncheckedArray[cstring], a1: ptr uint32, a2: int32, a3: RakSystemAddress, a4: bool): int32 {.impl: "raknettcpinterface_sendList".} =
  if a0.isNil:
    return 0
  if self.isStarted.value == 0:
    return 0
  let data = a0
  let lengths = cast[ptr UncheckedArray[uint32]](a1)
  let unassigned = a3 == RakNetTCPInterface.unassignedSystemAddress
  if not a4 and unassigned:
    return 0
  if a2 < 1:
    return 0
  var total = 0'u32
  for k in 0 ..< int(a2):
    total = total + lengths[k]
  if total == 0:
    return 0
  if a4:
    if self.remoteClientsLength < 1:
      return 1
    for i in 0 ..< int(self.remoteClientsLength):
      if self.remoteClients[i].systemAddress != a3 and self.remoteClients[i].isActive:
        for k in 0 ..< int(a2):
          lock(self.remoteClients[i].outgoingDataMutex)
          discard writeBytes(self.remoteClients[i].outgoingData, data[k], lengths[k], tcpFile, 0x532)
          unlock(self.remoteClients[i].outgoingDataMutex)
  else:
    var count = self.remoteClientsLength
    if int32(a3.systemIndex) < count:
      if self.remoteClients[int(a3.systemIndex)].systemAddress == a3:
        if a2 < 1:
          return 1
        let index = int(a3.systemIndex)
        if not self.remoteClients[index].isActive:
          return 1
        for k in 0 ..< int(a2):
          lock(self.remoteClients[index].outgoingDataMutex)
          discard writeBytes(self.remoteClients[index].outgoingData, data[k], lengths[k], tcpFile, 0x532)
          unlock(self.remoteClients[index].outgoingDataMutex)
        return 1
      count = self.remoteClientsLength
    if count < 1:
      return 1
    for i in 0 ..< int(count):
      if self.remoteClients[i].systemAddress == a3 and self.remoteClients[i].isActive:
        for k in 0 ..< int(a2):
          lock(self.remoteClients[i].outgoingDataMutex)
          discard writeBytes(self.remoteClients[i].outgoingData, data[k], lengths[k], tcpFile, 0x532)
          unlock(self.remoteClients[i].outgoingDataMutex)
  1

proc receiveHasPackets(self: RakNetTCPInterface): bool {.impl: "raknettcpinterface_receiveHasPackets".} =
  if self.headPush.head != self.headPush.tail:
    return true
  lock(self.incomingMessages.queueMutex)
  let head = self.incomingMessages.queue.head
  let tail = self.incomingMessages.queue.tail
  unlock(self.incomingMessages.queueMutex)
  if head != tail:
    return true
  self.tailPush.head != self.tailPush.tail

proc receiveInt(self: RakNetTCPInterface): ptr RakPacket {.impl: "raknettcpinterface_receiveInt".} =
  if self.isStarted.value == 0:
    return nil
  if self.headPush.head == self.headPush.tail:
    if self.incomingMessages.queue.head != self.incomingMessages.queue.tail:
      lock(self.incomingMessages.queueMutex)
      if self.incomingMessages.queue.head == self.incomingMessages.queue.tail:
        unlock(self.incomingMessages.queueMutex)
      else:
        let packet = self.incomingMessages.queue.pop()
        unlock(self.incomingMessages.queueMutex)
        if packet != nil:
          return packet
    if self.tailPush.head == self.tailPush.tail:
      return nil
    return self.tailPush.pop()
  self.headPush.pop()

proc receive(self: RakNetTCPInterface): ptr RakPacket {.impl: "raknettcpinterface_receive".} =
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    self.messageHandlerList[i].update()
    inc i
  let packet = receiveInt(self)
  if packet == nil:
    return nil
  i = 0
  while i < self.messageHandlerList.listSize:
    let verdict = self.messageHandlerList[i].onReceive(packet)
    if verdict == 2:
      return nil
    if verdict == 0:
      tcpFreePacket(self, packet)
      return nil
    inc i
  packet

proc attachPlugin(self: RakNetTCPInterface, a0: RakNetPluginInterface2) {.impl: "raknettcpinterface_attachPlugin".} =
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    if self.messageHandlerList[i] == a0:
      return
    inc i
  insert(self.messageHandlerList, a0, tcpFile, 0)
  a0.setTCPInterface(self)
  a0.onAttach()

proc detachPlugin(self: RakNetTCPInterface, a0: RakNetPluginInterface2) {.impl: "raknettcpinterface_detachPlugin".} =
  if a0 == nil or self.messageHandlerList.listSize == 0:
    return
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    if self.messageHandlerList[i] == a0:
      a0.onDetach()
      let size = self.messageHandlerList.listSize
      self.messageHandlerList.listArray[int(i)] = self.messageHandlerList.listArray[int(size - 1)]

      reset(self.messageHandlerList.listArray[int(size - 1)])
      self.messageHandlerList.listSize = size - 1
      a0.setTCPInterface(nil)
      return
    inc i

proc closeConnection(self: RakNetTCPInterface, a0: RakSystemAddress) {.impl: "raknettcpinterface_closeConnection".} =
  if self.isStarted.value == 0:
    return
  if a0 == RakNetTCPInterface.unassignedSystemAddress:
    return
  var i = 0'u32
  while i < self.messageHandlerList.listSize:
    self.messageHandlerList[i].onClosedConnection(a0, RakNetTCPInterface.unassignedRakNetGuid, RakNetPI2_LostConnectionReason(0))
    inc i
  var count = self.remoteClientsLength
  if int32(a0.systemIndex) < count:
    if self.remoteClients[int(a0.systemIndex)].systemAddress == a0:
      lock(self.remoteClients[int(a0.systemIndex)].isActiveMutex)
      setActive(self.remoteClients[int(a0.systemIndex)], false)
      unlock(self.remoteClients[int(a0.systemIndex)].isActiveMutex)
      return
    count = self.remoteClientsLength
  if 0 < count:
    var k = 0'i32
    while k < self.remoteClientsLength:
      lock(self.remoteClients[int(k)].isActiveMutex)
      if self.remoteClients[int(k)].isActive and self.remoteClients[int(k)].systemAddress == a0:

        setActive(self.remoteClients[int(a0.systemIndex)], false)
        unlock(self.remoteClients[int(k)].isActiveMutex)
        return
      unlock(self.remoteClients[int(k)].isActiveMutex)
      inc k

proc allocatePacket(self: RakNetTCPInterface, a0: uint32): ptr RakPacket {.impl: "raknettcpinterface_allocatePacket".} =
  let packet = createShared(RakPacket)
  construct(packet.systemAddress)
  construct(packet.guid)
  packet.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(a0, tcpFile, 0x288))
  packet.length = a0
  packet.bitSize = a0 shl 3
  packet.deleteData = false
  packet.guid = RakNetTCPInterface.unassignedRakNetGuid
  packet.systemAddress.assign(RakNetTCPInterface.unassignedSystemAddress)
  packet.systemAddress.systemIndex = 0xffff'u16
  packet

proc pushBackPacket(self: RakNetTCPInterface, a0: ptr RakPacket, a1: bool) {.impl: "raknettcpinterface_pushBackPacket".} =
  if a1:
    push(self.headPush, a0, tcpFile, 0x294)
  else:
    push(self.tailPush, a0, tcpFile, 0x296)

proc wasStarted(self: RakNetTCPInterface): bool {.impl: "raknettcpinterface_wasStarted".} =
  self.threadRunning.value != 0

proc hasCompletedConnectionAttempt(self: RakNetTCPInterface): RakSystemAddress {.impl: "raknettcpinterface_hasCompletedConnectionAttempt".} =
  result = RakNetTCPInterface.unassignedSystemAddress
  lock(self.completedConnectionAttemptMutex)
  if self.completedConnectionAttempts.head != self.completedConnectionAttempts.tail:
    let popped = self.completedConnectionAttempts.pop()
    assign(result, popped)
  unlock(self.completedConnectionAttemptMutex)
  if result != RakNetTCPInterface.unassignedSystemAddress:
    var i = 0'u32
    while i < self.messageHandlerList.listSize:
      self.messageHandlerList[i].onNewConnection(result, RakNetTCPInterface.unassignedRakNetGuid, true)
      inc i

proc hasFailedConnectionAttempt(self: RakNetTCPInterface): RakSystemAddress {.impl: "raknettcpinterface_hasFailedConnectionAttempt".} =
  result = RakNetTCPInterface.unassignedSystemAddress
  lock(self.failedConnectionAttemptMutex)
  if self.failedConnectionAttempts.head != self.failedConnectionAttempts.tail:
    let popped = self.failedConnectionAttempts.pop()
    assign(result, popped)
  unlock(self.failedConnectionAttemptMutex)
  if result != RakNetTCPInterface.unassignedSystemAddress:
    var i = 0'u32
    while i < self.messageHandlerList.listSize:
      var packet: RakPacket
      construct(packet.systemAddress)
      construct(packet.guid)
      assign(packet.systemAddress, result)
      packet.length = 0
      packet.bitSize = 0
      packet.data = nil
      self.messageHandlerList[i].onFailedConnectionAttempt(addr packet, RakNetPI2_FailedConnectionAttemptReason(0))
      inc i

proc hasNewIncomingConnection(self: RakNetTCPInterface): RakSystemAddress {.impl: "raknettcpinterface_hasNewIncomingConnection".} =
  var address: RakSystemAddress
  construct(address)
  if self.newIncomingConnections.queue.head != self.newIncomingConnections.queue.tail:
    lock(self.newIncomingConnections.queueMutex)
    if self.newIncomingConnections.queue.head == self.newIncomingConnections.queue.tail:
      unlock(self.newIncomingConnections.queueMutex)
    else:
      let popped = self.newIncomingConnections.queue.pop()
      unlock(self.newIncomingConnections.queueMutex)
      if popped != nil:
        assign(address, popped[])
        lock(self.newIncomingConnections.memoryPoolMutex)
        release(self.newIncomingConnections.memoryPool, popped, tcpFile, 0x2cc)
        unlock(self.newIncomingConnections.memoryPoolMutex)
        var i = 0'u32
        while i < self.messageHandlerList.listSize:
          self.messageHandlerList[i].onNewConnection(address, RakNetTCPInterface.unassignedRakNetGuid, true)
          inc i

        return popped[]
  result = RakNetTCPInterface.unassignedSystemAddress

proc hasLostConnection(self: RakNetTCPInterface): RakSystemAddress {.impl: "raknettcpinterface_hasLostConnection".} =
  var address: RakSystemAddress
  construct(address)
  if self.lostConnections.queue.head != self.lostConnections.queue.tail:
    lock(self.lostConnections.queueMutex)
    if self.lostConnections.queue.head == self.lostConnections.queue.tail:
      unlock(self.lostConnections.queueMutex)
    else:
      let popped = self.lostConnections.queue.pop()
      unlock(self.lostConnections.queueMutex)
      if popped != nil:
        assign(address, popped[])
        lock(self.lostConnections.memoryPoolMutex)
        release(self.lostConnections.memoryPool, popped, tcpFile, 0x2e0)
        unlock(self.lostConnections.memoryPoolMutex)
        var i = 0'u32
        while i < self.messageHandlerList.listSize:
          self.messageHandlerList[i].onClosedConnection(address, RakNetTCPInterface.unassignedRakNetGuid, RakNetPI2_LostConnectionReason(1))
          inc i
        return popped[]
  result = RakNetTCPInterface.unassignedSystemAddress

proc getConnectionList(self: RakNetTCPInterface, a0: ptr RakSystemAddress, a1: ptr uint16) {.impl: "raknettcpinterface_getConnectionList".} =
  var count = 0'u16
  var i = 0'i32
  if 0 < self.remoteClientsLength:
    let limit = a1[]
    while i < self.remoteClientsLength:
      if self.remoteClients[int(i)].isActive:
        if uint32(count) < uint32(limit):
          assign(cast[ptr UncheckedArray[RakSystemAddress]](a0)[int(count)], self.remoteClients[int(i)].systemAddress)
        inc count
      inc i
  a1[] = count

proc getConnectionCount(self: RakNetTCPInterface): int16 {.impl: "raknettcpinterface_getConnectionCount".} =
  var i = 0'i32
  while i < self.remoteClientsLength:
    result = result + int16(self.remoteClients[int(i)].isActive)
    inc i

proc getOutgoingDataBufferSize(self: RakNetTCPInterface, a0: RakSystemAddress): uint32 {.impl: "raknettcpinterface_getOutgoingDataBufferSize".} =
  var count = self.remoteClientsLength
  if int32(a0.systemIndex) < count:
    let index = int(a0.systemIndex)
    if self.remoteClients[index].isActive:
      if self.remoteClients[index].systemAddress == a0:
        lock(self.remoteClients[index].outgoingDataMutex)
        let size = getBytesWritten(self.remoteClients[index].outgoingData)
        unlock(self.remoteClients[index].outgoingDataMutex)
        return size
      count = self.remoteClientsLength
  var total = 0'u32
  var i = 0'i32
  while i < count:
    if self.remoteClients[int(i)].isActive and self.remoteClients[int(i)].systemAddress == a0:
      lock(self.remoteClients[int(i)].outgoingDataMutex)
      total = total + getBytesWritten(self.remoteClients[int(i)].outgoingData)
      unlock(self.remoteClients[int(i)].outgoingDataMutex)
    inc i
  total
