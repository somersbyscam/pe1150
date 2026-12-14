import api, structurestypes
import game/entity/entitytypes

proc inheritBiomeFlags(self: VillagePiece, start: StartPiece) =
  if start != nil:
    self.isDesert = start.isDesert
    self.isSavannah = start.isSavannah
    self.isTaiga = start.isTaiga
    self.isAbandoned = start.isAbandoned
    if self.isAbandoned:
      self.selector = VillagePiece.mossyStoneSelector

proc construct(self: VillagePiece) {.impl: "villagepiece_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.horizPos = -1
  self.villagerCount = 0
  self.isDesert = false
  self.isSavannah = false
  self.isTaiga = false
  self.isAbandoned = false
  self.selector = nil

proc construct(self: VillagePiece, start: StartPiece, genDepth: int32) {.impl: "villagepiece_constructV2".} =
  self.orientation = 0xff
  self.genDepth = genDepth
  self.horizPos = -1
  self.villagerCount = 0
  self.isDesert = false
  self.isSavannah = false
  self.isTaiga = false
  self.isAbandoned = false
  self.selector = nil
  self.inheritBiomeFlags(start)

proc addAdditionalSaveData(self: VillagePiece, tag: CompoundTag) {.impl: "villagepiece_addAdditionalSaveData".} =
  tag.putInt("HPos", self.horizPos)
  tag.putInt("VCount", self.villagerCount)
  tag.putBoolean("Desert", self.isDesert)
  tag.putBoolean("Savannah", self.isSavannah)
  tag.putBoolean("Taiga", self.isTaiga)
  tag.putBoolean("Abandoned", self.isAbandoned)

proc readAdditionalSaveData(self: VillagePiece, tag: CompoundTag) {.impl: "villagepiece_readAdditionalSaveData".} =
  self.horizPos = tag.getInt("HPos")
  self.villagerCount = tag.getInt("VCount")
  self.isDesert = tag.getBoolean("Desert")
  self.isSavannah = tag.getBoolean("Savannah")
  self.isTaiga = tag.getBoolean("Taiga")
  self.isAbandoned = tag.getBoolean("Abandoned")
  if self.isAbandoned:
    self.selector = VillagePiece.mossyStoneSelector

proc spawnVillagers(self: VillagePiece, region: BlockSource, box: BoundingBox, a2: int32, a3: int32, a4: int32, a5: int32) {.impl: "villagepiece_spawnVillagers".} =
  var i = self.villagerCount
  while i < a5:
    let wx = self.getWorldX(a2 + i, a4)
    let wy = self.getWorldY(a3)
    let wz = self.getWorldZ(a2 + i, a4)
    let v = Vec3(x: float32(wx), y: float32(wy), z: float32(wz))
    var bp: BlockPos
    bp.construct(v)
    if region.hasBlock(bp):
      if not self.isAbandoned:
        discard self.getVillagerProfession(0)
        var event = "minecraft:spawn_farmer"
        case self.getVillagerProfession(0)
        of 1: event = "minecraft:spawn_librarian"
        of 2: event = "minecraft:spawn_cleric"
        of 3: event = "minecraft:spawn_armorer"
        of 4: event = "minecraft:spawn_butcher"
        else: event = "minecraft:spawn_farmer"
        let spawner = region.getLevel2().getSpawner()
        var id: EntityDefinitionIdentifier
        id.construct("minecraft", GlobalScope.entityTypeToString(EntityType(0x30f), EntityTypeNamespaceRules(0)), event)
        let mob = spawner[].spawnMob(region, id, nil, Vec3(x: v.x + 0.5'f32, y: v.y, z: v.z + 0.5'f32), false, true, false)
        if not mob.isNil:
          mob.setPersistent()
          self.villagerCount = self.villagerCount + 1
      else:
        let spawner = region.getLevel2().getSpawner()
        var id: EntityDefinitionIdentifier
        id.construct("minecraft", GlobalScope.entityTypeToString(EntityType(0x30b2c), EntityTypeNamespaceRules(0)), "from_village")
        let mob = spawner[].spawnMob(region, id, nil, Vec3(x: v.x + 0.5'f32, y: v.y, z: v.z + 0.5'f32), false, true, false)
        if not mob.isNil:
          mob.setPersistent()
          ZombieVillager(mob).setSpawnedFromVillage()
          self.villagerCount = self.villagerCount + 1
    inc i

proc getVillagerProfession(self: VillagePiece, index: int32): int32 {.impl: "villagepiece_getVillagerProfession".} =
  0

proc biomeBlock(self: VillagePiece, blk: FullBlock): FullBlock {.impl: "villagepiece_biomeBlock".} =
  let id = blk.id
  if self.isDesert:
    if id == bid(mLog) or id == bid(mLog2) or id == bid(mCobblestone) or id == bid(mMossyCobblestone):
      return makeFullBlock(bid(mSandStone), 0)
    if id == bid(mWoodPlanks):
      return makeFullBlock(bid(mSandStone), 2)
    if id == bid(mOakStairs) or id == bid(mStoneStairs):
      return makeFullBlock(bid(mSandstoneStairs), blk.data)
    if id == bid(mGrassPathBlock):
      return makeFullBlock(bid(mSandStone), 0)
    return blk
  if self.isSavannah:
    if id == bid(mLog) or id == bid(mLog2):
      return makeFullBlock(bid(mLog2), 0)
    if id == bid(mWoodPlanks) or id == bid(mFence):
      return makeFullBlock(id, 4)
    if id == bid(mOakStairs):
      return makeFullBlock(bid(mAcaciaStairs), blk.data)
    if id == bid(mWoodenDoor):
      return makeFullBlock(bid(mWoodenDoorAcacia), blk.data)
    return blk
  if self.isTaiga:
    if id == bid(mLog) or id == bid(mLog2):
      return makeFullBlock(bid(mLog), 1)
    if id == bid(mWoodPlanks) or id == bid(mFence):
      return makeFullBlock(id, 1)
    if id == bid(mOakStairs):
      return makeFullBlock(bid(mSpruceStairs), blk.data)
    if id == bid(mWoodenDoor):
      return makeFullBlock(bid(mWoodenDoorSpruce), blk.data)
    return blk
  blk

proc generateHouseNorthernLeft(self: VillagePiece, start: StartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32): StructurePiece {.impl: "villagepiece_generateHouseNorthernLeft".} =
  case self.orientation
  of 0, 2:
    self.generateAndAddPiece(start, pieces, random, self.boundingBox.x0 - 1, yOffset + self.boundingBox.y0,
      zOffset + self.boundingBox.z0, 1, self.genDepth)
  of 1, 3:
    self.generateAndAddPiece(start, pieces, random, zOffset + self.boundingBox.x0, yOffset + self.boundingBox.y0,
      self.boundingBox.z0 - 1, 2, self.genDepth)
  else:
    nil

proc generateAndAddPiece(self: VillagePiece, start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "villagepiece_generateAndAddPiece".} =
  if genDepth > 0x32:
    return nil
  if abs(x - start.boundingBox.x0) > 0x70:
    return nil
  if abs(z - start.boundingBox.z0) > 0x70:
    return nil
  let piece = VillagePiece.generatePieceFromSmallDoor(start, pieces, random, x, y, z, direction, genDepth + 1)
  if piece == nil:
    return nil
  start.pendingHouses.add(unowned(piece))
  pieces.add(piece)
  piece

proc generateHouseNorthernRight(self: VillagePiece, start: StartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32): StructurePiece {.impl: "villagepiece_generateHouseNorthernRight".} =
  case self.orientation
  of 0, 2:
    self.generateAndAddPiece(start, pieces, random, self.boundingBox.x1 + 1, yOffset + self.boundingBox.y0,
      zOffset + self.boundingBox.z0, 3, self.genDepth)
  of 1, 3:
    self.generateAndAddPiece(start, pieces, random, zOffset + self.boundingBox.x0, yOffset + self.boundingBox.y0,
      self.boundingBox.z1 + 1, 0, self.genDepth)
  else:
    nil

proc generateAndAddRoadPiece(self: VillagePiece, start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "villagepiece_generateAndAddRoadPiece".} =
  if genDepth > start.size + 3:
    return nil
  if abs(x - start.boundingBox.x0) > 0x70:
    return nil
  if abs(z - start.boundingBox.z0) > 0x70:
    return nil
  var n = Math.nextInt(random, 3, 5) * 7
  while n > 6:
    let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 3, 3, n, direction)
    if StructurePiece.findCollisionPiece(pieces, box) == nil:
      if box.x1 < box.x0 or box.y1 < box.y0 or box.z1 < box.z0:
        return nil
      if box.y0 < 0xb:
        return nil
      let road = newStraightRoad(start, genDepth, random, box, direction)
      pieces.add(road)
      start.pendingRoads.add(unowned(StructurePiece(road)))
      return road
    n -= 7
  nil

proc getAverageGroundHeight(self: VillagePiece, region: BlockSource, box: BoundingBox): int32 {.impl: "villagepiece_getAverageGroundHeight".} =
  let b = self.boundingBox
  if b.z0 > b.z1:
    return -1
  var total = 0'i32
  var count = 0'i32
  for z in b.z0 .. b.z1:
    for x in b.x0 .. b.x1:
      if box.y1 > 0x3f and box.x0 <= x and x <= box.x1 and box.z0 <= z and z <= box.z1 and box.y0 < 0x41:
        var h = int32(int16(region.getAboveTopSolidBlock(x, z, false, false)))
        if h < 0x40:
          h = 0x40
        total += h
        inc count
  if count == 0:
    return -1
  total div count

proc isOkBox(T: typedesc[VillagePiece], box: BoundingBox): bool {.impl: "villagepiece_isOkBox".} =
  10 < box.y0

proc placeBlock(self: VillagePiece, region: BlockSource, blk: FullBlock, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "villagepiece_placeBlock".} =
  StructurePiece_placeBlock(self, region, self.biomeBlock(blk), x, y, z, box)

proc placeBlock(self: VillagePiece, region: BlockSource, blk: FullBlock, random: Random, selector: BlockSelector, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "villagepiece_placeBlockV2".} =
  if selector == nil:
    self.placeBlock(region, blk, x, y, z, box)
  else:
    var copy = random
    selector.next(copy, x, y, z, false)
    self.placeBlock(region, selector.next, x, y, z, box)

proc generateBoxPieces(self: VillagePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, edge: FullBlock, fill: FullBlock, skipAir: bool, chance: float32, alt: FullBlock) {.impl: "villagepiece_generateBoxPieces".} =
  let e = self.biomeBlock(edge)
  let f = self.biomeBlock(fill)
  StructurePiece_generateBox(self, region, box, x0, y0, z0, x1, y1, z1, e, f, skipAir)

proc generateBoxPieces(self: VillagePiece, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z0: int32, x1: int32, y1: int32, z1: int32, skipAir: bool, blk: FullBlock, random: var Random, selector: BlockSelector) {.impl: "villagepiece_generateBoxPiecesV2".} =
  if selector == nil:
    StructurePiece_generateBox(self, region, box, x0, y0, z0, x1, y1, z1, blk, makeFullBlock(bid(mCobblestone), 0), skipAir)
  else:
    self.generateBox(region, box, x0, y0, z0, x1, y1, z1, skipAir, random, selector)

proc fillColumnDown(self: VillagePiece, region: BlockSource, blk: FullBlock, x: int32, y: int32, z: int32, box: BoundingBox) {.impl: "villagepiece_fillColumnDown".} =
  StructurePiece_fillColumnDown(self, region, self.biomeBlock(blk), x, y, z, box)

proc createDoor(self: VillagePiece, region: BlockSource, box: BoundingBox, random: var Random, x: int32, y: int32, z: int32, facing: int32) {.impl: "villagepiece_createDoor".} =
  let door = self.biomeBlock(makeFullBlock(bid(mWoodenDoor), 0))
  let pos = self.getWorldPos(x, y, z)
  if box.isInside(pos.x, pos.y, pos.z):
    DoorItem.place(region, pos.x, pos.y, pos.z, facing, blockAt(Block.mBlocks, door.id.value))

proc findAndCreatePieceFactory(T: typedesc[VillagePiece], start: StartPiece, weight: var PieceWeight, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "villagepiece_findAndCreatePieceFactory".} =
  if weight.name == "SimpleHouse":
    return SimpleHouse.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  if weight.name == "SmallTemple":
    return SmallTemple.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  if weight.name == "BookHouse":
    return BookHouse.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  if weight.name == "SmallHut":
    return SmallHut.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  if weight.name == "PigHouse":
    return PigHouse.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  if weight.name == "DoubleFarmland":
    let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 0xd, 4, 9, direction)
    if StructurePiece.findCollisionPiece(pieces, box) == nil:
      return newDoubleFarmland(start, genDepth, random, box, direction)
  elif weight.name == "Farmland":
    let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 7, 4, 9, direction)
    if StructurePiece.findCollisionPiece(pieces, box) == nil:
      return newFarmland(start, genDepth, random, box, direction)
  else:
    if weight.name == "Smithy":
      return Smithy.createPiece(start, pieces, random, x, y, z, direction, genDepth)
    if weight.name == "TwoRoomHouse":
      return TwoRoomHouse.createPiece(start, pieces, random, x, y, z, direction, genDepth)
  nil

proc generatePieceFromSmallDoor(T: typedesc[VillagePiece], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "villagepiece_generatePieceFromSmallDoor".} =
  let total = StructurePiece.getTotalWeight(start.pieceWeights)
  if total > 0:
    for attempt in 0 ..< 5:
      var k = int32(random.genrand_int32() mod cast[uint32](total))
      var i = 0
      while i < start.pieceWeights.len:
        k -= start.pieceWeights[i].weight
        if k < 0:
          let w = start.pieceWeights[i]
          if (w.maxPlaceCount != 0 and w.maxPlaceCount <= w.placeCount) or genDepth < w.minDepth:
            break
          if w.name == start.lastPlaced and start.pieceWeights.len > 1:
            break
          let piece = VillagePiece.findAndCreatePieceFactory(start, start.pieceWeights[i], pieces, random, x, y, z, direction, genDepth)
          if piece != nil:
            inc start.pieceWeights[i].placeCount
            start.lastPlaced = w.name
            let pw = start.pieceWeights[i]
            if pw.maxPlaceCount == 0 or pw.placeCount < pw.maxPlaceCount:
              return piece
            start.pieceWeights.delete(i)
            return piece
        inc i
    let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 3, 4, 2, direction)
    if StructurePiece.findCollisionPiece(pieces, box) == nil and box.x0 <= box.x1 and
        box.y0 <= box.y1 and box.z0 <= box.z1:
      return newLightPost(start, genDepth, random, box, direction)
  nil

proc destruct(self: VillagePiece) {.impl: "villagepiece_destruct".} =
  discard
