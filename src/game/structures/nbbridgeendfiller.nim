import api, structurestypes
proc createPiece(T: typedesc[NBBridgeEndFiller], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbbridgeendfiller_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -3, 0, 5, 10, 8, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBBridgeEndFiller()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      r2.selfSeed = cast[int32]((random.genrand_int32() shr 1))
      return r2
  return nil

proc construct(self: NBBridgeEndFiller) {.impl: "nbbridgeendfiller_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBBridgeEndFiller, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbbridgeendfiller_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box
  self.selfSeed = cast[int32]((random.genrand_int32() shr 1))

proc postProcess(self: NBBridgeEndFiller, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbbridgeendfiller_postProcess".} =
  var local: Random
  local.setSeed(cast[uint32](self.selfSeed))
  for i in 0'i32 .. 4'i32:
    let r1 = local.genrand_int32()
    self.generateBox(region, box, i, 3, 0, i, 3, int32((r1 and 7'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    let r2 = local.genrand_int32()
    self.generateBox(region, box, i, 4, 0, i, 4, int32((r2 and 7'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r3 = local.genrand_int32()
  self.generateBox(region, box, 0, 5, 0, 0, 5, int32((r3 and 7'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r4 = local.genrand_int32()
  self.generateBox(region, box, 4, 5, 0, 4, 5, int32((r4 and 7'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r5 = local.genrand_int32()
  self.generateBox(region, box, 0, 2, 0, 0, 2, int32((r5 mod 5'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r6 = local.genrand_int32()
  self.generateBox(region, box, 1, 2, 0, 1, 2, int32((r6 mod 5'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r7 = local.genrand_int32()
  self.generateBox(region, box, 2, 2, 0, 2, 2, int32((r7 mod 5'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r8 = local.genrand_int32()
  self.generateBox(region, box, 3, 2, 0, 3, 2, int32((r8 mod 5'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  let r9 = local.genrand_int32()
  self.generateBox(region, box, 4, 2, 0, 4, 2, int32((r9 mod 5'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for j in 0'i32 .. 4'i32:
    let r10 = local.genrand_int32()
    self.generateBox(region, box, j, 0, 0, j, 0, int32((r10 mod 3'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    let r11 = local.genrand_int32()
    self.generateBox(region, box, j, 1, 0, j, 1, int32((r11 mod 3'u32)), makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc addAdditionalSaveData(self: NBBridgeEndFiller, tag: CompoundTag) {.impl: "nbbridgeendfiller_addAdditionalSaveData".} =
  tag.putInt("Seed", self.selfSeed)

proc readAdditionalSaveData(self: NBBridgeEndFiller, tag: CompoundTag) {.impl: "nbbridgeendfiller_readAdditionalSaveData".} =
  self.selfSeed = tag.getInt("Seed")

proc destruct(self: NBBridgeEndFiller) {.impl: "nbbridgeendfiller_destruct".} =
  discard

proc getType(self: NBBridgeEndFiller): StructurePieceType {.impl: "nbbridgeendfiller_getType".} =
  sptNBBridgeEndFiller
