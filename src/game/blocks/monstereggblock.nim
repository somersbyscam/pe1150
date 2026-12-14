import game/entity/entitytypes
import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: MonsterEggBlock, name: string, id: int32) {.impl: "monstereggblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x17)))

proc getVariant(self: MonsterEggBlock, a0: int32): int32 {.impl: "monstereggblock_getVariant".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff) - 1
  if v < 5: int32(v) else: 5

proc getResourceCount(self: MonsterEggBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "monstereggblock_getResourceCount".} =
  0

proc getResource(self: MonsterEggBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "monstereggblock_getResource".} =
  int32(Block.mCobblestone.blockId.value)

proc getSilkTouchItemInstance(self: MonsterEggBlock, a0: uint8): ItemInstance {.impl: "monstereggblock_getSilkTouchItemInstance".} =
  let host = case stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0)
    of 1: Block.mCobblestone
    of 2, 3, 4, 5: Block.mStoneBrick
    else: Block.mStone
  initItemInstance(int32(host.blockId.value), 1, 0)

proc getBlockIdFromData(self: MonsterEggBlock, a0: int32): BlockID {.impl: "monstereggblock_getBlockIdFromData".} =
  let host = case stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff)
    of 1: Block.mCobblestone
    of 2, 3, 4, 5: Block.mStoneBrick
    else: Block.mStone
  host.blockId

proc spawnResources(self: MonsterEggBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "monstereggblock_spawnResources".} =
  let level = a0.getLevel2()
  if not level.isClientSide():
    if level.getGameRules().getBool(GameRules.DO_TILE_DROPS):
      let spawner = level.getSpawner()
      var id: EntityDefinitionIdentifier
      id.construct(GlobalScope.entityTypeToString(EntityType(0x40b27), EntityTypeNamespaceRules(1)))
      let mob = spawner[].spawnMob(a0, id, nil, initVec3(a1), false, true, false)
      if not mob.isNil:
        mob.setPersistent()

proc buildDescriptionName(self: MonsterEggBlock, aux: uint8): string {.impl: "monstereggblock_buildDescriptionName".} =
  var s = "tile.monster_egg."
  case stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  of 1: s.add "cobble"
  of 2: s.add "brick"
  of 3: s.add "mossybrick"
  of 4: s.add "crackedbrick"
  of 5: s.add "chiseledbrick"
  else: s.add "stone"
  s.add ".name"
  I18n.get(s)

proc isCompatibleHostBlock(T: typedesc[MonsterEggBlock], a0: int32, a1: int32): bool {.impl: "monstereggblock_isCompatibleHostBlock".} =
  if int32(Block.mStone.blockId.value) == a0 or int32(Block.mCobblestone.blockId.value) == a0:
    return a1 == 0
  int32(Block.mStoneBrick.blockId.value) == a0

proc getDataForHostBlock(T: typedesc[MonsterEggBlock], a0: int32, a1: int32): int32 {.impl: "monstereggblock_getDataForHostBlock".} =
  let host = Block.mBlocks[a0]
  if host.isNil:
    return 0
  let v = stateGet(Block.mMonsterStoneEgg.getBlockState(BlockStateBlockStates(0x18)), a1 and 0xff)
  if v == 0:
    if host.isType(Block.mCobblestone):
      return 1
    if host.isType(Block.mStoneBrick):
      return 2
  else:
    let brick = host.isType(Block.mStoneBrick)
    if v - 1 < 3 and brick:
      return int32(v) + 2
  0

proc destruct(self: MonsterEggBlock) {.impl: "monstereggblock_destruct".} =
  Block_destruct(self)
