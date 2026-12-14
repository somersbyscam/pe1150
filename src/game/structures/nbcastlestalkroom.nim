import api, structurestypes
proc createPiece(T: typedesc[NBCastleStalkRoom], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlestalkroom_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -5, -3, 0, 13, 14, 13, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleStalkRoom()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleStalkRoom) {.impl: "nbcastlestalkroom_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleStalkRoom, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlestalkroom_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleStalkRoom, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlestalkroom_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 5, 3, true)
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 5, 11, true)

proc postProcess(self: NBCastleStalkRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlestalkroom_postProcess".} =
  self.generateBox(region, box, 0, 3, 0, 12, 4, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 5, 0, 12, 13, 12, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 5, 0, 1, 12, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 11, 5, 0, 12, 12, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 11, 4, 12, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 8, 5, 11, 10, 12, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 9, 11, 7, 12, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 0, 4, 12, 1, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 8, 5, 0, 10, 12, 1, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 9, 0, 7, 12, 1, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 11, 2, 10, 12, 10, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  var i = 1'i32
  while true:
    self.generateBox(region, box, i, 10, 0, i, 11, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.generateBox(region, box, i, 10, 12, i, 11, 12, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.generateBox(region, box, 0, 10, i, 0, 11, i, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.generateBox(region, box, 12, 10, i, 12, 11, i, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), i, 13, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), i, 13, 12, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), 0, 13, i, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), 12, 13, i, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), (i + 1), 13, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), (i + 1), 13, 12, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 0, 13, (i + 1), box)
    self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 12, 13, (i + 1), box)
    if (i + 2) >= 12:
      break
    i = (i + 2)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 0, 13, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 0, 13, 12, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 0, 13, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherFence), 0), 12, 13, 0, box)
  var j = 3'i32
  while true:
    self.generateBox(region, box, 1, 7, j, 1, 8, j, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.generateBox(region, box, 11, 7, j, 11, 8, j, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    if (j + 2) >= 10:
      break
    j = (j + 2)
  let r1 = self.getOrientationData(Block.mNetherBrickStairs, 3)
  var k = 4'i32
  while true:
    self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 5, (k + 1), k, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 6, (k + 1), k, box)
    self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 7, (k + 1), k, box)
    if (k - 4) > 0:
      if k > 8:
        if cast[uint32]((k - 9)) <= 1'u32:
          self.generateBox(region, box, 5, 8, k, 7, k, k, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
        if (k - 4) > 0:
          self.generateBox(region, box, 5, (k + 2), k, 7, (k + 5), k, airBlock, airBlock, false)
        if (k + 1) != 11:
          inc k
          continue
        else:
          break
      self.generateBox(region, box, 5, 5, k, 7, k, k, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
      if (k - 4) > 0:
        self.generateBox(region, box, 5, (k + 2), k, 7, (k + 5), k, airBlock, airBlock, false)
      if (k + 1) != 11:
        inc k
        continue
      else:
        break
    if cast[uint32]((k - 9)) <= 1'u32:
      self.generateBox(region, box, 5, 8, k, 7, k, k, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    if (k - 4) > 0:
      self.generateBox(region, box, 5, (k + 2), k, 7, (k + 5), k, airBlock, airBlock, false)
    if (k + 1) != 11:
      inc k
      continue
    else:
      break
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 5, 12, 11, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 6, 12, 11, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 7, 12, 11, box)
  self.generateBox(region, box, 5, 6, 7, 5, 7, 7, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 7, 6, 7, 7, 7, 7, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 5, 13, 12, 7, 13, 12, airBlock, airBlock, false)
  self.generateBox(region, box, 2, 5, 2, 3, 5, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 9, 3, 5, 10, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 4, 2, 5, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 9, 5, 2, 10, 5, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 9, 5, 9, 10, 5, 10, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 10, 5, 4, 10, 5, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r2 = self.getOrientationData(Block.mNetherBrickStairs, 0)
  let r3 = self.getOrientationData(Block.mNetherBrickStairs, 1)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r3)), 4, 5, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r3)), 4, 5, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r3)), 4, 5, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r3)), 4, 5, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r2)), 8, 5, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r2)), 8, 5, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r2)), 8, 5, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r2)), 8, 5, 10, box)
  self.generateBox(region, box, 3, 4, 4, 4, 4, 8, makeFullBlock(bid(mSoulSand), 0), makeFullBlock(bid(mSoulSand), 0), false)
  self.generateBox(region, box, 8, 4, 4, 9, 4, 8, makeFullBlock(bid(mSoulSand), 0), makeFullBlock(bid(mSoulSand), 0), false)
  self.generateBox(region, box, 3, 5, 4, 4, 5, 8, makeFullBlock(bid(mNetherWart), 0), makeFullBlock(bid(mNetherWart), 0), false)
  self.generateBox(region, box, 8, 5, 4, 9, 5, 8, makeFullBlock(bid(mNetherWart), 0), makeFullBlock(bid(mNetherWart), 0), false)
  self.generateBox(region, box, 4, 2, 0, 8, 2, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 4, 12, 2, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 0, 0, 8, 1, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 0, 9, 8, 1, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 0, 4, 3, 1, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 9, 0, 4, 12, 1, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for m in 4'i32 .. 8'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 12, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 11, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 10, box)
  var p = 12'i32
  for n in 0'i32 .. 2'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), p, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), p, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 6, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), p, -1, 6, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), p, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 8, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), p, -1, 8, box)
    dec p
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleStalkRoom) {.impl: "nbcastlestalkroom_destruct".} =
  discard

proc getType(self: NBCastleStalkRoom): StructurePieceType {.impl: "nbcastlestalkroom_getType".} =
  sptNBCastleStalkRoom
