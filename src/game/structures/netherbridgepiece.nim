import api, structurestypes
proc construct(self: NetherBridgePiece) {.impl: "netherbridgepiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NetherBridgePiece, genDepth: int32) {.impl: "netherbridgepiece_constructV2".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = genDepth

proc updatePieceWeight(self: NetherBridgePiece, weights: var seq[PieceWeight]): int32 {.impl: "netherbridgepiece_updatePieceWeight".} =
  var any = false
  var total = 0'i32
  for w in weights:
    if w.maxPlaceCount > 0 and w.placeCount < w.maxPlaceCount:
      any = true
    total += w.weight
  if any: total else: -1

proc findAndCreateBridgePieceFactory(T: typedesc[NetherBridgePiece], name: string, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "netherbridgepiece_findAndCreateBridgePieceFactory".} =
  case name
  of "BridgeStraight": NBBridgeStraight.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "BridgeCrossing": NBBridgeCrossing.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "RoomCrossing": NBRoomCrossing.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "StairsRoom": NBStairsRoom.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "MonsterThrone": NBMonsterThrone.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleEntrance": NBCastleEntrance.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleSmallCorridorPiece": NBCastleSmallCorridorPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleSmallCorridorRightTurnPiece": NBCastleSmallCorridorRightTurnPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleSmallCorridorLeftTurnPiece": NBCastleSmallCorridorLeftTurnPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleCorridorStairsPiece": NBCastleCorridorStairsPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleCorridorTBalconyPiece": NBCastleCorridorTBalconyPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleSmallCorridorCrossingPiece": NBCastleSmallCorridorCrossingPiece.createPiece(pieces, random, x, y, z, direction, genDepth)
  of "CastleStalkRoom": NBCastleStalkRoom.createPiece(pieces, random, x, y, z, direction, genDepth)
  else: nil

proc generatePiece(T: typedesc[NetherBridgePiece], start: NBStartPiece, weights: var seq[PieceWeight], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "netherbridgepiece_generatePiece".} =
  let total = StructurePiece.getTotalWeight(weights)
  if weights.len > 0 and genDepth < 31 and total > 0:
    for attempt in 0 ..< 5:
      var r = cast[int32](random.genrand_int32() mod cast[uint32](total))
      var i = 0
      while i < weights.len:
        r = r -% weights[i].weight
        if r < 0:
          if (weights[i].maxPlaceCount != 0 and weights[i].maxPlaceCount <= weights[i].placeCount) or
              genDepth < weights[i].minDepth:
            break
          if weights[i].name == start.lastPlaced and not weights[i].allowInRow:
            break
          let piece = NetherBridgePiece.findAndCreateBridgePieceFactory(weights[i].name, pieces, random, x, y, z, direction, genDepth)
          if piece != nil:
            inc weights[i].placeCount
            start.lastPlaced = weights[i].name
            if weights[i].maxPlaceCount != 0 and weights[i].placeCount >= weights[i].maxPlaceCount:
              weights.delete(i)
            return piece

        inc i
  NBBridgeEndFiller.createPiece(pieces, random, x, y, z, direction, genDepth)

proc generateAndAddPiece(self: NetherBridgePiece, start: NBStartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32, isCastle: bool): StructurePiece {.impl: "netherbridgepiece_generateAndAddPiece".} =
  if abs(x - start.boundingBox.x0) < 113 and abs(z - start.boundingBox.z0) < 113:
    var piece: StructurePiece
    if isCastle:
      piece = NetherBridgePiece.generatePiece(start, start.castleWeights, pieces, random, x, y, z, direction, genDepth + 1)
    else:
      piece = NetherBridgePiece.generatePiece(start, start.bridgeWeights, pieces, random, x, y, z, direction, genDepth + 1)
    if piece == nil:
      return nil
    pieces.add(piece)
    start.pendingChildren.add(unowned(piece))
    return piece
  let filler = NBBridgeEndFiller.createPiece(pieces, random, x, y, z, direction, genDepth)
  if filler != nil:
    pieces.add(filler)
    start.pendingChildren.add(unowned(filler))
  filler

proc generateChildForward(self: NetherBridgePiece, start: NBStartPiece, pieces: var seq[StructurePiece], random: var Random, xOffset: int32, yOffset: int32, isCastle: bool): StructurePiece {.impl: "netherbridgepiece_generateChildForward".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0:
      return self.generateAndAddPiece(start, pieces, random, (xOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z1 + 1), 0, self.genDepth, isCastle)
    of 1:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x0 - 1), (yOffset + self.boundingBox.y0), (xOffset + self.boundingBox.z0), 1, self.genDepth, isCastle)
    of 2:
      return self.generateAndAddPiece(start, pieces, random, (xOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z0 - 1), 2, self.genDepth, isCastle)
    of 3:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x1 + 1), (yOffset + self.boundingBox.y0), (xOffset + self.boundingBox.z0), 3, self.genDepth, isCastle)
    else:
      discard

proc generateChildLeft(self: NetherBridgePiece, start: NBStartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32, isCastle: bool): StructurePiece {.impl: "netherbridgepiece_generateChildLeft".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0, 2:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x0 - 1), (yOffset + self.boundingBox.y0), (zOffset + self.boundingBox.z0), 1, self.genDepth, isCastle)
    of 1, 3:
      return self.generateAndAddPiece(start, pieces, random, (zOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z0 - 1), 2, self.genDepth, isCastle)
    else:
      discard

proc generateChildRight(self: NetherBridgePiece, start: NBStartPiece, pieces: var seq[StructurePiece], random: var Random, yOffset: int32, zOffset: int32, isCastle: bool): StructurePiece {.impl: "netherbridgepiece_generateChildRight".} =
  if cast[uint32](self.orientation) > 3'u32:
    return nil
  else:
    case self.orientation
    of 0, 2:
      return self.generateAndAddPiece(start, pieces, random, (self.boundingBox.x1 + 1), (yOffset + self.boundingBox.y0), (zOffset + self.boundingBox.z0), 3, self.genDepth, isCastle)
    of 1, 3:
      return self.generateAndAddPiece(start, pieces, random, (zOffset + self.boundingBox.x0), (yOffset + self.boundingBox.y0), (self.boundingBox.z1 + 1), 0, self.genDepth, isCastle)
    else:
      discard

proc generateLightPost(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32) {.impl: "netherbridgepiece_generateLightPost".} =
  let r1 = self.getWorldX(a3, a5)
  let r2 = self.getWorldY(a4)
  let r3 = self.getWorldZ(a3, a5)
  if r1 >= box.x0:
    if r1 <= box.x1:
      if r3 >= box.z0:
        if r3 <= box.z1:
          if r2 >= box.y0:
            if r2 <= box.y1:
              if region.isEmptyBlock(BlockPos(x: r1, y: r2, z: r3)):
                if region.isEmptyBlock(BlockPos(x: r1, y: (r2 + 1), z: r3)):
                  if region.isEmptyBlock(BlockPos(x: r1, y: (r2 + 2), z: r3)):
                    if region.isEmptyBlock(BlockPos(x: r1, y: (r2 + 3), z: r3)):
                      discard region.setBlockAndData(BlockPos(x: r1, y: r2, z: r3), bid(mNetherFence), 0, 2, nil)
                      discard region.setBlockAndData(BlockPos(x: r1, y: (r2 + 1), z: r3), bid(mNetherFence), 0, 2, nil)
                      discard region.setBlockAndData(BlockPos(x: r1, y: (r2 + 2), z: r3), bid(mNetherFence), 0, 2, nil)
                      discard region.setBlockAndData(BlockPos(x: r1, y: (r2 + 3), z: r3), bid(mNetherFence), 0, 2, nil)
                      self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), (a6 + a3), (a4 + 3), (a7 + a5), box)
                      self.placeBlock(region, makeFullBlock(bid(mGlowStone), 0), (a6 + a3), (a4 + 2), (a7 + a5), box)

proc generateLightPostFacingRight(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox, a3: int32, a4: int32, a5: int32) {.impl: "netherbridgepiece_generateLightPostFacingRight".} =
  self.generateLightPost(region, random, box, a3, a4, a5, 1, 0)

proc generateLightPostFacingLeft(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox, a3: int32, a4: int32, a5: int32) {.impl: "netherbridgepiece_generateLightPostFacingLeft".} =
  self.generateLightPost(region, random, box, a3, a4, a5, -1, 0)

proc generateLightPostFacingUp(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox, a3: int32, a4: int32, a5: int32) {.impl: "netherbridgepiece_generateLightPostFacingUp".} =
  self.generateLightPost(region, random, box, a3, a4, a5, 0, 1)

proc generateLightPostFacingDown(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox, a3: int32, a4: int32, a5: int32) {.impl: "netherbridgepiece_generateLightPostFacingDown".} =
  self.generateLightPost(region, random, box, a3, a4, a5, 0, -1)

proc isOkBox(T: typedesc[NetherBridgePiece], box: BoundingBox): bool {.impl: "netherbridgepiece_isOkBox".} =
  10 < box.y0

proc postProcess(self: NetherBridgePiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "netherbridgepiece_postProcess".} =
  if region == nil:
    return false
  var x = box.x0
  while x <= box.x1:
    var y = box.y0
    while y <= box.y1:
      var z = box.z0
      while z <= box.z1:
        let pos = BlockPos(x: x, y: y, z: z)
        if region.getChunkAt(pos) != nil:

          let id = region.getBlockID(pos)
          if id == bid(mStillLava) or id == bid(mFlowingLava):
            let blk = blockAt(Block.mBlocks, id.value)
            blk.neighborChanged(region, pos, BlockPos(x: x, y: y + 1, z: z))
            blk.neighborChanged(region, pos, BlockPos(x: x, y: y - 1, z: z))
            blk.neighborChanged(region, pos, BlockPos(x: x + 1, y: y, z: z))
            blk.neighborChanged(region, pos, BlockPos(x: x - 1, y: y, z: z))
            blk.neighborChanged(region, pos, BlockPos(x: x, y: y, z: z - 1))
            blk.neighborChanged(region, pos, BlockPos(x: x, y: y, z: z + 1))
        inc z
      inc y
    inc x
  true

proc addAdditionalSaveData(self: NetherBridgePiece, tag: CompoundTag) {.impl: "netherbridgepiece_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: NetherBridgePiece, tag: CompoundTag) {.impl: "netherbridgepiece_readAdditionalSaveData".} =
  discard

proc destruct(self: NetherBridgePiece) {.impl: "netherbridgepiece_destruct".} =
  discard
