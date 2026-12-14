import api, structurestypes

proc construct(self: MineshaftRoom, data: var MineshaftData) {.impl: "mineshaftroom_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.data = data

proc construct(self: MineshaftRoom, data: var MineshaftData, genDepth: int32, random: var Random, x: int32, z: int32) {.impl: "mineshaftroom_constructV2".} =
  self.orientation = 0xff
  self.genDepth = genDepth
  self.data = data
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let r3 = random.genrand_int32()
  self.boundingBox.x0 = x
  self.boundingBox.y0 = 0x32
  self.boundingBox.z0 = z
  self.boundingBox.x1 = x + 7 + int32(r3 mod 6'u32)
  self.boundingBox.y1 = 0x36 + int32(r2 mod 6'u32)
  self.boundingBox.z1 = z + 7 + int32(r1 mod 6'u32)

proc addChildren(self: MineshaftRoom, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "mineshaftroom_addChildren".} =
  let depth = self.genDepth
  if random.nextFloat() > self.data.unk04:
    return
  var span = (self.boundingBox.y1 - 3) - self.boundingBox.y0
  if span <= 0:
    span = 1
  let height = uint32(span)
  var size = (self.boundingBox.x1 + 1) - self.boundingBox.x0
  var j = 0'i32
  while size > 0:
    var k = 0'i32
    if self.boundingBox.x1 + 1 != self.boundingBox.x0:
      k = int32(random.genrand_int32() mod uint32(size))
    if (self.boundingBox.x1 + 1) - self.boundingBox.x0 < k + 3 + j:
      break
    let y = self.boundingBox.y0 + 1 + int32(random.genrand_int32() mod height)
    let piece = self.generateAndAddPiece(start, pieces, random, self.boundingBox.x0 + k + j, y, self.boundingBox.z0 - 1, 2, depth)
    if piece != nil:
      self.childEntranceBoxes.add(BoundingBox(x0: piece.boundingBox.x0, y0: piece.boundingBox.y0,
        z0: self.boundingBox.z0, x1: piece.boundingBox.x1, y1: piece.boundingBox.y1, z1: self.boundingBox.z0 + 1))
    j = k + j + 4
    size = (self.boundingBox.x1 + 1) - self.boundingBox.x0
    if j >= size: break
  size = (self.boundingBox.x1 + 1) - self.boundingBox.x0
  j = 0
  while size > 0:
    var k = 0'i32
    if self.boundingBox.x1 + 1 != self.boundingBox.x0:
      k = int32(random.genrand_int32() mod uint32(size))
    if (self.boundingBox.x1 + 1) - self.boundingBox.x0 < k + 3 + j:
      break
    let y = self.boundingBox.y0 + 1 + int32(random.genrand_int32() mod height)
    let piece = self.generateAndAddPiece(start, pieces, random, self.boundingBox.x0 + k + j, y, self.boundingBox.z1 + 1, 0, depth)
    if piece != nil:
      self.childEntranceBoxes.add(BoundingBox(x0: piece.boundingBox.x0, y0: piece.boundingBox.y0,
        z0: self.boundingBox.z1 - 1, x1: piece.boundingBox.x1, y1: piece.boundingBox.y1, z1: self.boundingBox.z1))
    j = k + j + 4
    size = (self.boundingBox.x1 + 1) - self.boundingBox.x0
    if j >= size: break
  size = (self.boundingBox.z1 + 1) - self.boundingBox.z0
  j = 0
  while size > 0:
    var k = 0'i32
    if self.boundingBox.z1 + 1 != self.boundingBox.z0:
      k = int32(random.genrand_int32() mod uint32(size))
    if (self.boundingBox.z1 + 1) - self.boundingBox.z0 < k + 3 + j:
      break
    let y = self.boundingBox.y0 + 1 + int32(random.genrand_int32() mod height)
    let piece = self.generateAndAddPiece(start, pieces, random, self.boundingBox.x0 - 1, y, self.boundingBox.z0 + k + j, 1, depth)
    if piece != nil:
      self.childEntranceBoxes.add(BoundingBox(x0: self.boundingBox.x0, y0: piece.boundingBox.y0,
        z0: piece.boundingBox.z0, x1: self.boundingBox.x0 + 1, y1: piece.boundingBox.y1, z1: piece.boundingBox.z1))
    j = k + j + 4
    size = (self.boundingBox.z1 + 1) - self.boundingBox.z0
    if j >= size: break
  size = (self.boundingBox.z1 + 1) - self.boundingBox.z0
  j = 0
  while size > 0:
    var k = 0'i32
    if self.boundingBox.z1 + 1 != self.boundingBox.z0:
      k = int32(random.genrand_int32() mod uint32(size))
    if (self.boundingBox.z1 + 1) - self.boundingBox.z0 < k + 3 + j:
      return
    let y = self.boundingBox.y0 + 1 + int32(random.genrand_int32() mod height)
    let piece = self.generateAndAddPiece(start, pieces, random, self.boundingBox.x1 + 1, y, self.boundingBox.z0 + k + j, 3, depth)
    if piece != nil:
      self.childEntranceBoxes.add(BoundingBox(x0: self.boundingBox.x1 - 1, y0: piece.boundingBox.y0,
        z0: piece.boundingBox.z0, x1: self.boundingBox.x1, y1: piece.boundingBox.y1, z1: piece.boundingBox.z1))
    j = k + j + 4
    size = (self.boundingBox.z1 + 1) - self.boundingBox.z0
    if j >= size: break

proc postProcess(self: MineshaftRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "mineshaftroom_postProcess".} =
  if self.edgesLiquid(region, box):
    return false
  let b = self.boundingBox
  self.generateBox(region, box, b.x0, b.y0, b.z0, b.x1, b.y0, b.z1, makeFullBlock(bid(mDirt), 0), airBlock, true)
  self.generateBox(region, box, b.x0, b.y0 + 1, b.z0, b.x1, min(b.y0 + 3, b.y1), b.z1, airBlock, airBlock, false)
  for e in self.childEntranceBoxes:
    self.generateBox(region, box, e.x0, e.y1 - 2, e.z0, e.x1, e.y1, e.z1, airBlock, airBlock, false)
  self.generateUpperHalfSphere(region, box, b.x0, b.y0 + 4, b.z0, b.x1, b.y1, b.z1, bid(mAir), false)
  true

proc addAdditionalSaveData(self: MineshaftRoom, tag: CompoundTag) {.impl: "mineshaftroom_addAdditionalSaveData".} =
  let list = newListTag()
  for e in self.childEntranceBoxes:
    list.add(e.createTag())
  tag.put("Entrances", list)

proc readAdditionalSaveData(self: MineshaftRoom, tag: CompoundTag) {.impl: "mineshaftroom_readAdditionalSaveData".} =
  let list = tag.getList("Entrances")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      let arr = IntArrayTag(list.get(i)).data
      self.childEntranceBoxes.add(BoundingBox(x0: arr.readInt(0), y0: arr.readInt(1), z0: arr.readInt(2),
        x1: arr.readInt(3), y1: arr.readInt(4), z1: arr.readInt(5)))
      inc i

proc moveBoundingBox(self: MineshaftRoom, dx: int32, dy: int32, dz: int32) {.impl: "mineshaftroom_moveBoundingBox".} =
  self.boundingBox.x0 += dx
  self.boundingBox.y0 += dy
  self.boundingBox.z0 += dz
  self.boundingBox.x1 += dx
  self.boundingBox.y1 += dy
  self.boundingBox.z1 += dz
  for e in self.childEntranceBoxes.mitems:
    e.x0 += dx
    e.y0 += dy
    e.z0 += dz
    e.x1 += dx
    e.y1 += dy
    e.z1 += dz

proc destruct(self: MineshaftRoom) {.impl: "mineshaftroom_destruct".} =
  self.childEntranceBoxes.setLen(0)

proc getType(self: MineshaftRoom): StructurePieceType {.impl: "mineshaftroom_getType".} =
  sptMineshaftRoom
