import api, structurestypes
proc createPiece(T: typedesc[NBCastleEntrance], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastleentrance_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -5, -3, 0, 13, 14, 13, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleEntrance()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleEntrance) {.impl: "nbcastleentrance_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleEntrance, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastleentrance_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleEntrance, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastleentrance_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 5, 3, true)

proc postProcess(self: NBCastleEntrance, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastleentrance_postProcess".} =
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
  self.generateBox(region, box, 5, 8, 0, 7, 8, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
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
  self.generateBox(region, box, 4, 2, 0, 8, 2, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 4, 12, 2, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 0, 0, 8, 1, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 0, 9, 8, 1, 12, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 0, 4, 3, 1, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 9, 0, 4, 12, 1, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for k in 4'i32 .. 8'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 12, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 11, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 10, box)
  var n = 12'i32
  for m in 0'i32 .. 2'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 6, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 6, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), m, -1, 8, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), n, -1, 8, box)
    dec n
  self.generateBox(region, box, 5, 5, 5, 7, 5, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 1, 6, 6, 4, 6, airBlock, airBlock, false)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), 6, 0, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mFlowingLava), 0), 6, 5, 6, box)
  let r1 = self.getWorldX(6, 6)
  let r2 = self.getWorldY(5)
  let r3 = self.getWorldZ(6, 6)
  let c1 = r1 < box.x0
  if not c1:
    let c2 = r1 > box.x1
    if not c2:
      let c3 = r3 < box.z0
      if not c3:
        let c4 = r3 > box.z1
        if not c4:
          let c5 = r2 < box.y0
          if not c5:
            let c6 = r2 > box.y1
            if not c6:
              Block.mBlocks[int32(bid(mFlowingLava).value)].tick(region, BlockPos(x: r1, y: r2, z: r3), random)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleEntrance) {.impl: "nbcastleentrance_destruct".} =
  discard

proc getType(self: NBCastleEntrance): StructurePieceType {.impl: "nbcastleentrance_getType".} =
  sptNBCastleEntrance
