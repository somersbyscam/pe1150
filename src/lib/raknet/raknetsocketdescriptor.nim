import api

proc construct(self: var RakSocketDescriptor) {.impl: "raknetsocketdescriptor_construct".} =
  self.unk24[8] = 1
  self.port = 0
  self.hostAddress[0] = '\0'
  self.unk24[0] = 0
  self.unk24[1] = 0
  self.unk24[12] = 0
  self.unk24[13] = 0
  self.unk24[14] = 0
  self.unk24[15] = 0
  self.socketFamily = 2

proc construct(self: var RakSocketDescriptor, a0: uint16, a1: cstring) {.impl: "raknetsocketdescriptor_constructV2".} =
  self.unk24[8] = 1
  self.unk24[0] = 0
  self.unk24[1] = 0
  self.port = a0
  if a1.isNil:
    self.hostAddress[0] = '\0'
  else:

    let src = cast[ptr UncheckedArray[char]](a1)
    let dst = cast[ptr UncheckedArray[char]](addr self.hostAddress[0])
    var i = 0
    while true:
      dst[i] = src[i]
      if src[i] == '\0':
        break
      inc i
  self.unk24[12] = 0
  self.unk24[13] = 0
  self.unk24[14] = 0
  self.unk24[15] = 0
  self.socketFamily = 2
