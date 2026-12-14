import api

proc construct(self: var VisibilityNode, empty: bool) {.impl: "visibilitynode_construct".} =
  for i in 0 .. 5:
    self.faces[i] = 0
  if empty:
    for i in 0 .. 5:
      self.faces[i] = 0xff

proc setEmpty(self: var VisibilityNode) {.impl: "visibilitynode_setEmpty".} =
  for i in 0 .. 5:
    self.faces[i] = 0xff

proc connect(self: var VisibilityNode, mask: ByteMask) {.impl: "visibilitynode_connect".} =
  if mask.bits != 0:
    for face in 0'i8 .. 5'i8:
      if (mask.bits and uint8(1 shl int(face))) != 0:
        self.connect(face, mask)

proc connect(self: var VisibilityNode, face: int8, mask: ByteMask) {.impl: "visibilitynode_connectV2".} =
  let bit = uint8((1 shl int(face and 0x1f)) and 0xff)
  for other in 0 .. 5:
    if other != int(face) and (mask.bits and uint8(1 shl other)) != 0:
      self.faces[face] = self.faces[face] or uint8(1 shl other)
      self.faces[other] = self.faces[other] or bit

proc connect(self: var VisibilityNode, a: int8, b: int8) {.impl: "visibilitynode_connectV3".} =
  if a != b:
    self.faces[a] = self.faces[a] or uint8((1 shl int(b and 0x1f)) and 0xff)
    self.faces[b] = self.faces[b] or uint8((1 shl int(a and 0x1f)) and 0xff)

proc `from`(self: VisibilityNode, face: int8): ByteMask {.impl: "visibilitynode_from".} =
  ByteMask(bits: self.faces[face])
