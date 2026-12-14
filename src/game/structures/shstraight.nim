import api, structurestypes
proc createPiece(T: typedesc[SHStraight], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shstraight_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, 7, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHStraight()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      r2.leftChild = ((not cast[int32](random.genrand_int32())) and 1) != 0
      r2.rightChild = ((not cast[int32](random.genrand_int32())) and 1) != 0
      return r2
  return nil

proc construct(self: SHStraight) {.impl: "shstraight_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHStraight, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shstraight_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.leftChild = ((not cast[int32](random.genrand_int32())) and 1) != 0
  self.rightChild = ((not cast[int32](random.genrand_int32())) and 1) != 0

proc postProcess(self: SHStraight, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shstraight_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 4, 6, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 1, 0)
  let r1 = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(11))
  discard r1.getMask()
  self.generateBox(region, box, 1, 1, 6, 3, 3, 6, airBlock, airBlock, false)
  self.maybeGenerateBlock(region, box, random, 0.1'f32, 1, 2, 1, bid(mTorch), lo8(self.getTorchData(1)))
  self.maybeGenerateBlock(region, box, random, 0.1'f32, 3, 2, 1, bid(mTorch), lo8(self.getTorchData(3)))
  self.maybeGenerateBlock(region, box, random, 0.1'f32, 1, 2, 5, bid(mTorch), lo8(self.getTorchData(1)))
  self.maybeGenerateBlock(region, box, random, 0.1'f32, 3, 2, 5, bid(mTorch), lo8(self.getTorchData(3)))
  if self.leftChild:
    self.generateBox(region, box, 0, 1, 2, 0, 3, 4, airBlock, airBlock, false)
  if self.rightChild:
    self.generateBox(region, box, 4, 1, 2, 4, 3, 4, airBlock, airBlock, false)
  return true

proc addAdditionalSaveData(self: SHStraight, tag: CompoundTag) {.impl: "shstraight_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Left", self.leftChild)
  tag.putBoolean("Right", self.rightChild)

proc readAdditionalSaveData(self: SHStraight, tag: CompoundTag) {.impl: "shstraight_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.leftChild = tag.getBoolean("Left")
  self.rightChild = tag.getBoolean("Right")

proc addChildren(self: SHStraight, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shstraight_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 1, 1)
  if self.leftChild:
    discard self.generateSmallDoorChildLeft(SHStartPiece(start), pieces, random, 1, 2)
  if self.rightChild:
    discard self.generateSmallDoorChildRight(SHStartPiece(start), pieces, random, 1, 2)

proc destruct(self: SHStraight) {.impl: "shstraight_destruct".} =
  discard

proc getType(self: SHStraight): StructurePieceType {.impl: "shstraight_getType".} =
  sptSHStraight
