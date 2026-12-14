import api, structurestypes

proc createRandomShaftPiece(T: typedesc[MineshaftPiece], data: var MineshaftData, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "mineshaftpiece_createRandomShaftPiece".} =
  let r = random.genrand_int32() mod 100'u32
  if r > 0x4f:
    let box = MineshaftCrossing.findCrossing(pieces, random, x, y, z, direction)
    if box.x0 <= box.x1 and box.y0 <= box.y1 and box.z0 <= box.z1:
      return newMineshaftCrossing(data, genDepth, random, box, direction)
    return nil
  if r < 0x46:
    let box = MineshaftCorridor.findCorridorSize(pieces, random, x, y, z, direction)
    if box.x0 <= box.x1 and box.y0 <= box.y1 and box.z0 <= box.z1:
      return newMineshaftCorridor(data, genDepth, random, box, direction)
    return nil
  var box = BoundingBox(x0: x, y0: y - 5, z0: z, x1: x, y1: y + 2, z1: z)
  case direction
  of 0:
    box.x1 = x + 2
    box.z1 = z + 8
  of 1:
    box.x0 = x - 8
    box.z1 = z + 2
  of 2:
    box.x1 = x + 2
    box.z0 = z - 8
  of 3:
    box.x1 = x + 8
    box.z1 = z + 2
  else: discard
  if StructurePiece.findCollisionPiece(pieces, box) == nil and
      box.x0 <= box.x1 and box.y0 <= box.y1 and box.z0 <= box.z1:
    return newMineshaftStairs(data, genDepth, random, box, direction)
  nil

proc generateAndAddPiece(self: MineshaftPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "mineshaftpiece_generateAndAddPiece".} =
  if genDepth >= 9:
    return nil
  if abs(x - start.boundingBox.x0) >= 0x51:
    return nil
  if abs(z - start.boundingBox.z0) >= 0x51:
    return nil
  let piece = MineshaftPiece.createRandomShaftPiece(self.data, pieces, random, x, y, z, direction, genDepth + 1)
  if piece == nil:
    return nil
  pieces.add(piece)
  piece.addChildren(start, pieces, random)
  piece

proc createChest(self: MineshaftPiece, region: BlockSource, box: BoundingBox, random: var Random, x: int32, y: int32, z: int32, facing: int32, lootTable: string): bool {.impl: "mineshaftpiece_createChest".} =
  let wx = self.getWorldX(x, z)
  let wy = self.getWorldY(y)
  let wz = self.getWorldZ(x, z)
  if not box.isInside(wx, wy, wz):
    return false
  let pos = BlockPos(x: wx, y: wy, z: wz)
  let airBid = bid(mAir)
  if region.getBlockID(pos) != airBid:
    return false
  if region.getBlockID(BlockPos(x: wx, y: wy - 1, z: wz)) == airBid:
    return false
  let r = random.genrand_int32()
  let dir = if (r and 0x8000000'u32) != 0: lo8(BaseRailBlock.DIR_FLAT_X) else: lo8(BaseRailBlock.DIR_FLAT_Z)
  let data = uint8(self.getOrientationData(asBlock(Block.mRail), dir))
  discard region.setBlockAndData(pos, bid(mRail), data, 2, nil)
  let id = initEntityDefinitionIdentifier(EntityType(0x80062))
  let entity = EntityFactory.createSpawnedEntity(id, nil, initVec3(pos), Vec2.ZERO)
  if entity == nil:
    return false
  discard region.getLevel2().addEntity(region, entity)
  let comp = entity.getContainerComponent()
  if comp != nil:
    if comp.container != nil:
      UtilLootTableUtils.fillChest(region.getLevel2(), comp.container, random, lootTable)
  true

proc isSupportingBox(self: MineshaftPiece, x0: int32, x1: int32, region: BlockSource, y: int32, z: int32): bool {.impl: "mineshaftpiece_isSupportingBox".} =
  let a = self.getWorldPos(x0, y + 1, z)
  let b = self.getWorldPos(x1, y + 1, z)
  var x = a.x
  while x <= b.x:
    var wz = a.z
    while wz <= b.z:
      if region.getBlockID(x, a.y, wz).value == 0:
        return false
      inc wz
    inc x
  true

proc destruct(self: MineshaftPiece) {.impl: "mineshaftpiece_destruct".} =
  discard
