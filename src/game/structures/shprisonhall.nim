import api, structurestypes
proc createPiece(T: typedesc[SHPrisonHall], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shprisonhall_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -1, 0, 9, 5, 11, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHPrisonHall()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: SHPrisonHall) {.impl: "shprisonhall_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHPrisonHall, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shprisonhall_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box

proc postProcess(self: SHPrisonHall, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shprisonhall_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 8, 4, 10, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 1, 0)
  self.generateBox(region, box, 1, 1, 10, 3, 3, 10, airBlock, airBlock, false)
  self.generateBox(region, box, 4, 1, 1, 4, 3, 1, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 3, 4, 3, 3, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 7, 4, 3, 7, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 9, 4, 3, 9, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 4, 4, 3, 6, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  self.generateBox(region, box, 5, 1, 5, 7, 3, 5, makeFullBlock(bid(mIronFence), 0), makeFullBlock(bid(mIronFence), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), 4, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), 4, 3, 8, box)
  return true

proc addChildren(self: SHPrisonHall, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shprisonhall_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 1, 1)

proc destruct(self: SHPrisonHall) {.impl: "shprisonhall_destruct".} =
  discard

proc getType(self: SHPrisonHall): StructurePieceType {.impl: "shprisonhall_getType".} =
  sptSHPrisonHall
