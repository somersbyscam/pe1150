import api, structurestypes
proc createPiece(T: typedesc[NBCastleSmallCorridorLeftTurnPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlesmallcorridorleftturnpiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, 0, 0, 5, 7, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleSmallCorridorLeftTurnPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      r2.isNeedingChest = (random.genrand_int32() mod 3'u32) == 0
      return r2
  return nil

proc construct(self: NBCastleSmallCorridorLeftTurnPiece) {.impl: "nbcastlesmallcorridorleftturnpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleSmallCorridorLeftTurnPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlesmallcorridorleftturnpiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box
  self.isNeedingChest = (random.genrand_int32() mod 3'u32) == 0

proc addChildren(self: NBCastleSmallCorridorLeftTurnPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlesmallcorridorleftturnpiece_addChildren".} =
  discard self.generateChildLeft(NBStartPiece(start), pieces, random, 0, 1, true)

proc postProcess(self: NBCastleSmallCorridorLeftTurnPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlesmallcorridorleftturnpiece_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 1, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 4, 5, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 4, 2, 0, 4, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 3, 1, 4, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 3, 3, 4, 4, 3, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 2, 0, 0, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 4, 3, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 3, 4, 1, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 3, 3, 4, 3, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  if self.isNeedingChest:
    let r1 = self.getWorldX(3, 3)
    let r2 = self.getWorldY(2)
    let r3 = self.getWorldZ(3, 3)
    if r1 >= box.x0:
      if r1 <= box.x1:
        if r3 >= box.z0:
          if r3 <= box.z1:
            if r2 >= box.y0:
              if r2 <= box.y1:
                self.isNeedingChest = false
                discard self.createChest(region, box, random, 3, 2, 3, 1, "loot_tables/chests/nether_bridge.json")
  self.generateBox(region, box, 0, 6, 0, 4, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 0'i32 .. 4'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc addAdditionalSaveData(self: NBCastleSmallCorridorLeftTurnPiece, tag: CompoundTag) {.impl: "nbcastlesmallcorridorleftturnpiece_addAdditionalSaveData".} =
  tag.putBoolean("Chest", self.isNeedingChest)

proc readAdditionalSaveData(self: NBCastleSmallCorridorLeftTurnPiece, tag: CompoundTag) {.impl: "nbcastlesmallcorridorleftturnpiece_readAdditionalSaveData".} =
  self.isNeedingChest = tag.getBoolean("Chest")

proc destruct(self: NBCastleSmallCorridorLeftTurnPiece) {.impl: "nbcastlesmallcorridorleftturnpiece_destruct".} =
  discard

proc getType(self: NBCastleSmallCorridorLeftTurnPiece): StructurePieceType {.impl: "nbcastlesmallcorridorleftturnpiece_getType".} =
  sptNBCastleSmallCorridorLeftTurnPiece
