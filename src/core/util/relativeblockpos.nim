import api

proc construct(self: var RelativeBlockPos, x: int32, relativeX: bool, y: int32, relativeY: bool, z: int32, relativeZ: bool) {.impl: "relativeblockpos_construct".} =
  self.pos = BlockPos(x: x, y: y, z: z)
  self.relativeX = relativeX
  self.relativeY = relativeY
  self.relativeZ = relativeZ

proc construct(self: var RelativeBlockPos) {.impl: "relativeblockpos_constructV2".} =
  self = RelativeBlockPos()

proc getBlockPos(self: RelativeBlockPos, origin: BlockPos): BlockPos {.impl: "relativeblockpos_getBlockPos".} =
  result = self.pos
  if self.relativeX: result.x = self.pos.x +% origin.x
  if self.relativeY: result.y = self.pos.y +% origin.y
  if self.relativeZ: result.z = self.pos.z +% origin.z

proc getRawBlockPos(self: RelativeBlockPos): BlockPos {.impl: "relativeblockpos_getRawBlockPos".} =
  self.pos
