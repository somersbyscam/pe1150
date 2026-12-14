import api

proc frameFacing(data: uint8): uint32 =
  let state = Block.mEndPortalFrame.getBlockState(BlockStateBlockStates(0xc))
  (uint32(data) shr ((1'u32 - state.numBits + state.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - state.numBits) and 0x1f))

proc isValid(self: var EndPortalShape, region: BlockSource): bool {.impl: "endportalshape_isValid".} =
  for i in 0'i32 ..< 5:
    for j in 0'i32 ..< 5:
      if (i or j) == 0:
        continue
      if i == 0 and j == 4:
        continue
      if i == 4 and (j or 4) == 4:
        continue
      let pos = self.bottomLeft.relative(cast[int8](self.rightDir and 0xff), i).relative(cast[int8](self.leftDir and 0xff), j)
      let id = region.getBlockID(pos)
      if id.value != EndPortalShape.mPortalPattern[i][j].value:
        return false
      if id.value == Block.mEndPortalFrame.blockId.value:
        let full = region.getBlockAndData(pos)
        if not Block.mEndPortalFrame.getBlockState(BlockStateBlockStates(0xd)).getBool(full.data):
          return false
        let facing = cast[int32](frameFacing(full.data))
        if i == 0 and facing != (self.frameDirection +% 1) mod 4:
          return false
        if i == 4 and facing != (self.frameDirection +% 3) mod 4:
          return false
        if j == 0 and facing != self.frameDirection mod 4:
          return false
        if j == 4 and facing != (self.frameDirection +% 2) mod 4:
          return false
      if i == 2 and j == 2:
        self.origin = pos
  true

proc getOrigin(self: EndPortalShape): BlockPos {.impl: "endportalshape_getOrigin".} =
  self.origin

proc construct(self: var EndPortalShape, region: BlockSource, pos: BlockPos) {.impl: "endportalshape_construct".} =
  self.region = region
  self.rightDir = 0
  self.unk08 = 0
  self.leftDir = 0
  self.bottomLeft = BlockPos.ZERO
  self.origin = BlockPos.ZERO
  let facing = frameFacing(region.getBlockAndData(pos).data)
  self.frameDirection = cast[int32](facing)
  var start = BlockPos()
  var direction = 0'i32
  var side = 0'i32
  case facing
  of 0:
    start = BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)
    self.leftDir = 3
    self.unk08 = 5
    self.rightDir = 4
    side = 2
    direction = 5
  of 1:
    start = BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)
    self.leftDir = 4
    self.unk08 = 3
    self.rightDir = 2
    side = 5
    direction = 3
  of 2:
    start = BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)
    self.leftDir = 2
    self.unk08 = 4
    self.rightDir = 5
    side = 3
    direction = 4
  of 3:
    start = BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)
    self.leftDir = 5
    self.unk08 = 2
    self.rightDir = 3
    side = 4
    direction = 2
  else:
    direction = self.unk08
  let distance = self.getDistanceUntilEdge(start, direction, side)
  self.bottomLeft = pos.relative(cast[int8](self.unk08 and 0xff), distance)
  if EndPortalShape.mPortalPattern.len == 0:
    let air = Block.mAir.blockId
    let frame = Block.mEndPortalFrame.blockId
    EndPortalShape.mPortalPattern = @[
      @[air, frame, frame, frame, air],
      @[frame, air, air, air, frame],
      @[frame, air, air, air, frame],
      @[frame, air, air, air, frame],
      @[air, frame, frame, frame, air]]

proc getDistanceUntilEdge(self: var EndPortalShape, pos: BlockPos, direction: int32, sideDirection: int32): int32 {.impl: "endportalshape_getDistanceUntilEdge".} =
  let dir = cast[int8](direction and 0xff)
  let side = cast[int8](sideDirection and 0xff)
  let frame = Block.mEndPortalFrame.blockId.value
  while result < 4:
    let p = pos.relative(dir, result)
    if self.region.getBlockID(p).value != BlockID.AIR.value:
      break
    if self.region.getBlockID(p.relative(side, 1)).value != frame:
      break
    inc result
  if self.region.getBlockID(pos.relative(dir, result)).value != frame:
    result = 0

proc isEmptyBlock(self: var EndPortalShape, blockId: BlockID): bool {.impl: "endportalshape_isEmptyBlock".} =
  blockId.value == 0
