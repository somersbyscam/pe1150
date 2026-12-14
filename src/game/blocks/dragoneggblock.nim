import api

proc construct(self: DragonEggBlock, name: string, id: int32) {.impl: "dragoneggblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x2001000)

proc getDustColor(self: DragonEggBlock, aux: uint8): Color {.impl: "dragoneggblock_getDustColor".} =
  Color.NIL

proc attack(self: DragonEggBlock, player: Player, pos: BlockPos): bool {.impl: "dragoneggblock_attack".} =
  self.teleport(player.getRegion(), player.random, pos)
  true

proc teleport(self: DragonEggBlock, region: BlockSource, random: var Random, pos: BlockPos) {.impl: "dragoneggblock_teleport".} =
  if not region.getLevel2().isClientSide():
    for i in 0 ..< 1000:
      let r1 = random.genrand_int32()
      let r2 = random.genrand_int32()
      let r3 = random.genrand_int32()
      let r4 = random.genrand_int32()
      let dy = int32(r3 and 7) - int32(r4 and 7)
      var y = 0'i32
      if -1 < dy:
        y = dy
      if int32(region.maxHeight) < dy:
        y = int32(region.maxHeight)
      let r5 = random.genrand_int32()
      let r6 = random.genrand_int32()
      let p = BlockPos(x: (int32(r1 and 0xf) - int32(r2 and 0xf)) + pos.x, y: y + pos.y, z: (int32(r5 and 0xf) - int32(r6 and 0xf)) + pos.z)
      if region.isEmptyBlock(p):
        let dx = pos.x - p.x
        let adx = if 0 < dx: dx else: -dx
        let dyy = pos.y - p.y
        let ady = if 0 < dyy: dyy else: -dyy
        let dz = pos.z - p.z
        let adz = if 0 < dz: dz else: -dz
        let data = (cast[uint32](dyy) shr 6 and 0x2000000'u32) or (cast[uint32](dx) shr 7 and 0x1000000'u32) or
          (cast[uint32](ady) shl 8) or cast[uint32](adz) or (cast[uint32](dz) shr 5 and 0x4000000'u32) or (cast[uint32](adx) shl 16)
        region.getLevel2().broadcastLevelEvent(LevelEvent(0x7da), initVec3(pos), cast[int32](data), nil)
        discard region.setBlockAndData(p, FullBlock(id: Block.mDragonEgg.blockId, data: 0), 3, nil)
        discard region.removeBlock(pos)
        return

proc use(self: DragonEggBlock, player: Player, pos: BlockPos): bool {.impl: "dragoneggblock_use".} =
  self.teleport(player.getRegion(), player.random, pos)
  true

proc destruct(self: DragonEggBlock) {.impl: "dragoneggblock_destruct".} =
  Block_destruct(self)
