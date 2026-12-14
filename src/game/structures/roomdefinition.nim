import api

proc construct(self: RoomDefinition) {.impl: "roomdefinition_construct".} =
  self.unk0 = 0
  self.unk4 = 0
  self.connections = @[]
  self.hasOpening = @[]

proc construct(self: RoomDefinition, index: int32) {.impl: "roomdefinition_constructV2".} =
  self.unk0 = 0
  self.unk4 = 0
  self.index = index
  self.connections = newSeq[RoomDefinition](6)
  self.hasOpening = newSeq[bool](6)
  self.unk2c = false
  self.unk2d = false
  self.unk30 = 0

proc setConnection(self: RoomDefinition, face: int8, room: RoomDefinition) {.impl: "roomdefinition_setConnection".} =
  self.connections[face] = room

  room.connections[Facing.OPPOSITE_FACING[face]] = self

proc updateOpenings(self: RoomDefinition) {.impl: "roomdefinition_updateOpenings".} =
  for i in 0 ..< 6:
    self.hasOpening[i] = self.connections[i] != nil

proc findSource(self: RoomDefinition, scanIndex: int32): bool {.impl: "roomdefinition_findSource".} =
  if self.unk2d:
    return true
  else:
    self.unk30 = scanIndex
    if self.connections[0] != nil:
      if self.hasOpening[0]:
        if self.connections[0].unk30 != scanIndex:
          if self.connections[0].findSource(scanIndex):
            return true
    if self.connections[1] != nil:
      if self.hasOpening[1]:
        if self.connections[1].unk30 != scanIndex:
          if self.connections[1].findSource(scanIndex):
            return true
    if self.connections[2] != nil:
      if self.hasOpening[2]:
        if self.connections[2].unk30 != scanIndex:
          if self.connections[2].findSource(scanIndex):
            return true
    if self.connections[3] != nil:
      if self.hasOpening[3]:
        if self.connections[3].unk30 != scanIndex:
          if self.connections[3].findSource(scanIndex):
            return true
    if self.connections[4] != nil:
      if self.hasOpening[4]:
        if self.connections[4].unk30 != scanIndex:
          if self.connections[4].findSource(scanIndex):
            return true
    if self.connections[5] == nil:
      return false
    else:
      if not self.hasOpening[5]:
        return false
      else:
        if self.connections[5].unk30 == scanIndex:
          return false
        else:
          if self.connections[5].findSource(scanIndex):
            return true
          else:
            return false

proc isSpecial(self: RoomDefinition): bool {.impl: "roomdefinition_isSpecial".} = self.index > 0x4a

proc countOpenings(self: RoomDefinition): int32 {.impl: "roomdefinition_countOpenings".} =
  for i in 0 ..< min(6, self.hasOpening.len):
    if self.hasOpening[i]:
      inc result

proc construct(self: RoomDefinition, other: RoomDefinition) {.impl: "roomdefinition_constructV3".} =
  self.unk0 = 0
  self.unk4 = 0
  self.index = other.index
  self.connections = other.connections
  self.hasOpening = other.hasOpening
  self.unk2c = other.unk2c
  self.unk2d = other.unk2d
  self.unk30 = other.unk30
