import api
import game/blocks/blockstypes

proc construct(self: ConcretePowderBlock, name: string, id: int32) {.impl: "concretepowderblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(0xe)))

proc tryTouchWater(self: ConcretePowderBlock, region: BlockSource, pos: BlockPos, aux: uint8): bool {.impl: "concretepowderblock_tryTouchWater".} =
  var touched = false
  for face in 1'i8 .. 5'i8:
    if region.getMaterial(pos.neighbor(face)).isType(MaterialType(5)):
      touched = true
      break
  if touched:
    discard region.setBlockAndData(pos, FullBlock(id: Block.mConcrete.blockId, data: aux), 3, nil)
  touched

proc shouldStopFalling(self: ConcretePowderBlock, entity: Entity): bool {.impl: "concretepowderblock_shouldStopFalling".} =
  if entity.getEntityTypeId() == 0x42:
    let region = entity.getRegion()
    if region.getMaterial(initBlockPos(entity.getPos())).isType(MaterialType(5)):
      let full = FallingBlock(entity).getBlock()
      if self.tryTouchWater(entity.getRegion(), initBlockPos(entity.getPos()), full.data):
        entity.remove()
        return false
  entity.onGround

proc neighborChanged(self: ConcretePowderBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "concretepowderblock_neighborChanged".} =
  if not self.tryTouchWater(region, pos, region.getData(pos)):
    HeavyBlock_neighborChanged(self, region, pos, neighborPos)

proc onPlace(self: ConcretePowderBlock, region: BlockSource, pos: BlockPos) {.impl: "concretepowderblock_onPlace".} =
  if not self.tryTouchWater(region, pos, region.getData(pos)):
    HeavyBlock_onPlace(self, region, pos)

proc getSpawnResourcesAuxValue(self: ConcretePowderBlock, aux: uint8): uint8 {.impl: "concretepowderblock_getSpawnResourcesAuxValue".} =
  aux

proc getDustColor(self: ConcretePowderBlock, aux: uint8): Color {.impl: "concretepowderblock_getDustColor".} =
  dyeMapColors[int(stateValue(self, 0x18, aux))]

proc getMapColor(self: ConcretePowderBlock, region: BlockSource, pos: BlockPos): Color {.impl: "concretepowderblock_getMapColor".} =
  let idx = stateValue(self, 0x18, region.getData(pos))
  if idx < 0x10:
    return dyeMapColors[idx]
  Block_getMapColor(self, region, pos)

proc buildDescriptionName(self: ConcretePowderBlock, aux: uint8): string {.impl: "concretepowderblock_buildDescriptionName".} =
  let idx = 0xf - int(aux)
  let colorName = if idx >= 0 and idx < 16: DyePowderItem.COLOR_DESCS[idx] else: ""
  I18n.get(self.descriptionId & "." & colorName & ".name")

proc isValidAuxValue(self: ConcretePowderBlock, aux: int32): bool {.impl: "concretepowderblock_isValidAuxValue".} =
  uint32(aux) < 0x10

proc destruct(self: ConcretePowderBlock) {.impl: "concretepowderblock_destruct".} =
  Block_destruct(self)
