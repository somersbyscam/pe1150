import api

proc htons(value: uint16): uint16 =
  (value shl 8) or (value shr 8)

proc construct(self: var DebugUdpProxy, host: string, port: uint16) {.impl: "debugudpproxy_construct".} =
  self.host = host
  self.port = port
  self.latency = 0
  self.bandwidth = 0
  self.loss = 0
  construct(self.random)
  self.latency = 0
  self.socket = 0
  self.thread = 0
  self.incoming.setLen(0)
  self.outgoing.setLen(0)
  self.incomingBytes = default(array[10, int32])
  self.outgoingBytes = default(array[10, int32])
  self.slot = 0
  self.serverAddress = default(DebugUdpProxySockaddr)
  self.clientAddress = default(DebugUdpProxySockaddr)
  self.bandwidth = 0x7fffffff
  self.loss = 0
  var address: RakSystemAddress
  construct(address)
  discard address.fromString(cstring(host), '|', 0)
  self.serverAddress.family = 2
  self.serverAddress.address = libcInetAddr($cast[cstring](address.toString(false, '|')))
  self.serverAddress.port = htons(self.port)
  self.clientAddress.address = libcInetAddr("127.0.0.1")
  self.start()

proc setQuality(self: var DebugUdpProxy, quality: DevConnectionQuality) {.impl: "debugudpproxy_setQuality".} =
  case int32(quality)
  of 1:
    self.latency = 100
    self.bandwidth = 15000000
    self.loss = cast[float32](0x3c23d70a'u32)
  of 2:
    self.latency = 200
    self.bandwidth = 1500000
    self.loss = cast[float32](0x3ca3d70a'u32)
  of 3:
    self.latency = 350
    self.bandwidth = 400000
    self.loss = cast[float32](0x3cf5c28f'u32)
  of 4:
    self.latency = 500
    self.bandwidth = 200000
    self.loss = cast[float32](0x3d23d70a'u32)
  else:
    self.latency = 0
    self.bandwidth = 0x7fffffff
    self.loss = 0

proc start(self: var DebugUdpProxy) {.impl: "debugudpproxy_start".} =
  discard threadAtomicXchg8(addr self.running, 1)
  self.socket = libcSocket(2, 2, 0)
  var bindAddress = DebugUdpProxySockaddr(family: 2, port: htons(0x303a'u16))
  bindAddress.address = libcInetAddr("0.0.0.0")
  discard libcBind(self.socket, addr bindAddress, 16)
  var timeout: array[2, int32] = [0'i32, 1'i32]
  discard libcSetsockopt(self.socket, 1, 0x14, addr timeout[0], 8)
  let owner = addr self
  let started = threadStart(proc () {.closure, raises: [].} =
    owner[].routingLoop()
  )
  if self.thread != 0:
    raiseAssert("std::terminate, the old thread is still joinable")
  self.thread = started

proc destruct(self: var DebugUdpProxy) {.impl: "debugudpproxy_destruct".} =
  discard threadAtomicXchg8(addr self.running, 0)
  if self.thread != 0:
    threadJoin(self.thread)
    self.thread = 0
  discard libcClose(self.socket)
  self.socket = 0
  self.incoming.setLen(0)
  self.outgoing.setLen(0)

proc stop(self: var DebugUdpProxy) {.impl: "debugudpproxy_stop".} =
  discard threadAtomicXchg8(addr self.running, 0)
  if self.thread != 0:
    threadJoin(self.thread)
    self.thread = 0
  discard libcClose(self.socket)
  self.socket = 0

proc getHost(self: DebugUdpProxy): string {.impl: "debugudpproxy_getHost".} =
  "127.0.0.1"

proc getPort(self: DebugUdpProxy): uint16 {.impl: "debugudpproxy_getPort".} =
  0x303a

proc receiveOne(self: var DebugUdpProxy) =
  var buffer: array[2000, uint8]
  var from0: DebugUdpProxySockaddr
  var fromLength = 16'u32
  let received = libcRecvfrom(self.socket, addr buffer[0], 2000, 0, addr from0, fromLength)
  if 0 < received:
    if from0.address == self.serverAddress.address and from0.port == self.serverAddress.port:
      self.addIncomingPacket(addr buffer[0], received)
    elif from0.address == self.clientAddress.address:
      self.clientAddress = from0
      self.addOutgoingPacket(addr buffer[0], received)

proc routingLoop(self: var DebugUdpProxy) {.impl: "debugudpproxy_routingLoop".} =
  if self.running:
    while true:
      self.receiveOne()
      self.sendDelayedPackets()
      sleepMs(1)
      if not self.running:
        break

proc readNewPackets(self: var DebugUdpProxy) {.impl: "debugudpproxy_readNewPackets".} =
  self.receiveOne()

proc sendDueFrom(self: var DebugUdpProxy, packets: var seq[DebugUdpProxyDelayedPacket], address: DebugUdpProxySockaddr, now: int64) =
  while packets.len != 0:
    if now - packets[0].release < 0:
      break
    var target = address
    discard libcSendto(self.socket, addr packets[0].data[0], uint32(packets[0].length), 0, addr target, 16)
    packets.delete(0)

proc sendDelayedPackets(self: var DebugUdpProxy) {.impl: "debugudpproxy_sendDelayedPackets".} =
  let now = systemClockNowNs()
  let clientAddress = self.clientAddress
  let serverAddress = self.serverAddress
  self.sendDueFrom(self.incoming, clientAddress, now)
  self.sendDueFrom(self.outgoing, serverAddress, now)
  let slot = int32((now div 100000000'i64) mod 10'i64)
  if slot != self.slot:
    self.incomingBytes[slot] = 0
    self.outgoingBytes[slot] = 0
    self.slot = slot

proc doTransfer(self: var DebugUdpProxy, a0: int32, a1: var array[10, int32]): DebugUdpProxyTransfer {.impl: "debugudpproxy_doTransfer".} =
  var sum = 0'i32
  for i in 0 ..< 10:
    sum = sum +% a1[i]
  let sized = float32(a0) * cast[float32](0x3a2fb322'u32)
  let drawn = self.random.genrand_int32()
  let chance = float32(float64(drawn) * 2.3283064365386963e-10)
  if not (chance >= sized * self.loss) or sum >= self.bandwidth div 10:
    result.release = 0
    result.skip = true
    return
  let now = systemClockNowNs()
  a1[self.slot] = a1[self.slot] +% a0
  result.release = int64(self.latency div 2) * 1000000'i64 + now
  result.skip = false

proc queuePacket(self: var DebugUdpProxy, data: pointer, size: int32, counters: var array[10, int32], packets: var seq[DebugUdpProxyDelayedPacket]) =
  let transfer = self.doTransfer(size, counters)
  if not transfer.skip:
    var packet: DebugUdpProxyDelayedPacket
    copyMem(addr packet.data[0], data, int(size))
    packet.length = size
    packet.release = transfer.release
    packets.add packet

proc addIncomingPacket(self: var DebugUdpProxy, data: pointer, size: int32) {.impl: "debugudpproxy_addIncomingPacket".} =
  self.queuePacket(data, size, self.incomingBytes, self.incoming)

proc addOutgoingPacket(self: var DebugUdpProxy, data: pointer, size: int32) {.impl: "debugudpproxy_addOutgoingPacket".} =
  self.queuePacket(data, size, self.outgoingBytes, self.outgoing)

proc sendPacket(self: var DebugUdpProxy, packet: DebugUdpProxyDelayedPacket, address: DebugUdpProxySockaddr) {.impl: "debugudpproxy_sendPacket".} =
  var target = address
  var data = packet
  discard libcSendto(self.socket, addr data.data[0], uint32(data.length), 0, addr target, 16)
