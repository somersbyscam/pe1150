import api
import game/blocks/blockstypes

proc construct(self: CocoaBlock, name: string, id: int32) {.impl: "cocoablock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(8)))
  self.setSolid(false)
  self.setTicking(true)
  self.renderLayer = BlockRenderLayer(5)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc breakCocoa(self: CocoaBlock, region: BlockSource, pos: BlockPos) =
  self.spawnResources(region, pos, int32(region.getData(pos)), 0'f32, 0)
  discard region.setBlockAndData(pos, FullBlock(id: BlockID.AIR, data: 0), 3, nil)

proc tick(self: CocoaBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "cocoablock_tick".} =
  if not self.canSurvive(region, pos):
    self.breakCocoa(region, pos)
  else:
    if region.getLevel2().getRandom().genrand_int32() mod 5'u32 == 0:
      let data = region.getData(pos)
      let age = stateValue(Block.mCocoa, 1, data)
      if int32(age) < 2:
        discard region.setBlockAndData(pos, self.blockId, stateWith(self, 1, data, age + 1), 3, nil)

proc getAge(T: typedesc[CocoaBlock], aux: int32): int32 {.impl: "cocoablock_getAge".} =
  int32(stateValue(Block.mCocoa, 1, uint8(aux and 0xff)))

proc canSurvive(self: CocoaBlock, region: BlockSource, pos: BlockPos): bool {.impl: "cocoablock_canSurvive".} =
  let dir = int(stateValue(self, 0xc, region.getData(pos)))
  let full = region.getBlockAndData(BlockPos(x: pos.x + Direction.STEP_X[dir], y: pos.y, z: pos.z + Direction.STEP_Z[dir]))
  if full.id.value == Block.mLog.blockId.value:
    return RotatedPillarBlock.getType(int32(full.data)) == 3
  false

proc onPlace(self: CocoaBlock, region: BlockSource, pos: BlockPos) {.impl: "cocoablock_onPlace".} =
  if not self.canSurvive(region, pos):
    self.breakCocoa(region, pos)

proc getVisualShape(self: CocoaBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "cocoablock_getVisualShape".} =
  let dir = stateValue(self, 0xc, aux)
  let age = stateValue(Block.mCocoa, 1, aux)
  if dir < 4:
    let i1 = int32(age * 2 + 5)
    let s = float32(int32(age * 2 + 4))
    let k = 0.03125'f32
    var x0, y0, z0, x1, z1: float32
    y0 = (12.0'f32 - float32(i1)) * 0.0625'f32
    case dir
    of 0:
      x0 = 0.5'f32 - k * s
      z0 = (15.0'f32 - s) * 0.0625'f32
      x1 = k * s + 0.5'f32
      z1 = 0.9375'f32
    of 1:
      z0 = 0.5'f32 - k * s
      x1 = (s + 1.0'f32) * 0.0625'f32
      z1 = k * s + 0.5'f32
      x0 = 0.0625'f32
    of 2:
      x0 = 0.5'f32 - k * s
      x1 = k * s + 0.5'f32
      z1 = (s + 1.0'f32) * 0.0625'f32
      z0 = 0.0625'f32
    else:
      x0 = (15.0'f32 - s) * 0.0625'f32
      z0 = 0.5'f32 - s * k
      z1 = s * k + 0.5'f32
      x1 = 0.9375'f32
    bufferAABB.set(x0, y0, z0, x1, 0.75'f32, z1)
  bufferAABB

proc getPlacementDataValue(self: CocoaBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "cocoablock_getPlacementDataValue".} =
  var f = 2'u8
  if 1 < uint8(face):
    f = uint8(face)
  int32(Direction.DIRECTION_OPPOSITE[int(uint8(Direction.FACING_DIRECTION[int(f)]))])

proc neighborChanged(self: CocoaBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "cocoablock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    self.breakCocoa(region, pos)

proc spawnResources(self: CocoaBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "cocoablock_spawnResources".} =
  let level = region.getLevel2()
  let age = stateValue(Block.mCocoa, 1, uint8(aux and 0xff))
  var i = 0'i32
  while true:
    discard self.popResource(region, pos, initItemInstance(Item.mDye_powder, 1, 3))
    inc i
    if not (i < int32(age > 1) + 1):
      break
  if (level.getRandom().genrand_int32() and 1) != 0:
    discard self.popResource(region, pos, initItemInstance(Item.mDye_powder, 1, 3))

proc asItemInstance(self: CocoaBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "cocoablock_asItemInstance".} =
  initItemInstance(Item.mDye_powder, 1, 3)

proc onFertilized(self: CocoaBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "cocoablock_onFertilized".} =
  let data = region.getData(pos)
  let age = stateValue(Block.mCocoa, 1, data)
  if int32(age) < 2:
    if not region.getLevel2().isClientSide():
      discard region.setBlockAndData(pos, self.blockId, stateWith(self, 1, data, age + 1), 2, nil)
    return true
  false

proc canBeSilkTouched(self: CocoaBlock): bool {.impl: "cocoablock_canBeSilkTouched".} =
  false

proc destruct(self: CocoaBlock) {.impl: "cocoablock_destruct".} =
  Block_destruct(self)
