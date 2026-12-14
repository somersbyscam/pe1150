import api
import game/blocks/blockstypes

const flowerNames = [
  ["dandelion", "", "", "", "", "", "", "", ""],
  ["poppy", "blueOrchid", "allium", "houstonia", "tulipRed", "tulipOrange", "tulipWhite", "tulipPink", "oxeyeDaisy"]]

proc construct(self: FlowerBlock, name: string, id: int32, flowerType: FlowerBlockType) {.impl: "flowerblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  self.flowerType = flowerType
  self.renderLayer = BlockRenderLayer(6)

proc onFertilized(self: FlowerBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "flowerblock_onFertilized".} =
  let level = region.getLevel2()
  for steps in 0x10'i32 ..< 0x40'i32:
    var x = pos.x
    var y = pos.y + 1
    var z = pos.z
    if self.randomWalk(region, x, y, z, steps):
      let p = BlockPos(x: x, y: y, z: z)
      if region.getBlockID(p).value == 0:
        let r = level.getRandom().genrand_int32()
        var chosen = Block.mYellowFlower
        var other = Block.mRedFlower
        if Block(self) == Block.mRedFlower:
          chosen = Block.mRedFlower
          other = Block.mYellowFlower
        if (r and 7) == 0:
          chosen = other
        if chosen != nil and chosen.canSurvive(region, p):
          discard region.setBlockAndData(p, FullBlock(id: chosen.blockId, data: 0), 3, nil)
  true

proc randomWalk(self: FlowerBlock, region: BlockSource, x: var int32, y: var int32, z: var int32, steps: int32): bool {.impl: "flowerblock_randomWalk".} =
  let level = region.getLevel2()
  if steps <= 15:
    return false
  var i = 0'i32
  while true:
    x = cast[int32](uint32(x) - 1 + level.getRandom().genrand_int32() mod 3)
    let a = level.getRandom().genrand_int32()
    let b = level.getRandom().genrand_int32()
    y = y + cast[int32]((b mod 3) * (a mod 3 - 1)) div 2
    z = cast[int32](uint32(z) - 1 + level.getRandom().genrand_int32() mod 3)
    if region.getBlockID(x, y - 1, z).value != Block.mGrass.blockId.value:
      return false
    if region.isSolidBlockingBlock(x, y, z):
      return false
    inc i
    if not (i < (steps + (if steps < 0: 15'i32 else: 0'i32)) shr 4):
      break
  true
proc getSpawnResourcesAuxValue(self: FlowerBlock, aux: uint8): uint8 {.impl: "flowerblock_getSpawnResourcesAuxValue".} =
  aux

proc randomlyModifyPosition(self: FlowerBlock, pos: BlockPos): Vec3 {.impl: "flowerblock_randomlyModifyPosition".} =
  var v = initVec3(pos)
  let seed = cast[uint32](pos.randomSeed())
  v.x = v.x + -0.17499999701976776'f32 + float32((seed shr 16) and 0xf) * 0.023333333432674408'f32
  let scale = if Block.mYellowFlower == nil: 0.3499999940395355'f32 else: 0.10000000149011612'f32
  v.y = (float32((seed shr 20) and 0xf) * 0.06666667014360428'f32 + -1'f32) * scale + v.y
  v.z = float32((seed shr 24) and 0xf) * 0.023333333432674408'f32 + -0.17499999701976776'f32 + v.z
  v

proc getAABB(self: FlowerBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "flowerblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let shape = self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.set(shape.min, shape.max)
  bufferAABB.move(self.randomlyModifyPosition(pos))
  bufferAABB

proc buildDescriptionName(self: FlowerBlock, aux: uint8): string {.impl: "flowerblock_buildDescriptionName".} =
  let v = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  let idx = if v < 9: int(v) else: 0
  I18n.get(self.descriptionId & "." & flowerNames[int(self.flowerType)][idx] & ".name")
proc destruct(self: FlowerBlock) {.impl: "flowerblock_destruct".} =
  Block_destruct(self)
