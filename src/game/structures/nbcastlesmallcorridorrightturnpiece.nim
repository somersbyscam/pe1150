import api, structurestypes
proc createPiece(T: typedesc[NBCastleSmallCorridorRightTurnPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlesmallcorridorrightturnpiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, 0, 0, 5, 7, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleSmallCorridorRightTurnPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      r2.isNeedingChest = (random.genrand_int32() mod 3'u32) == 0
      return r2
  return nil

proc construct(self: NBCastleSmallCorridorRightTurnPiece) {.impl: "nbcastlesmallcorridorrightturnpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleSmallCorridorRightTurnPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlesmallcorridorrightturnpiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box
  self.isNeedingChest = (random.genrand_int32() mod 3'u32) == 0

proc addChildren(self: NBCastleSmallCorridorRightTurnPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlesmallcorridorrightturnpiece_addChildren".} =
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 0, 1, true)

proc postProcess(self: NBCastleSmallCorridorRightTurnPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlesmallcorridorrightturnpiece_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 1, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 4, 5, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 0, 0, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 3, 1, 0, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 3, 0, 4, 3, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 2, 0, 4, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 2, 4, 4, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 3, 4, 1, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 3, 3, 4, 3, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  if self.isNeedingChest:
    let r1 = self.getWorldX(1, 3)
    let r2 = self.getWorldY(2)
    let r3 = self.getWorldZ(1, 3)
    if r1 >= box.x0:
      if r1 <= box.x1:
        if r3 >= box.z0:
          if r3 <= box.z1:
            if r2 >= box.y0:
              if r2 <= box.y1:
                self.isNeedingChest = false
                discard self.createChest(region, box, random, 1, 2, 3, 1, "loot_tables/chests/nether_bridge.json")
  self.generateBox(region, box, 0, 6, 0, 4, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 0'i32 .. 4'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc addAdditionalSaveData(self: NBCastleSmallCorridorRightTurnPiece, tag: CompoundTag) {.impl: "nbcastlesmallcorridorrightturnpiece_addAdditionalSaveData".} =
  tag.putBoolean("Chest", self.isNeedingChest)

proc readAdditionalSaveData(self: NBCastleSmallCorridorRightTurnPiece, tag: CompoundTag) {.impl: "nbcastlesmallcorridorrightturnpiece_readAdditionalSaveData".} =
  self.isNeedingChest = tag.getBoolean("Chest")

proc destruct(self: NBCastleSmallCorridorRightTurnPiece) {.impl: "nbcastlesmallcorridorrightturnpiece_destruct".} =
  discard

proc getType(self: NBCastleSmallCorridorRightTurnPiece): StructurePieceType {.impl: "nbcastlesmallcorridorrightturnpiece_getType".} =
  sptNBCastleSmallCorridorRightTurnPiece
