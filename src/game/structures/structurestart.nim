import api, structurestypes

proc destruct(self: StructureStart) {.impl: "structurestart_destruct".} =
  self.pieces.setLen(0)

proc isValid(self: StructureStart): bool {.impl: "structurestart_isValid".} =
  true

proc postProcess(self: StructureStart, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "structurestart_postProcess".} =
  var i = 0
  while i < self.pieces.len:
    let piece = self.pieces[i]
    if piece.boundingBox.intersects(box):
      if piece.postProcess(region, random, box):
        result = true
        inc i
      else:
        self.pieces.delete(i)
    else:
      inc i

proc postProcessMobsAt(self: StructureStart, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "structurestart_postProcessMobsAt".} =
  for piece in self.pieces:
    piece.postProcessMobsAt(region, random, box)

proc createTag(self: StructureStart, chunkX: int32, chunkZ: int32): CompoundTag {.impl: "structurestart_createTag".} =
  result = newCompoundTag()
  result.putInt("ID", int32(cast[int8](self.getType())))
  result.putInt("ChunkX", chunkX)
  result.putInt("ChunkZ", chunkZ)
  result.put("BB", self.boundingBox.createTag())
  let children = newListTag()
  for i in 0 ..< self.pieces.len:
    let t = self.pieces[i].createTag()
    if t != nil:
      children.add(t)
  result.put("Children", children)
  self.addAdditionalSaveData(result)

proc load(self: StructureStart, tag: CompoundTag, level: Level) {.impl: "structurestart_load".} =
  self.chunkX = tag.getInt("ChunkX")
  self.chunkZ = tag.getInt("ChunkZ")
  if tag.contains("BB"):
    let arr = tag.getIntArray("BB")
    self.boundingBox = BoundingBox(x0: arr.readInt(0), y0: arr.readInt(1), z0: arr.readInt(2),
      x1: arr.readInt(3), y1: arr.readInt(4), z1: arr.readInt(5))
  let children = tag.getList("Children")
  if children != nil and children.size() > 0:
    var i = 0'i32
    while true:
      let child = children.getCompound(uint32(i))
      if child != nil:
        let id = child.getInt("ID")
        let piece = StructurePieceFactory.createStructurePiece(cast[StructurePieceType](id), level.getStructureManager()[])
        if piece != nil:
          piece.loadFromTag(child)
          self.pieces.add(piece)
      inc i
      if i >= children.size():
        break
  self.readAdditionalSaveData(tag)

proc addAdditionalSaveData(self: StructureStart, tag: CompoundTag) {.impl: "structurestart_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: StructureStart, tag: CompoundTag) {.impl: "structurestart_readAdditionalSaveData".} =
  discard

proc calculateBoundingBox(self: StructureStart) {.impl: "structurestart_calculateBoundingBox".} =
  self.boundingBox = BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff,
    x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)
  for p in self.pieces:
    let b = p.boundingBox
    self.boundingBox.x0 = min(self.boundingBox.x0, b.x0)
    self.boundingBox.y0 = min(self.boundingBox.y0, b.y0)
    self.boundingBox.z0 = min(self.boundingBox.z0, b.z0)
    self.boundingBox.x1 = max(self.boundingBox.x1, b.x1)
    self.boundingBox.y1 = max(self.boundingBox.y1, b.y1)
    self.boundingBox.z1 = max(self.boundingBox.z1, b.z1)

proc moveToLevel(self: StructureStart, random: var Random, maxY: int32) {.impl: "structurestart_moveToLevel".} =
  let y1 = self.boundingBox.y1
  var top = (y1 +% 2) -% self.boundingBox.y0
  if top < maxY:
    top = top +% random.nextInt(maxY -% top)
  let dy = top -% y1
  self.boundingBox.y0 = self.boundingBox.y0 +% dy
  self.boundingBox.y1 = top
  for i in 0 ..< self.pieces.len:
    self.pieces[i].moveBoundingBox(0, dy, 0)

proc moveInsideHeights(self: StructureStart, random: ptr Random, minY: int32, maxY: int32) {.impl: "structurestart_moveInsideHeights".} =
  let y0 = self.boundingBox.y0
  var base = minY
  let span = ((maxY -% minY) -% self.boundingBox.y1) +% y0
  if span > 1:
    base = base +% cast[int32](random[].genrand_int32() mod cast[uint32](span))
  let dy = base -% y0
  self.boundingBox.y0 = base
  self.boundingBox.y1 = self.boundingBox.y1 +% dy
  for i in 0 ..< self.pieces.len:
    self.pieces[i].moveBoundingBox(0, dy, 0)
