import api, structurestypes
proc addAdditionalSaveData(self: StrongholdPiece, tag: CompoundTag) {.impl: "strongholdpiece_addAdditionalSaveData".} =
  tag.putInt("EntryDoor", int32(self.entryDoor))

proc readAdditionalSaveData(self: StrongholdPiece, tag: CompoundTag) {.impl: "strongholdpiece_readAdditionalSaveData".} =
  self.entryDoor = StrongholdPieceSmallDoorType(tag.getInt("EntryDoor"))

proc findAndCreatePieceFactory(T: typedesc[StrongholdPiece], name: string, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "strongholdpiece_findAndCreatePieceFactory".} =
  case name
  of "Straight": SHStraight.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "PrisonHall": SHPrisonHall.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "LeftTurn": SHLeftTurn.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "RightTurn": SHRightTurn.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "RoomCrossing": SHRoomCrossing.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "StraightStairsDown": SHStraightStairsDown.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "StairsDown": SHStairsDown.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "FiveCrossing": SHFiveCrossing.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "ChestCorridor": SHChestCorridor.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "Library": SHLibrary.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "PortalRoom": SHPortalRoom.createPiece(pieces, random, x, y, z, direction, genDepth)
  else: nil

proc generatePieceFromSmallDoor(T: typedesc[StrongholdPiece], start: SHStartPiece, pieces: var seq[StructurePiece], random: Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "strongholdpiece_generatePieceFromSmallDoor".} =
  var local = random
  if start.imposedPiece != "":
    let forced = StrongholdPiece.findAndCreatePieceFactory(start.imposedPiece, pieces, local, x, y, z, direction, genDepth)
    start.imposedPiece = ""
    if forced != nil:
      return forced
  let total = StructurePiece.getTotalWeight(start.pieceWeights)
  if total <= 0:
    return nil
  for attempt in 0 ..< 5:
    var r = cast[int32](local.genrand_int32() mod cast[uint32](total))
    var i = 0
    while i < start.pieceWeights.len:
      r = r -% start.pieceWeights[i].weight
      if r < 0:
        if (start.pieceWeights[i].maxPlaceCount != 0 and
            start.pieceWeights[i].maxPlaceCount <= start.pieceWeights[i].placeCount) or
            genDepth < start.pieceWeights[i].minDepth:
          break
        if start.pieceWeights[i].name == start.lastPlaced and start.pieceWeights.len > 1:
          break
        let piece = StrongholdPiece.findAndCreatePieceFactory(start.pieceWeights[i].name, pieces, local, x, y, z, direction, genDepth)
        if piece != nil:
          inc start.pieceWeights[i].placeCount
          start.lastPlaced = start.pieceWeights[i].name
          if start.pieceWeights[i].maxPlaceCount != 0 and
              start.pieceWeights[i].placeCount >= start.pieceWeights[i].maxPlaceCount:
            start.pieceWeights.delete(i)
          return piece
      inc i
  let box = SHFillerCorridor.findPieceBox(pieces, local, x, y, z, direction)
  if box.x0 <= box.x1 and box.y0 <= box.y1 and box.z0 <= box.z1 and box.y0 > 1:
    return newSHFillerCorridor(genDepth, local, box, direction)
  nil

proc generateAndAddPiece(self: StrongholdPiece, start: SHStartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "strongholdpiece_generateAndAddPiece".} =
  if genDepth > 50:
    return nil
  if abs(x - start.boundingBox.x0) > 112 or abs(z - start.boundingBox.z0) > 112:
    return nil
  let piece = StrongholdPiece.generatePieceFromSmallDoor(start, pieces, random, x, y, z, direction, genDepth + 1)
  if piece == nil:
    return nil
  pieces.add(piece)
  start.pendingChildren.add(unowned(piece))
  piece

proc generateSmallDoor(self: StrongholdPiece, region: BlockSource, random: var Random, box: BoundingBox, doorType: StrongholdPieceSmallDoorType, x: int32, y: int32, z: int32) {.impl: "strongholdpiece_generateSmallDoor".} =
  let r1 = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(11))
  discard r1.getMask()
  if int32(doorType) != 1:
    if int32(doorType) == 2:
      self.placeBlock(region, airBlock, (x + 1), y, z, box)
      self.placeBlock(region, airBlock, (x + 1), (y + 1), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), x, y, z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), x, (y + 1), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), x, (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), (x + 1), (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), (x + 2), (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), (x + 2), (y + 1), z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), (x + 2), y, z, box)
    else:
      if int32(doorType) != 3:
        self.generateBox(region, box, x, y, z, (x + 2), (y + 2), z, airBlock, airBlock, false)
        return
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, y, z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, (y + 1), z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 1), (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), (y + 2), z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), (y + 1), z, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), y, z, box)
      self.placeBlock(region, makeFullBlock(bid(mIronDoor), 0), (x + 1), y, z, box)
      self.placeBlock(region, makeFullBlock(bid(mWoodButton), lo8(self.getOrientationData(Block.mWoodButton, 4))), (x + 2), (y + 1), (z + 1), box)
      self.placeBlock(region, makeFullBlock(bid(mWoodButton), lo8(self.getOrientationData(Block.mWoodButton, 3))), (x + 2), (y + 1), (z - 1), box)
    return
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, y, z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, (y + 1), z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), x, (y + 2), z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 1), (y + 2), z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), (y + 2), z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), (y + 1), z, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), (x + 2), y, z, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodenDoor), 0), (x + 1), y, z, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodenDoor), lo8((1 shl int32(lo8(((r1.endBit + 1'u32) - r1.numBits)))))), (x + 1), (y + 1), z, box)

proc generateSmallDoorChildForward(self: StrongholdPiece, start: SHStartPiece, pieces: var seq[StructurePiece], random: var Random, xOffset: int32, yOffset: int32): StructurePiece {.impl: "strongholdpiece_generateSmallDoorChildForward".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0:
      return self.generateAndAddPiece(start, pieces, random, (xOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z1 + 1), 0, self.genDepth)
    of 1:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x0 - 1), (yOffset + self.boundingBox.y0), (xOffset + self.boundingBox.z0), 1, self.genDepth)
    of 2:
      return self.generateAndAddPiece(start, pieces, random, (xOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z0 - 1), 2, self.genDepth)
    of 3:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x1 + 1), (yOffset + self.boundingBox.y0), (xOffset + self.boundingBox.z0), 3, self.genDepth)
    else:
      discard

proc generateSmallDoorChildLeft(self: StrongholdPiece, start: SHStartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32): StructurePiece {.impl: "strongholdpiece_generateSmallDoorChildLeft".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0, 2:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x0 - 1), (yOffset + self.boundingBox.y0), (zOffset + self.boundingBox.z0), 1, self.genDepth)
    of 1, 3:
      return self.generateAndAddPiece(start, pieces, random, (zOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z0 - 1), 2, self.genDepth)
    else:
      discard

proc generateSmallDoorChildRight(self: StrongholdPiece, start: SHStartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32): StructurePiece {.impl: "strongholdpiece_generateSmallDoorChildRight".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0, 2:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x1 + 1), (yOffset + self.boundingBox.y0), (zOffset + self.boundingBox.z0), 3, self.genDepth)
    of 1, 3:
      return self.generateAndAddPiece(start, pieces, random, (zOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z1 + 1), 0, self.genDepth)
    else:
      discard

proc randomSmallDoor(self: StrongholdPiece, random: var Random): StrongholdPieceSmallDoorType {.impl: "strongholdpiece_randomSmallDoor".} =
  let r1 = random.genrand_int32()
  if (r1 mod 5'u32) > 3'u32:
    return StrongholdPieceSmallDoorType(0)
  else:
    return StrongholdPieceSmallDoorType([0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))])

proc destruct(self: StrongholdPiece) {.impl: "strongholdpiece_destruct".} =
  discard
