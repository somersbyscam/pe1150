import api
import game/blocks/blockstypes

proc construct(self: FaceDirectionalBlock, name: string, id: int32, material: Material) {.impl: "facedirectionalblock_construct".} =
  construct(Block(self), name, id, material)

const faceFlipTable = [
  [0'i32, 0, 0, 0, 2, 1], [0'i32, 0, 3, 3, 1, 2], [3'i32, 3, 0, 0, 0, 3],
  [0'i32, 0, 0, 0, 3, 0], [1'i32, 1, 3, 0, 0, 0], [2'i32, 2, 0, 3, 0, 0]]

const mappedFaceTable = [
  [2'i8, 3, 1, 0, 5, 4], [3'i8, 2, 1, 0, 5, 4], [0'i8, 1, 2, 3, 4, 5],
  [0'i8, 1, 3, 2, 4, 5], [0'i8, 1, 5, 4, 2, 3], [0'i8, 1, 5, 4, 3, 2]]
proc setFaceFlipping(self: FaceDirectionalBlock, aux: int32, outFlip: ptr int32) {.impl: "facedirectionalblock_setFaceFlipping".} =
  let facing = blockStateValue(self.getBlockState(BlockStateBlockStates(0xf)), uint8(aux and 0xff))
  if facing < 6:
    let flips = cast[ptr UncheckedArray[int32]](outFlip)
    for i in 0 ..< 6:
      flips[i] = faceFlipTable[facing][i]

proc getMappedFace(self: FaceDirectionalBlock, face: int8, aux: int32): int32 {.impl: "facedirectionalblock_getMappedFace".} =
  let facing = blockStateValue(self.getBlockState(BlockStateBlockStates(0xf)), uint8(aux and 0xff))
  int32(mappedFaceTable[facing][face])

proc getPlacementDataValue(self: FaceDirectionalBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "facedirectionalblock_getPlacementDataValue".} =
  let dir = Block.getPlacementFacingAll(entity, pos, 180'f32)
  if dir == 1:
    return 0
  if dir != 0: int32(dir) else: 1

proc destruct(self: FaceDirectionalBlock) {.impl: "facedirectionalblock_destruct".} =
  Block_destruct(self)
