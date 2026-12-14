import api

proc guidText(dst: ptr UncheckedArray[char], g: RakNetGuid) =
  let text = if g.g == 0xffffffffffffffff'u64: "UNASSIGNED_RAKNET_GUID" else: $g.g
  for i in 0 ..< text.len:
    dst[i] = text[i]
  dst[text.len] = '\0'

proc `!=`(self: RakNetGuid, a0: RakNetGuid): bool {.impl: "raknetraknetguid_operator".} =
  self.g != a0.g

proc toUint32(T: typedesc[RakNetGuid], a0: RakNetGuid): uint32 {.impl: "raknetraknetguid_toUint32".} =
  uint32(a0.g shr 32) xor uint32(a0.g and 0xffffffff'u64)

proc toString(self: RakNetGuid): ptr char {.impl: "raknetraknetguid_toString".} =
  let at = RakNetGuid.toStringIndex
  RakNetGuid.toStringIndex = at + 1
  let buffer = cast[ptr UncheckedArray[char]](addr RakNetGuid.toStringBuffers[int(at and 7)][0])
  guidText(buffer, self)
  cast[ptr char](buffer)

proc toString(self: RakNetGuid, a0: ptr char) {.impl: "raknetraknetguid_toStringV2".} =
  guidText(cast[ptr UncheckedArray[char]](a0), self)

proc construct(self: var RakNetGuid) {.impl: "raknetraknetguid_construct".} =
  self.g = 0xffffffffffffffff'u64
  self.systemIndex = 0xffff

proc `==`(self: RakNetGuid, a0: RakNetGuid): bool {.impl: "raknetraknetguid_operatorV2".} =
  self.g == a0.g

proc `>`(self: RakNetGuid, a0: RakNetGuid): bool {.impl: "raknetraknetguid_operatorV3".} =
  a0.g < self.g

proc `<`(self: RakNetGuid, a0: RakNetGuid): bool {.impl: "raknetraknetguid_operatorV4".} =
  self.g < a0.g

proc fromString(self: var RakNetGuid, a0: cstring): bool {.impl: "raknetraknetguid_fromString".} =
  if a0.isNil:
    return false

  let s = cast[ptr UncheckedArray[char]](a0)
  var i = 0
  while s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var negative = false
  if s[i] == '-':
    negative = true
    inc i
  elif s[i] == '+':
    inc i
  var value = 0'u64
  var overflow = false
  while s[i] in {'0' .. '9'}:
    let digit = uint64(ord(s[i]) - ord('0'))
    if value > (0xffffffffffffffff'u64 - digit) div 10:
      overflow = true
    value = value * 10 + digit
    inc i
  if overflow:
    value = 0xffffffffffffffff'u64
  elif negative:
    value = 0'u64 - value
  self.g = value
  true
