import api, structurestypes
proc createPiece(T: typedesc[SHChestCorridor], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shchestcorridor_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, 7, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHChestCorridor()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      r2.hasPlacedChest = false
      return r2
  return nil

proc construct(self: SHChestCorridor) {.impl: "shchestcorridor_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHChestCorridor, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shchestcorridor_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.hasPlacedChest = false

proc postProcess(self: SHChestCorridor, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shchestcorridor_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 4, 6, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 1, 0)
  let r1 = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(11))
  discard r1.getMask()
  self.generateBox(region, box, 1, 1, 6, 3, 3, 6, airBlock, airBlock, false)
  self.generateBox(region, box, 3, 1, 2, 3, 1, 4, makeFullBlock(bid(mStoneBrick), 0), airBlock, false)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 1, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 2, 1, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 2, 1, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 2, 1, 4, box)
  if not self.hasPlacedChest:
    let r2 = self.getWorldY(2)
    let r3 = self.getWorldX(3, 3)
    let r4 = self.getWorldZ(3, 3)
    if box.x0 <= r3:
      if box.x1 >= r3:
        if box.z0 <= r4:
          if box.z1 >= r4:
            if box.y0 <= r2:
              if box.y1 >= r2:
                self.hasPlacedChest = true
                discard self.createChest(region, box, random, 3, 2, 3, 1, "loot_tables/chests/stronghold_corridor.json")
  return true

proc addAdditionalSaveData(self: SHChestCorridor, tag: CompoundTag) {.impl: "shchestcorridor_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Chest", self.hasPlacedChest)

proc readAdditionalSaveData(self: SHChestCorridor, tag: CompoundTag) {.impl: "shchestcorridor_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.hasPlacedChest = tag.getBoolean("Chest")

proc addChildren(self: SHChestCorridor, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shchestcorridor_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 1, 1)

proc destruct(self: SHChestCorridor) {.impl: "shchestcorridor_destruct".} =
  discard

proc getType(self: SHChestCorridor): StructurePieceType {.impl: "shchestcorridor_getType".} =
  sptSHChestCorridor
