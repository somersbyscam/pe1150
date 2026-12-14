import api

staticinit 465:
  constructLocal(VisibilityExtimator.pool, proc (): VisibilityExtimator {.closure, raises: [].} =

    newVisibilityExtimator())

proc construct(self: VisibilityExtimator) {.impl: "visibilityextimator_construct".} =
  cast[ptr float64](addr self.timer[4])[] = -1.0
  self.origin = BlockPos(x: 0, y: 0, z: 0)
  self.queue = @[]

proc cellIndex(pos: ChunkBlockPos, mask: var ByteMask): int =
  result = -1
  if pos.x > 0x80:
    mask.bits = mask.bits or 0x10
  elif pos.x >= 0x10:
    mask.bits = mask.bits or 0x20
  elif pos.y < 0:
    mask.bits = mask.bits or 1
  elif pos.y >= 0x10:
    mask.bits = mask.bits or 2
  elif pos.z > 0x80:
    mask.bits = mask.bits or 4
  elif pos.z >= 0x10:
    mask.bits = mask.bits or 8
  else:
    result = int(pos.y) + int(pos.x) * 0x100 + int(pos.z) * 0x10

proc at(self: VisibilityExtimator, pos: ChunkBlockPos): ptr uint8 {.impl: "visibilityextimator_at".} =
  addr self.blocks[int(pos.x) * 0x100 + int(pos.z) * 0x10 + int(pos.y)]

proc at(self: VisibilityExtimator, pos: ChunkBlockPos, mask: var ByteMask): ptr uint8 {.impl: "visibilityextimator_atV2".} =
  let index = cellIndex(pos, mask)
  if index < 0: nil else: addr self.blocks[index]

proc visit(self: VisibilityExtimator, pos: ChunkBlockPos, mask: var ByteMask) {.impl: "visibilityextimator_visit".} =
  let index = cellIndex(pos, mask)
  if index >= 0 and self.blocks[index] == 0:
    self.queue.add(pos)

proc floodFill(self: VisibilityExtimator, pos: ChunkBlockPos): ByteMask {.impl: "visibilityextimator_floodFill".} =
  result = ByteMask(bits: 0)
  self.queue.add(pos)
  var head = 0
  while head < self.queue.len:
    let p = self.queue[head]
    inc head
    let index = int(p.x) * 0x100 + int(p.z) * 0x10 + int(p.y)
    if self.blocks[index] == 0:
      self.blocks[index] = 2
      self.emptyCount = self.emptyCount -% 1
      for i in 0 .. 5:
        let dir = Facing.dIRECTION[Facing.DIRECTIONS[i]]
        let next = ChunkBlockPos(x: uint8((int32(p.x) + dir.x) and 0xff), z: uint8((int32(p.z) + dir.z) and 0xff),
                                 y: cast[int16](uint16((int32(p.y) + dir.y) and 0xffff)))
        self.visit(next, result)
  self.queue.setLen(0)

proc isAllEmpty(self: VisibilityExtimator): bool {.impl: "visibilityextimator_isAllEmpty".} =
  self.emptyCount > 0xeff

proc finish(self: VisibilityExtimator): VisibilityNode {.impl: "visibilityextimator_finish".} =
  if self.emptyCount < 0xf00:
    result = initVisibilityNode(false)
    for x in 0 .. 15:
      for z in 0 .. 15:
        for y in 0 .. 15:
          if self.blocks[x * 0x100 + z * 0x10 + y] == 0:
            let mask = self.floodFill(ChunkBlockPos(x: uint8(x), z: uint8(z), y: int16(y)))
            result.connect(mask)
            if self.emptyCount > 0xeff:
              return
  else:
    result = initVisibilityNode(true)

proc start(self: VisibilityExtimator, chunk: RenderChunk) {.impl: "visibilityextimator_start".} =
  self.origin = chunk.getPosition()
  for i in 0 ..< 4096:
    self.blocks[i] = 0
  self.emptyCount = 0x1000

proc worldIndex(self: VisibilityExtimator, pos: BlockPos): int =
  int(((pos.x -% self.origin.x) *% 0x100) and 0xffff) +
    int(cast[int16](uint16((pos.y -% self.origin.y) and 0xffff))) +
    int(((pos.z -% self.origin.z) *% 0x10) and 0xff0)

proc setBlock(self: VisibilityExtimator, pos: BlockPos, blk: Block) {.impl: "visibilityextimator_setBlock".} =
  if blk.isSolid():
    self.blocks[self.worldIndex(pos)] = 1
    self.emptyCount = self.emptyCount -% 1

proc atWorld(self: VisibilityExtimator, pos: BlockPos): ptr uint8 {.impl: "visibilityextimator_atWorld".} =
  addr self.blocks[self.worldIndex(pos)]

proc isAllOpaque(self: VisibilityExtimator): bool {.impl: "visibilityextimator_isAllOpaque".} =
  self.emptyCount == 0
