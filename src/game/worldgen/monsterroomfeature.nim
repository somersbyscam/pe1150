import api
import game/worldgen/worldgentypes

proc construct(self: MonsterRoomFeature) {.impl: "monsterroomfeature_construct".} =
  construct(Feature(self), nil)

proc place(self: MonsterRoomFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "monsterroomfeature_place".} =
  let rx = cast[int32](random.genrand_int32() and 1)
  let rz = cast[int32](random.genrand_int32() and 1)
  let xr = rx + 2
  let zr = rz + 2
  let x0 = pos.x - xr - 1
  let x1 = pos.x + xr + 1
  let z0 = pos.z - zr - 1
  let z1 = pos.z + zr + 1
  var holes = 0'i32
  for xx in x0 .. x1:
    for yy in pos.y - 1 .. pos.y + 4:
      for zz in z0 .. z1:
        let p = BlockPos(x: xx, y: yy, z: zz)
        let mat = region.getMaterial(p)
        if yy == pos.y - 1 and not mat.isSolid():
          return false
        if yy == pos.y + 4 and not mat.isSolid():
          return false
        if (xx == x0 or xx == x1 or zz == z0 or zz == z1) and yy == pos.y and region.isEmptyBlock(p):
          if region.isEmptyBlock(BlockPos(x: xx, y: yy + 1, z: zz)):
            holes = holes + 1
  if not (cast[uint32](holes - 1) < 5):
    return false
  for xx in x0 .. x1:
    var yy = pos.y + 3
    while true:
      for zz in z0 .. z1:
        let p = BlockPos(x: xx, y: yy, z: zz)
        if xx == x0 or yy == pos.y - 1 or zz == z0 or xx == x1 or yy == pos.y + 4 or zz == z1:
          if not (yy < 0) and not region.getMaterial(BlockPos(x: xx, y: yy - 1, z: zz)).isSolid():
            discard region.removeBlock(xx, yy, zz)
          elif region.getMaterial(p).isSolid():
            if yy == pos.y - 1 and (random.genrand_int32() and 3) != 0:
              discard self.setBlockAndData(region, p, FullBlock(id: Block.mMossyCobblestone.blockId, data: 0))
            else:
              discard self.setBlockAndData(region, p, FullBlock(id: Block.mCobblestone.blockId, data: 0))
        else:
          discard region.removeBlock(xx, yy, zz)
      let more = pos.y <= yy
      yy = yy - 1
      if not more: break
  for c in 0 ..< 2:
    for t in 0 ..< 3:
      let dz = cast[int32](random.genrand_int32() mod cast[uint32](zr * 2 + 1)) - zr
      let dx = cast[int32](random.genrand_int32() mod cast[uint32](xr * 2 + 1)) - xr
      let p = BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)
      if region.isEmptyBlock(p):
        var n = 0
        if region.getMaterial(BlockPos(x: p.x - 1, y: p.y, z: p.z)).isSolid(): inc n
        if region.getMaterial(BlockPos(x: p.x + 1, y: p.y, z: p.z)).isSolid(): inc n
        if region.getMaterial(BlockPos(x: p.x, y: p.y, z: p.z - 1)).isSolid(): inc n
        if region.getMaterial(BlockPos(x: p.x, y: p.y, z: p.z + 1)).isSolid(): inc n
        if n == 1:
          let data = cast[uint8](self.getFacingDataId(region, p, dx, dz))
          discard self.setBlockAndData(region, p, FullBlock(id: Block.mChest.blockId, data: data))
          let be = region.getBlockEntity(p)
          if be != nil:
            UtilLootTableUtils.fillChest(region.getLevel2(), ChestBlockEntity(be).container, random,
              "loot_tables/chests/simple_dungeon.json")
          break
  discard self.setBlockAndData(region, pos, FullBlock(id: Block.mMobSpawner.blockId, data: 0))
  let spawner = region.getBlockEntity(pos)
  if spawner != nil:
    MobSpawnerBlockEntity(spawner).getSpawner().setEntityId(EntityType(self.getRandomEntityId(random)))
  true

proc getFacingDataId(self: MonsterRoomFeature, region: BlockSource, pos: BlockPos, a2: int32, a3: int32): int32 {.impl: "monsterroomfeature_getFacingDataId".} =
  var north = false
  if 0 < a3:
    if not region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)):
      return 2
  elif a3 < 0:
    north = true
    if not region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)):
      return 3
  if 0 < a2:
    if not region.isEmptyBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)):
      return 4
  elif a2 < 0:
    if not region.isEmptyBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)):
      return 5
    if a3 >= 1:
      return 2
    if north:
      return 3
    return 5
  if a3 < 1 and not north:
    return (if 0 < a2: 4'i32 else: 2'i32)
  (if a3 < 1: 3'i32 else: 2'i32)

proc getRandomEntityId(self: MonsterRoomFeature, random: var Random): int32 {.impl: "monsterroomfeature_getRandomEntityId".} =
  const ids = [0x110b22'i32, 0x30b20, 0x30b20, 0x40b23]
  ids[int(random.genrand_int32() and 3)]

proc destruct(self: MonsterRoomFeature) {.impl: "monsterroomfeature_destruct".} =
  discard
