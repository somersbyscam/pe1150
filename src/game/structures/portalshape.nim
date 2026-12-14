import api, structurestypes

proc isValid(self: var PortalShape): bool {.impl: "portalshape_isValid".} =
  self.hasBottomLeft and self.width >= 2 and self.width <= 21 and self.height >= 3 and self.height <= 21

proc getNumberOfPortalBlocks(self: var PortalShape): int32 {.impl: "portalshape_getNumberOfPortalBlocks".} =
  self.numPortalBlocks

proc getWidth(self: var PortalShape): int32 {.impl: "portalshape_getWidth".} =
  self.width

proc getHeight(self: var PortalShape): int32 {.impl: "portalshape_getHeight".} =
  self.height

proc createPortalBlocks(self: var PortalShape) {.impl: "portalshape_createPortalBlocks".} =
  if self.width > 0:
    var i = 0'i32
    while true:
      let r1 = self.bottomLeft.relative(cast[int8](lo8(int32(cast[int8](int32(lo8(self.rightDir)))))), i)
      if self.height > 0:
        var j = 0'i32
        while true:
          discard self.region.setBlockAndData(BlockPos(x: r1.x, y: (r1.y + j), z: r1.z), bid(mPortal), lo8(self.axis), 2, nil)
          if (j + 1) >= self.height:
            break
          inc j
      if (i + 1) >= self.width:
        break
      inc i

proc construct(self: var PortalShape, region: BlockSource, pos: BlockPos, axis: int32) {.impl: "portalshape_construct".} =
  self.region = region
  self.numPortalBlocks = 0
  self.bottomLeft = BlockPos.ZERO
  self.hasBottomLeft = false
  self.height = 0
  self.width = 0
  self.axis = axis
  if axis == 1:
    self.leftDir = 5
    self.rightDir = 4
  else:
    self.leftDir = 2
    self.rightDir = 3

  var p = pos
  let lowest = p.y - 20
  if p.y > 0:
    while true:
      let id = self.region.getBlockID(BlockPos(x: p.x, y: p.y - 1, z: p.z))
      if id != BlockID.AIR and id != bid(mFire) and id != bid(mPortal):
        break
      let old = p.y
      p.y = old - 1
      if old <= lowest or old < 2:
        break
  let dist = self.getDistanceUntilEdge(p, self.leftDir)
  if dist > 0:
    self.bottomLeft = p.relative(cast[int8](self.leftDir), dist - 1)
    self.hasBottomLeft = true
    self.width = self.getDistanceUntilEdge(self.bottomLeft, self.rightDir)
    if cast[uint32](self.width - 2) >= 20'u32:
      self.hasBottomLeft = false
      self.width = 0
  if self.hasBottomLeft:
    self.height = self.calculatePortalHeight()

proc isEmptyBlock(self: var PortalShape, blockId: BlockID): bool {.impl: "portalshape_isEmptyBlock".} =
  blockId.value == 0 or blockId.value == bid(mFire).value or blockId.value == bid(mPortal).value

proc getDistanceUntilEdge(self: var PortalShape, pos: BlockPos, direction: int32): int32 {.impl: "portalshape_getDistanceUntilEdge".} =
  let dir = cast[int8](direction and 0xff)
  let obsidian = bid(mObsidian).value
  while true:
    let p = pos.relative(dir, result)
    let id = self.region.getBlockID(p).value
    if id != BlockID.AIR.value and id != bid(mFire).value and id != bid(mPortal).value:
      break
    if self.region.getBlockID(BlockPos(x: p.x, y: p.y -% 1, z: p.z)).value != obsidian:
      break
    inc result
    if result >= 0x16:
      break
  if self.region.getBlockID(pos.relative(dir, result)).value != obsidian:
    result = 0

proc calculatePortalHeight(self: var PortalShape): int32 {.impl: "portalshape_calculatePortalHeight".} =
  let obsidian = bid(mObsidian).value
  self.height = 0
  block rows:
    while true:
      var i = 0'i32
      while i < self.width:
        let r = self.bottomLeft.relative(cast[int8](self.rightDir and 0xff), i)
        let p = BlockPos(x: r.x, y: r.y +% self.height, z: r.z)
        let id = self.region.getBlockID(p).value
        if id != BlockID.AIR.value and id != bid(mFire).value and id != bid(mPortal).value:
          break rows
        if id == bid(mPortal).value:
          self.numPortalBlocks = self.numPortalBlocks +% 1
        if i == 0:
          if self.region.getBlockID(p.relative(cast[int8](self.leftDir and 0xff), 1)).value != obsidian:
            break rows
        elif i == self.width -% 1:
          if self.region.getBlockID(p.relative(cast[int8](self.rightDir and 0xff), 1)).value != obsidian:
            break rows
        inc i
      self.height = self.height +% 1
      if self.height >= 0x15:
        break
  var i = 0'i32
  while i < self.width:
    let r = self.bottomLeft.relative(cast[int8](self.rightDir and 0xff), i)
    if self.region.getBlockID(BlockPos(x: r.x, y: r.y +% self.height, z: r.z)).value != obsidian:
      self.height = 0
      break
    inc i
  if cast[uint32](self.height -% 3) >= 0x13'u32:
    self.hasBottomLeft = false
    self.width = 0
    self.height = 0
    return 0
  self.height
