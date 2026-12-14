import api

proc construct(self: var RakAddressOrGuid, a0: ptr RakPacket) {.impl: "raknetaddressorguid_construct".} =
  self.rakNetGuid.g = a0.guid.g
  self.rakNetGuid.systemIndex = a0.guid.systemIndex
  self.systemAddress.address = a0.systemAddress.address
  self.systemAddress.systemIndex = a0.systemAddress.systemIndex
  self.systemAddress.debugPort = a0.systemAddress.debugPort

proc toInteger(T: typedesc[RakAddressOrGuid], a0: RakAddressOrGuid): uint32 {.impl: "raknetaddressorguid_toInteger".} =
  if a0.rakNetGuid.g == 0xffffffffffffffff'u64:
    var h = sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.systemAddress.address[2]), 2, 2)
    if rakAddrU16(a0.systemAddress, 0) == 2:
      h = sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.systemAddress.address[4]), 4, h)
    else:
      h = sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.systemAddress.address[8]), 0x10, h)
    return h
  uint32(a0.rakNetGuid.g shr 32) xor uint32(a0.rakNetGuid.g and 0xffffffff'u64)

proc toString(self: RakAddressOrGuid, a0: bool): ptr char {.impl: "raknetaddressorguid_toString".} =
  if self.rakNetGuid.g == 0xffffffffffffffff'u64:
    let at = RakSystemAddress.toStringIndex
    RakSystemAddress.toStringIndex = at + 1
    let buffer = cast[ptr char](addr RakSystemAddress.toStringBuffers[int(at and 7)][0])
    toString_New(self.systemAddress, a0, buffer, '|')
    return buffer
  let at = RakNetGuid.toStringIndex
  RakNetGuid.toStringIndex = at + 1
  let buffer = cast[ptr UncheckedArray[char]](addr RakNetGuid.toStringBuffers[int(at and 7)][0])
  let text = $self.rakNetGuid.g
  for i in 0 ..< text.len:
    buffer[i] = text[i]
  buffer[text.len] = '\0'
  cast[ptr char](buffer)

proc toString(self: RakAddressOrGuid, a0: bool, a1: ptr char) {.impl: "raknetaddressorguid_toStringV2".} =
  if self.rakNetGuid.g == 0xffffffffffffffff'u64:
    toString_New(self.systemAddress, a0, a1, '|')
    return
  let buffer = cast[ptr UncheckedArray[char]](a1)
  let text = $self.rakNetGuid.g
  for i in 0 ..< text.len:
    buffer[i] = text[i]
  buffer[text.len] = '\0'
