import api, structurestypes

proc moveBoundingBox(self: StructurePiece, dx: int32, dy: int32, dz: int32) {.impl: "structurepiece_moveBoundingBox".} =
  self.boundingBox.x0 = self.boundingBox.x0 +% dx
  self.boundingBox.y0 = self.boundingBox.y0 +% dy
  self.boundingBox.z0 = self.boundingBox.z0 +% dz
  self.boundingBox.x1 = self.boundingBox.x1 +% dx
  self.boundingBox.y1 = self.boundingBox.y1 +% dy
  self.boundingBox.z1 = self.boundingBox.z1 +% dz

proc getType(self: StructurePiece): StructurePieceType {.impl: "structurepiece_getType".} =
  sptNone

proc destruct(self: StructurePiece) {.impl: "structurepiece_destruct".} =
  discard

proc isInChunk(self: StructurePiece, chunkPos: ChunkPos): bool {.impl: "structurepiece_isInChunk".} =
  if self.boundingBox.x1 < chunkPos.x *% 16: return false
  if (chunkPos.x *% 16 or 15) < self.boundingBox.x0: return false
  if self.boundingBox.z1 < chunkPos.z *% 16: return false
  self.boundingBox.z0 <= (chunkPos.z *% 16 or 15)

proc findCollisionPiece(T: typedesc[StructurePiece], pieces: seq[StructurePiece], box: BoundingBox): StructurePiece {.impl: "structurepiece_findCollisionPiece".} =
  for p in pieces:
    let b = p.boundingBox
    if box.x0 <= b.x1 and b.x0 <= box.x1 and box.z0 <= b.z1 and b.z0 <= box.z1 and
        box.y0 <= b.y1 and b.y0 <= box.y1:
      return p
  nil

proc getLocatorPosition(self: StructurePiece): BlockPos {.impl: "structurepiece_getLocatorPosition".} =
  let b = self.boundingBox
  BlockPos(x: ((1 -% b.x0) +% b.x1) div 2 +% b.x0,
    y: ((1 -% b.y0) +% b.y1) div 2 +% b.y0,
    z: ((1 -% b.z0) +% b.z1) div 2 +% b.z0)

proc postProcessMobsAt(self: StructurePiece, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "structurepiece_postProcessMobsAt".} =
  discard

proc addChildren(self: StructurePiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "structurepiece_addChildren".} =
  discard

proc edgesLiquid(self: StructurePiece, region: BlockSource, box: BoundingBox): bool {.impl: "structurepiece_edgesLiquid".} =
  let b = self.boundingBox
  let x0 = max(b.x0 - 1, box.x0)
  let y0 = max(b.y0 - 1, box.y0)
  let z0 = max(b.z0 - 1, box.z0)
  let x1 = min(b.x1 + 1, box.x1)
  let y1 = min(b.y1 + 1, box.y1)
  let z1 = min(b.z1 + 1, box.z1)
  for x in x0 .. x1:
    for z in z0 .. z1:
      if region.getMaterial(x, y0, z).isLiquid: return true
      if region.getMaterial(x, y1, z).isLiquid: return true
  for x in x0 .. x1:
    for y in y0 .. y1:

      let m0 = region.getMaterial(x, y, z0)
      let m1 = region.getMaterial(x, y, z1)
      if m0.isLiquid: return true
      if m1.isLiquid: return true
  for z in z0 .. z1:
    for y in y0 .. y1:
      if region.getMaterial(x0, y, z).isLiquid: return true
      if region.getMaterial(x1, y, z).isLiquid: return true
  false

proc getWorldX(self: StructurePiece, x: int32, z: int32): int32 {.impl: "structurepiece_getWorldX".} =
  case self.orientation
  of 0, 2: x +% self.boundingBox.x0
  of 1: self.boundingBox.x1 -% z
  of 3: z +% self.boundingBox.x0
  else: x

proc getWorldY(self: StructurePiece, y: int32): int32 {.impl: "structurepiece_getWorldY".} =
  if self.orientation != 0xff: y +% self.boundingBox.y0 else: y

proc getWorldZ(self: StructurePiece, x: int32, z: int32): int32 {.impl: "structurepiece_getWorldZ".} =
  case self.orientation
  of 0: z +% self.boundingBox.z0
  of 1, 3: x +% self.boundingBox.z0
  of 2: self.boundingBox.z1 -% z
  else: z

proc lut(table: uint32, index: uint8): uint32 {.inline.} =
  (table shr ((uint32(index) * 8) and 0x1f)) and 0xff

proc getOrientationData(self: StructurePiece, blockType: Block, data: uint8): uint32 {.impl: "structurepiece_getOrientationData".} =
  let o = self.orientation
  let d = uint32(data)
  if asBlock(Block.mRail) == blockType:
    if (o or 2) == 3:
      result = uint32(BaseRailBlock.DIR_FLAT_X)
      if result == d:
        result = uint32(BaseRailBlock.DIR_FLAT_Z)
    else:
      result = d
    return result and 0xff
  if blockType.hasProperty(BlockProperty(0x400)):
    if o == 3: return uint32(data + 3) and 3
    if o == 1: return uint32(data + 1) and 3
    if o == 0:
      if data == 0: return 2
      if data == 2: return 0
    return d
  if blockType.isStairBlock():
    if o == 3:
      return if data < 4: lut(0x10302'u32, data) else: d
    if o == 1:
      return if data < 4: lut(0x1000302'u32, data) else: d
    if o == 0:
      if data == 2: return 3
      if data == 3: return 2
    return d
  if asBlock(Block.mLadder) == blockType:
    if o == 3:
      return if uint8(data - 2) < 4: lut(0x3020405'u32, data - 2) else: d
    if o == 1:
      return if uint8(data - 2) < 4: lut(0x3020504'u32, data - 2) else: d
    if o == 0:
      if data == 2: return 3
      if data == 3: return 2
    return d
  if asBlock(Block.mWoodButton) == blockType or asBlock(Block.mStoneButton) == blockType:
    if o == 3:
      return if uint8(data - 1) < 4: uint32(uint8(5 - data)) else: d
    if o == 1:
      return if uint8(data - 1) < 4: lut(0x2010304'u32, data - 1) else: d
    if o == 0:
      if data == 3: return 4
      if data == 4: return 3
    return d
  if asBlock(Block.mChest) != blockType:
    if asBlock(Block.mTorch) == blockType:
      return self.getTorchData(data)
    return d
  case o
  of 0:
    var i = d
    if (data or 2) == 2:
      i = uint32(Direction.DIRECTION_OPPOSITE[i])
    uint32(Direction.DIRECTION_FACING[i])
  of 1:
    if data > 3: d else: lut(0x3040205'u32, data)
  of 2:
    uint32(Direction.DIRECTION_FACING[d])
  of 3:
    if data > 3: d else: lut(0x3050204'u32, data)
  else:
    d

proc getTorchData(self: StructurePiece, data: uint8): uint32 {.impl: "structurepiece_getTorchData".} =
  if data != 0xff and data < 4:
    case self.orientation
    of 0: return lut(0x2040103'u32, data)
    of 1: return lut(0x4010302'u32, data)
    of 2: return lut(0x2030104'u32, data)
    of 3: return lut(0x4020301'u32, data)
    else: discard
  5

proc placeBlock(self: StructurePiece, region: BlockSource, blk: FullBlock, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "structurepiece_placeBlock".} =
  let pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y), z: self.getWorldZ(x, z))
  if not box.isInside(pos.x, pos.y, pos.z):
    return
  if region.setBlockAndData(pos, blk, 4, nil) and
      (blk.data == 0 and (blk.id == bid(mFlowingWater) or blk.id == bid(mFlowingLava))):
    var rnd: Random
    rnd.setSeed(cast[uint32](pos.y *% 0xef88b +% pos.x *% 0x88f9fa +% pos.z))
    blockAt(Block.mBlocks, blk.id.value).tick(region, pos, rnd)

proc getWorldPos(self: StructurePiece, x: int32, y: int32, z: int32): BlockPos {.impl: "structurepiece_getWorldPos".} =
  BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y), z: self.getWorldZ(x, z))

proc isAir(self: StructurePiece, region: BlockSource, x: int32, y: int32, z: int32, box: BoundingBox): bool {.impl: "structurepiece_isAir".} =
  let pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y), z: self.getWorldZ(x, z))
  if not box.isInside(pos.x, pos.y, pos.z):
    return false
  region.getBlockID(pos).value == 0

proc getBlock(self: StructurePiece, region: BlockSource, x: int32, y: int32, z: int32, box: BoundingBox): BlockID {.impl: "structurepiece_getBlock".} =
  let pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y), z: self.getWorldZ(x, z))
  if not box.isInside(pos.x, pos.y, pos.z):
    return airId
  region.getBlockID(pos)

proc generateAirBox(self: StructurePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32) {.impl: "structurepiece_generateAirBox".} =
  for y in y0 .. y1:
    for x in x0 .. x1:
      for z in z0 .. z1:
        self.placeBlock(region, airBlock, x, y, z, box)

proc generateBox(self: StructurePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, edge: FullBlock, fill: FullBlock, skipAir: bool) {.impl: "structurepiece_generateBox".} =
  for y in y0 .. y1:
    for x in x0 .. x1:
      for z in z0 .. z1:
        if skipAir and self.getBlock(region, x, y, z, box) == airId:
          continue
        if y == y0 or y == y1 or x == x0 or x == x1 or z == z0 or z == z1:
          self.placeBlock(region, edge, x, y, z, box)
        else:
          self.placeBlock(region, fill, x, y, z, box)

proc generateBox(self: StructurePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, edgeId: BlockID, edgeData: uint8, fillId: BlockID, fillData: uint8, skipAir: bool) {.impl: "structurepiece_generateBoxV2".} =
  self.generateBox(region, box, x0, y0, z0, x1, y1, z1, makeFullBlock(edgeId, edgeData), makeFullBlock(fillId, fillData), skipAir)

proc generateBox(self: StructurePiece, region: BlockSource, box: BoundingBox, area: BoundingBox, edgeId: BlockID, fillId: BlockID, skipAir: bool) {.impl: "structurepiece_generateBoxV3".} =
  self.generateBox(region, box, area.x0, area.y0, area.z0, area.x1, area.y1, area.z1, makeFullBlock(edgeId, 0), makeFullBlock(fillId, 0), skipAir)

proc generateBox(self: StructurePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, skipAir: bool, random: var Random, selector: BlockSelector) {.impl: "structurepiece_generateBoxV4".} =
  for y in y0 .. y1:
    for x in x0 .. x1:
      for z in z0 .. z1:
        if skipAir and self.getBlock(region, x, y, z, box).value == 0:
          continue
        selector.next(random, x, y, z,
          y == y0 or y == y1 or x == x0 or x == x1 or z == z0 or z == z1)
        self.placeBlock(region, selector.next, x, y, z, box)

proc generateBox(self: StructurePiece, region: BlockSource, box: BoundingBox, area: BoundingBox, skipAir: bool, random: var Random, selector: BlockSelector) {.impl: "structurepiece_generateBoxV5".} =
  self.generateBox(region, box, area.x0, area.y0, area.z0, area.x1, area.y1, area.z1, skipAir, random, selector)

proc isAboveGround(self: StructurePiece, x: int32, y: int32, z: int32, region: BlockSource): bool {.impl: "structurepiece_isAboveGround".} =
  let pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y + 1), z: self.getWorldZ(x, z))
  region.canSeeSky(pos)

proc generateMaybeBox(self: StructurePiece, region: BlockSource, box: BoundingBox, random: var Random, chance: float32, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, edgeId: BlockID, fillId: BlockID, skipAir: bool, requireSky: bool) {.impl: "structurepiece_generateMaybeBox".} =
  for y in y0 .. y1:
    for x in x0 .. x1:
      for z in z0 .. z1:
        if not (random.nextFloat() > chance):
          if skipAir and self.getBlock(region, x, y, z, box).value == 0:
            continue
          if requireSky:
            let pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y + 1), z: self.getWorldZ(x, z))
            if region.canSeeSky(pos):
              continue
          if y == y0 or y == y1 or x == x0 or x == x1 or z == z0 or z == z1:
            self.placeBlock(region, makeFullBlock(edgeId, 0), x, y, z, box)
          else:
            self.placeBlock(region, makeFullBlock(fillId, 0), x, y, z, box)

proc maybeGenerateBlock(self: StructurePiece, region: BlockSource, box: BoundingBox, random: var Random, chance: float32, x: int32, y: int32, z: int32, blockId: BlockID, data: uint8) {.impl: "structurepiece_maybeGenerateBlock".} =
  if not (random.nextFloat() >= chance):
    self.placeBlock(region, makeFullBlock(blockId, data), x, y, z, box)

proc generateUpperHalfSphere(self: StructurePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, blockId: BlockID, skipAir: bool) {.impl: "structurepiece_generateUpperHalfSphere".} =
  if y0 > y1:
    return
  let height = float32((1 - y0) + y1)
  let rx = float32((1 - x0) + x1) * 0.5'f32
  let rz = float32((1 - z0) + z1) * 0.5'f32
  let cx = -float32(x0) - rx
  let cz = -float32(z0) - rz
  for y in y0 .. y1:
    var dy = float32(y - y0) / height
    dy = dy * dy
    for x in x0 .. x1:
      var dx = (float32(x) + cx) / rx
      dx = dx * dx + dy
      for z in z0 .. z1:
        if skipAir and self.getBlock(region, x, y, z, box).value == 0:
          continue
        let dz = (float32(z) + cz) / rz
        if not (dz * dz + dx > 1.05'f32):
          self.placeBlock(region, makeFullBlock(blockId, 0), x, y, z, box)

proc generateAirColumnUp(self: StructurePiece, region: BlockSource, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "structurepiece_generateAirColumnUp".} =
  let wx = self.getWorldX(x, z)
  var wy = self.getWorldY(y)
  let wz = self.getWorldZ(x, z)
  if not box.isInside(wx, wy, wz):
    return
  while not region.isEmptyBlock(wx, wy, wz) and wy < int32(region.maxHeight) - 1:
    discard region.setBlockAndData(wx, wy, wz, airBlock, 4)
    inc wy

proc fillColumnDown(self: StructurePiece, region: BlockSource, blk: FullBlock, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "structurepiece_fillColumnDown".} =
  var pos = BlockPos(x: self.getWorldX(x, z), y: self.getWorldY(y), z: self.getWorldZ(x, z))
  if not box.isInside(pos.x, pos.y, pos.z):
    return
  while true:
    if not region.isEmptyBlock(pos) and not region.getMaterial(pos).isLiquid:
      break
    if pos.y < 2:
      break
    discard region.setBlockAndData(pos, blk, 4, nil)
    dec pos.y
  if region.getBlockID(pos) == bid(mGrass):
    discard region.setBlockAndData(pos, makeFullBlock(bid(mDirt), 0), 4, nil)

proc getTotalWeight(T: typedesc[StructurePiece], weights: seq[PieceWeight]): int32 {.impl: "structurepiece_getTotalWeight".} =
  var any = false
  var total = 0'i32
  for w in weights:
    if w.maxPlaceCount > 0 and w.placeCount < w.maxPlaceCount:
      any = true
    total += w.weight
  if any: total else: -1

proc createChest(self: StructurePiece, region: BlockSource, box: BoundingBox, random: var Random, x: int32, y: int32, z: int32, facing: int32, lootTable: string): bool {.impl: "structurepiece_createChest".} =
  let wx = self.getWorldX(x, z)
  let wy = self.getWorldY(y)
  let wz = self.getWorldZ(x, z)
  let data = uint8(self.getOrientationData(asBlock(Block.mChest), cast[uint8](facing)))
  if not box.isInside(wx, wy, wz):
    return false
  let chestId = bid(mChest)
  if region.getBlockID(wx, wy, wz) == chestId:
    return false
  discard region.setBlockAndData(wx, wy, wz, chestId, data, 4)
  let be = region.getBlockEntity(wx, wy, wz)
  if be != nil:
    UtilLootTableUtils.fillChest(region.getLevel2(), ChestBlockEntity(be).container, random, lootTable)
  true

proc createDispenser(self: StructurePiece, region: BlockSource, box: BoundingBox, random: var Random, x: int32, y: int32, z: int32, facing: int32, lootTable: string): bool {.impl: "structurepiece_createDispenser".} =
  let wx = self.getWorldX(x, z)
  let wy = self.getWorldY(y)
  let wz = self.getWorldZ(x, z)
  if not box.isInside(wx, wy, wz):
    return false
  let id = bid(mDispenser)
  if region.getBlockID(wx, wy, wz) == id:
    return false
  self.placeBlock(region, makeFullBlock(id, cast[uint8](facing)), x, y, z, box)
  let be = region.getBlockEntity(wx, wy, wz)
  if be != nil:
    UtilLootTableUtils.fillChest(region.getLevel2(), DispenserBlockEntity(be).container, random, lootTable)
  true

proc createDoor(self: StructurePiece, region: BlockSource, box: BoundingBox, random: var Random, x: int32, y: int32, z: int32, facing: int32) {.impl: "structurepiece_createDoor".} =
  let wx = self.getWorldX(x, z)
  let wy = self.getWorldY(y)
  let wz = self.getWorldZ(x, z)
  if box.isInside(wx, wy, wz):
    DoorItem.place(region, wx, wy, wz, facing, asBlock(Block.mWoodenDoor))

proc createTag(self: StructurePiece): CompoundTag {.impl: "structurepiece_createTag".} =
  result = newCompoundTag()
  result.putInt("ID", int32(self.getType()))
  result.put("BB", self.boundingBox.createTag())
  result.putInt("orientation", self.orientation)
  result.putInt("gendepth", self.genDepth)
  self.addAdditionalSaveData(result)

proc loadFromTag(self: StructurePiece, tag: CompoundTag) {.impl: "structurepiece_loadFromTag".} =
  if tag.contains("BB"):
    let arr = tag.getIntArray("BB")
    self.boundingBox = BoundingBox(x0: arr.readInt(0), y0: arr.readInt(1), z0: arr.readInt(2),
      x1: arr.readInt(3), y1: arr.readInt(4), z1: arr.readInt(5))
  self.orientation = tag.getInt("orientation")
  self.genDepth = tag.getInt("genDepth")
  self.readAdditionalSaveData(tag)
