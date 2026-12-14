import api

proc construct(self: var RakPeerHelper, ipSupport: NetworkHandler) {.impl: "rakpeerhelper_construct".} =
  self.result = 0xb
  self.ipSupport = ipSupport
  self.ipv4Index = -1
  self.ipv6Index = -1
  self.boundPorts = [0'u16, 0'u16]

proc peerStartup(self: var RakPeerHelper, peer: RakNetRakPeerInterface, maxConnections: int32, port: uint16, portv6: uint16): int32 {.impl: "rakpeerhelper_peerStartup".} =
  if peer == nil:
    return 0xb

  var desc: array[2, RakSocketDescriptor]
  construct(desc[0], port, nil)
  construct(desc[1], portv6, nil)
  var port = port
  var portv6 = portv6
  if self.ipv4Index >= 0:
    port = self.boundPorts[self.ipv4Index]
  if self.ipv6Index >= 0:
    portv6 = self.boundPorts[self.ipv6Index]
  desc[0].port = port
  desc[1].port = portv6
  self.ipv4Index = 0
  self.ipv6Index = 1
  desc[0].socketFamily = 2
  desc[1].socketFamily = 10
  let threadPriority = -99999'i32
  let max = uint32(maxConnections)
  var count = 2'i32
  var r = 0'i32
  template startup(n: int32) =
    r = peer.startup(max, addr desc[0], uint32(n), threadPriority)
    self.result = r
  template ipv6Only() =
    desc[self.ipv4Index] = desc[self.ipv6Index]
    self.ipv4Index = -1
    self.ipv6Index = 0
  if self.ipSupport.useIPv6Only():
    ipv6Only()
    startup(1)
    count = 1
  else:
    startup(2)
    if r == 5:
      desc[self.ipv6Index].port = 0
      startup(2)
    elif r == 4:
      startup(1)
      if r == 4:
        ipv6Only()
        startup(1)
      else:
        self.ipv6Index = -1
      count = 1
  if r == 5:
    for i in 0 ..< count:
      desc[i].port = 0
    startup(count)
  if r <= 1 and r >= 0:
    for i in 0 ..< count:
      self.boundPorts[i] = peer.getMyBoundAddress(i).debugPort
  self.result

proc isIPv4Supported(self: RakPeerHelper): bool {.impl: "rakpeerhelper_isIPv4Supported".} =
  self.ipv4Index > -1

proc isIPv6Supported(self: RakPeerHelper): bool {.impl: "rakpeerhelper_isIPv6Supported".} =
  self.ipv6Index > -1

proc resetToIPv6Only(self: var RakPeerHelper, descriptor: ptr UncheckedArray[RakSocketDescriptor], count: var int32) {.impl: "rakpeerhelper_resetToIPv6Only".} =
  descriptor[self.ipv4Index] = descriptor[self.ipv6Index]
  self.ipv4Index = -1
  self.ipv6Index = 0
  count = 1

proc getIPv4BoundPort(self: RakPeerHelper): uint16 {.impl: "rakpeerhelper_getIPv4BoundPort".} =
  if self.ipv4Index > -1: self.boundPorts[self.ipv4Index] else: 0xffff'u16

proc getIPv6BoundPort(self: RakPeerHelper): uint16 {.impl: "rakpeerhelper_getIPv6BoundPort".} =
  if self.ipv6Index > -1: self.boundPorts[self.ipv6Index] else: 0xffff'u16

proc getResult(self: RakPeerHelper): int32 {.impl: "rakpeerhelper_getResult".} =
  self.result

proc getIPv4ConnectionIndex(self: RakPeerHelper): int32 {.impl: "rakpeerhelper_getIPv4ConnectionIndex".} =
  self.ipv4Index

proc getIPv6ConnectionIndex(self: RakPeerHelper): int32 {.impl: "rakpeerhelper_getIPv6ConnectionIndex".} =
  self.ipv6Index

proc getConnectionIndex(self: RakPeerHelper, info: SocialGameConnectionInfo): int32 {.impl: "rakpeerhelper_getConnectionIndex".} =
  if info.connectionType != 2 or self.ipv6Index < 0:
    return self.ipv4Index
  self.ipv6Index
