import api

proc construct(self: PodzolBlock, name: string, id: int32) {.impl: "podzolblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))

proc getResource(self: PodzolBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "podzolblock_getResource".} =
  int32(Block.mDirt.blockId.value)

proc getMobToSpawn(self: PodzolBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "podzolblock_getMobToSpawn".} =
  Block.mGrass.getMobToSpawn(region, pos)

proc destruct(self: PodzolBlock) {.impl: "podzolblock_destruct".} =
  Block_destruct(self)
