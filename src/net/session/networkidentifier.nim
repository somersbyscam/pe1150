import api

proc resetFields(self: var NetworkIdentifier) =
  self = NetworkIdentifier(guid: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16)

proc readGuid(self: var NetworkIdentifier, guid: ptr RakNetGuid) =
  self.guid = guid.g
  self.systemIndex = guid.systemIndex

proc readSystemAddress(self: var NetworkIdentifier, address: pointer) =
  copyMem(addr self.sock.data[0], address, 128)

proc construct(self: var NetworkIdentifier, guid: ptr RakNetGuid) {.impl: "networkidentifier_construct".} =
  self.resetFields()
  self.readGuid(guid)
  self.idType = 0

proc init(self: var NetworkIdentifier, guid: ptr RakNetGuid) {.impl: "networkidentifier_init".} =
  self.readGuid(guid)
  self.idType = 0

proc construct2(self: var NetworkIdentifier, addressOrGuid: ptr RakAddressOrGuid) {.impl: "networkidentifier_construct2".} =
  self.resetFields()

  if addressOrGuid.rakNetGuid.g == 0xffffffffffffffff'u64:
    self.readSystemAddress(addr addressOrGuid.systemAddress)
    self.idType = 2
  else:
    self.readGuid(addr addressOrGuid.rakNetGuid)
    self.idType = 0

proc init2(self: var NetworkIdentifier, address: ptr RakSystemAddress) {.impl: "networkidentifier_init2".} =
  self.readSystemAddress(address)
  self.idType = 2

proc init(self: var NetworkIdentifier, address: Kernel_sockaddr_storage, family: int32) {.impl: "networkidentifier_initV2".} =
  self.sock = address
  self.idType = if family == 2: 1'i32 else: int32(ord(family != 10)) or 2

proc construct3(self: var NetworkIdentifier, address: ptr RakSystemAddress) {.impl: "networkidentifier_construct3".} =
  self.resetFields()
  self.readSystemAddress(address)
  self.idType = 2

proc construct(self: var NetworkIdentifier, address: string, port: uint16) {.impl: "networkidentifier_constructV2".} =
  self.resetFields()
  var raw: array[128, uint8]

  if libcInetPton(10, address, addr raw[0]) == 1:
    raw[2] = uint8(port and 0xff)
    raw[3] = uint8(port shr 8)
    copyMem(addr self.sock.data[0], addr raw[0], 128)
    self.idType = 2
  elif libcInetPton(2, address, addr raw[0]) == 1:
    raw[2] = uint8(port and 0xff)
    raw[3] = uint8(port shr 8)
    copyMem(addr self.sock.data[0], addr raw[0], 128)
    self.idType = 1
  else:
    self.idType = 3

proc construct4(self: var NetworkIdentifier, address: pointer) {.impl: "networkidentifier_construct4".} =
  self.resetFields()
  self.readSystemAddress(address)
  self.idType = 1

proc construct5(self: var NetworkIdentifier, address: pointer) {.impl: "networkidentifier_construct5".} =
  self.resetFields()
  self.readSystemAddress(address)
  self.idType = 2

proc sockWord(self: NetworkIdentifier, off: int): uint32 =
  let o = off - 0xc
  uint32(self.sock.data[o]) or (uint32(self.sock.data[o + 1]) shl 8) or
    (uint32(self.sock.data[o + 2]) shl 16) or (uint32(self.sock.data[o + 3]) shl 24)

proc sockRangeEq(a, b: NetworkIdentifier, off, len: int): bool =
  for i in 0 ..< len:
    if a.sock.data[off - 0xc + i] != b.sock.data[off - 0xc + i]:
      return false
  true

proc hashMix(h, w: uint32): uint32 =
  ((h shr 2) + 0x9e3779b9'u32 + (h * 0x40'u32) + w) xor h

proc getHash(self: NetworkIdentifier): uint32 {.impl: "networkidentifier_getHash".} =
  case self.idType
  of 0:
    uint32((self.guid shr 32) xor (self.guid and 0xffffffff'u64))
  of 2:
    var h = uint32(self.getPort()) + 0x9e3779b9'u32
    h = hashMix(h, self.sockWord(0x14))
    h = hashMix(h, self.sockWord(0x18))
    h = hashMix(h, self.sockWord(0x1c))
    hashMix(h, self.sockWord(0x20))
  of 1:
    let h = uint32(self.getPort()) + 0x9e3779b9'u32
    hashMix(h, self.sockWord(0x10))
  else:
    0'u32

proc getAddress(self: NetworkIdentifier): string {.impl: "networkidentifier_getAddress".} =
  let family = int32(uint16(self.sock.data[0]) or (uint16(self.sock.data[1]) shl 8))
  if self.idType == 2:
    if not libcInetNtop(family, unsafeAddr self.sock.data[8], 0x2f'u32, result):
      result = "::"
  elif self.idType == 1:
    if not libcInetNtop(family, unsafeAddr self.sock.data[4], 0x11'u32, result):
      result = "0.0.0.0"
  else:
    result = ""

proc getPort(self: NetworkIdentifier): uint16 {.impl: "networkidentifier_getPort".} =
  if self.idType == 1 or self.idType == 2:
    return uint16(self.sock.data[2]) or (uint16(self.sock.data[3]) shl 8)
  0

proc toString(self: NetworkIdentifier): string {.impl: "networkidentifier_toString".} =
  case self.idType
  of 0:

    result = "raknet:"
    if self.guid == 0xffffffffffffffff'u64:
      result.add "UNASSIGNED_RAKNET_GUID"
    else:
      result.add $self.guid
  of 1:
    result = "address:" & self.getAddress() & ":" & $self.getPort()
  of 2:
    result = "address6:" & self.getAddress() & ":" & $self.getPort()
  of 3:
    result = "generic:"
  else:
    discard

proc equalsTypeData(self: NetworkIdentifier, other: NetworkIdentifier): bool {.impl: "networkidentifier_equalsTypeData".} =
  case self.idType
  of 0:
    self.guid == other.guid
  of 1:
    sockRangeEq(self, other, 0xe, 2) and sockRangeEq(self, other, 0x10, 4)
  of 2:
    sockRangeEq(self, other, 0xe, 2) and sockRangeEq(self, other, 0x14, 16)
  of 3:
    true
  else:
    false

proc isUnassigned(self: NetworkIdentifier): bool {.impl: "networkidentifier_isUnassigned".} =
  case self.idType
  of 0:
    self.guid == 0xffffffffffffffff'u64
  of 1:
    self.getAddress() == "0.0.0.0"
  of 2:
    self.getAddress() == "::"
  of 3:
    true
  else:
    false
