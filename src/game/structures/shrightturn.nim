import api, structurestypes
proc createPiece(T: typedesc[SHRightTurn], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shrightturn_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHRightTurn()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: SHRightTurn) {.impl: "shrightturn_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHRightTurn, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shrightturn_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box

proc postProcess(self: SHRightTurn, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shrightturn_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 4, 4, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 1, 0)
  self.generateBox(region, box, (if (self.orientation and -2) != 2: 0'i32 else: 4), 1, 1, (if (self.orientation and -2) != 2: 0'i32 else: 4), 3, 3, (if (self.orientation and -2) != 2: airBlock else: airBlock), (if (self.orientation and -2) != 2: airBlock else: airBlock), false)
  return true

proc addChildren(self: SHRightTurn, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shrightturn_addChildren".} =
  if (self.orientation and -2) != 2:
    discard self.generateSmallDoorChildLeft(SHStartPiece(start), pieces, random, 1, 1)
  else:
    discard self.generateSmallDoorChildRight(SHStartPiece(start), pieces, random, 1, 1)

proc destruct(self: SHRightTurn) {.impl: "shrightturn_destruct".} =
  discard

proc getType(self: SHRightTurn): StructurePieceType {.impl: "shrightturn_getType".} =
  sptSHRightTurn
