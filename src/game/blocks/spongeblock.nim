import api

proc nextFloat32(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc construct(self: SpongeBlock, name: string, id: int32, a2: Material) {.impl: "spongeblock_construct".} =
  construct(Block(self), name, id, a2)

proc buildDescriptionName(self: SpongeBlock, aux: uint8): string {.impl: "spongeblock_buildDescriptionName".} =
  var s = self.descriptionId
  if aux == 1:
    s.add ".wet"
  elif aux == 0:
    s.add ".dry"
  s.add ".name"
  I18n.get(s)

proc getSpawnResourcesAuxValue(self: SpongeBlock, aux: uint8): uint8 {.impl: "spongeblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc isValidAuxValue(self: SpongeBlock, a0: int32): bool {.impl: "spongeblock_isValidAuxValue".} =
  (a0 or 1) == 1

proc onPlace(self: SpongeBlock, a0: BlockSource, a1: BlockPos) {.impl: "spongeblock_onPlace".} =
  self.attemptAbsorbWater(a0, a1)

proc attemptAbsorbWater(self: SpongeBlock, region: BlockSource, pos: BlockPos) {.impl: "spongeblock_attemptAbsorbWater".} =
  if region.getData(pos) != 0:
    return
  if not self.performAbsorbWater(region, pos):
    return
  discard region.setBlockAndData(pos, self.blockId, 1, 3, nil)
  for i in 0 ..< 4:
    let level = region.getLevel2()
    let u1 = level.getRandom().genrand_int32()
    let u2 = level.getRandom().genrand_int32()
    let u3 = level.getRandom().genrand_int32()
    let u4 = level.getRandom().genrand_int32()
    let v = initVec3(pos)
    let p = Vec3(x: float32(float64(u1) * 2.3283064365386963e-10) + v.x, y: v.y + 0.25'f32,
      z: float32(float64(u2) * 2.3283064365386963e-10) + v.z)
    let d = Vec3(x: float32(float64(u3) * 2.3283064365386963e-10) * 0.5'f32 + -0.25'f32, y: 1'f32,
      z: float32(float64(u4) * 2.3283064365386963e-10) * 0.5'f32 + -0.25'f32)
    discard region.getLevel2().addParticle(ParticleType(1), p, d, 0)
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32(Block.mFlowingWater.blockId.value), nil)

proc neighborChanged(self: SpongeBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "spongeblock_neighborChanged".} =
  self.attemptAbsorbWater(a0, a1)

proc performAbsorbWater(self: SpongeBlock, region: BlockSource, pos: BlockPos): bool {.impl: "spongeblock_performAbsorbWater".} =
  var queue: seq[(BlockPos, uint32)]
  var head = 0
  queue.add (pos, 0'u32)
  var count = 0
  while head < queue.len:
    let (cur, dist) = queue[head]
    inc head
    for i in 0 ..< 6:
      let off = Facing.dIRECTION[i]
      let np = BlockPos(x: off.x + cur.x, y: off.y + cur.y, z: off.z + cur.z)
      if region.getMaterial(np).isType(MaterialType(5)):
        discard region.setBlock(np, BlockID(value: Block.mAir.blockId.value), 3)
        inc count
        if dist < 6:
          queue.add (np, dist + 1)
    if count > 0x40:
      break
  count != 0

proc animateTick(self: SpongeBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "spongeblock_animateTick".} =
  if a0.getData(a1) == 0:
    return
  let face = int(a2.genrand_int32() mod 6'u32)
  if face == 1:
    return
  let np = a1.relative(int8(face), 1)
  if a0.canProvideSupport(np, Facing.OPPOSITE_FACING[face], BlockSupportType(1)):
    return
  var v = initVec3(a1)
  if face == 0:
    v.y = v.y + -0.05'f32
    v.x = nextFloat32(a2) + v.x
    v.z = nextFloat32(a2) + v.z
  else:
    v.y = nextFloat32(a2) * 0.8'f32 + v.y
    let nx = Facing.NORMAL[face].x
    let f = nextFloat32(a2)
    if zfEq(nx, 0'f32):
      v.x = f + v.x
      if face == 3:
        v.z = v.z + 1.05'f32
      else:
        v.z = v.z + -0.05'f32
    else:
      v.z = f + v.z
      if face == 5:
        v.x = v.x + 1.05'f32
      else:
        v.x = v.x + -0.05'f32
  discard a0.getLevel2().addParticle(ParticleType(0x17), v, Vec3.ZERO, 0)

proc destruct(self: SpongeBlock) {.impl: "spongeblock_destruct".} =
  Block_destruct(self)
