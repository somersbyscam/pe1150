import api
import gfxparticlestypes

proc construct(self: var ParticleEngine, options: Options, level: Level, textures: MceTextureGroup, seasons: var SeasonsRenderer) {.impl: "particleengine_construct".} =
  self.level = level
  self.seasonsRenderer = addr seasons
  construct(self.random)
  let common = MceRenderMaterialGroup.common
  self.materials[0] = newMceMaterialPtr(common, "particles_opaque")
  self.materials[1] = newMceMaterialPtr(common, "particles_alpha")
  self.materials[2] = newMceMaterialPtr(common, "particles_blend")
  self.maxParticles[5] = 0x18
  self.maxParticles[4] = 0x18
  self.maxParticles[9] = 0x18
  self.maxParticles[18] = 0x80
  self.maxParticles[29] = 0x28
  self.clear()

proc clear(self: var ParticleEngine) {.impl: "particleengine_clear".} =
  for layer in 0 .. 2:
    for tex, list in self.layers[layer].mpairs:
      for p in list:
        if p != nil:
          p.destruct()
      list.setLen(0)
  for pool in self.pools.mitems:
    for p in pool:
      if p != nil:
        p.destruct()
    pool.setLen(0)
  for i in 0 ..< 45:
    self.maxParticles[i] = 0
    self.counts[i] = 0

proc destruct(self: var ParticleEngine) {.impl: "particleengine_destruct".} =
  self.clear()
  for i in countdown(2, 0):
    self.materials[i].destruct()
  for c in self.customParticles:
    if c != nil:
      c.destruct()
  self.customParticles.setLen(0)
  for i in countdown(3, 0):
    self.layers[i].clear()
  for i in countdown(44, 0):
    for p in self.pools[i]:
      if p != nil:
        p.destruct()
    self.pools[i].setLen(0)

proc plain[T: Particle](region: BlockSource, kind: ParticleType): T =
  new(result)
  construct(Particle(result), region, kind)

proc create(self: var ParticleEngine, kind: ParticleType): Particle {.impl: "particleengine_create".} =
  let player = self.level.getPrimaryLocalPlayer()
  if player == nil:
    return nil
  let region = player.getRegion()
  case ord(kind)
  of 1:
    let p = plain[BubbleParticle](region, kind)
    p.color.r = 1'f32
    p.color.g = 1'f32
    p.color.b = 1'f32
    p.setSize(0.02'f32)
    result = p
  of 2:
    result = newCritParticle(region, ParticleType(2))
  of 3:
    result = newBlockForceFieldParticle(region, ParticleType(3))
  of 4, 9:
    let p = plain[SmokeParticle](region, kind)
    p.baseSize = 0
    p.noPhysics = false
    result = p
  of 5, 6:
    let p = plain[ExplodeParticle](region, kind)
    p.noPhysics = false
    result = p
  of 7:
    result = newFlameParticle(region, ParticleType(7))
  of 8:
    result = newLavaParticle(region, ParticleType(8))
  of 10:
    let p = plain[RedDustParticle](region, ParticleType(10))
    p.baseSize = 0
    p.noPhysics = false
    result = p
  of 11:
    let p = plain[RisingRedDustParticle](region, ParticleType(11))
    p.baseSize = 0
    p.rise = 0
    p.unke4 = 0x20
    result = p
  of 12:
    let p = plain[BreakingItemParticle](region, ParticleType(12))
    p.item = nil
    result = p
  of 13:
    let item = Item.mSnowBall
    let p = plain[BreakingItemParticle](region, ParticleType(13))
    p.item = item
    result = p
  of 14:
    result = newHugeExplosionParticle(region, ParticleType(14))
  of 15:
    result = newHugeExplosionSeedParticle(region, ParticleType(15))
  of 16:
    result = newMobFlameParticle(region, ParticleType(16))
  of 17:
    result = newHeartParticle(region, ParticleType(17))
  of 18:
    result = newTerrainParticle(region, ParticleType(18))
  of 19:
    result = newSuspendedTownParticle(region, ParticleType(19))
  of 20:
    result = newPortalParticle(region, ParticleType(20))
  of 21:
    result = newSplashParticle(region, ParticleType(21))
  of 22:
    result = newWaterWakeParticle(region, ParticleType(22))
  of 23, 24:
    let p = plain[DripParticle](region, kind)
    p.hangTime = 0
    p.layer = 0
    result = p
  of 25:
    let p = plain[FallingDustParticle](region, ParticleType(25))
    p.unkdc = 0x20
    p.rollSpeed = 0
    p.unke4 = true
    p.noPhysics = true
    result = p
  of 26, 27:
    result = newSpellParticle(region, kind)
  of 28:
    result = newSpellParticle(region, ParticleType(28))
  of 29:
    let p = plain[InkParticle](region, ParticleType(29))
    p.startSize = 0
    p.endSize = 0
    p.noPhysics = false
    result = p
  of 30:
    let item = Item.mSlimeBall
    let p = plain[BreakingItemParticle](region, ParticleType(30))
    p.item = item
    result = p
  of 31:
    result = newRainSplashParticle(region, ParticleType(31))
  of 32:
    result = newAngryVillagerParticle(region, ParticleType(32))
  of 33:
    result = newHappyVillagerParticle(region, ParticleType(33))
  of 34:
    result = newEnchantingTableParticle(region, ParticleType(34))
  of 35:
    result = newTrackingEmitter(region, ParticleType(35))
  of 36:
    result = newNoteParticle(region, ParticleType(36))
  of 37:
    result = newSpellParticle(region, ParticleType(37))
  of 38:
    let item = Item.mCarrot
    let p = plain[BreakingItemParticle](region, ParticleType(38))
    p.item = item
    result = p
  of 40:
    result = newEndRodParticle(region, ParticleType(40))
  of 41:
    result = newDragonBreathParticle(region, ParticleType(41))
  of 42:
    let p = plain[ExplodeParticle](region, ParticleType(42))
    p.noPhysics = false
    result = p
  of 43:
    let p = plain[TotemParticle](region, ParticleType(43))
    p.baseTex = 0xb0
    p.noPhysics = true
    p.unk70 = true
    p.gravity = -0.05'f32
    result = p
  of 44:
    let p = plain[BreakingItemParticle](region, ParticleType(44))
    p.item = nil
    result = p
  else:
    result = nil

proc get(self: var ParticleEngine, kind: ParticleType): Particle {.impl: "particleengine_get".} =
  let k = ord(kind)
  if self.pools[k].len == 0:
    return nil
  self.pools[k].pop()

proc release(self: var ParticleEngine, particle: Particle) {.impl: "particleengine_release".} =
  self.pools[ord(particle.kind)].add particle

proc instance(self: var ParticleEngine, kind: ParticleType, pos: Vec3, dir: Vec3, data: int32): Particle {.impl: "particleengine_instance".} =
  let k = ord(kind)
  if cast[uint32](self.maxParticles[k]) != 0 and
      cast[uint32](self.maxParticles[k]) < cast[uint32](self.counts[k]):
    return nil
  var p: Particle = nil
  if self.pools[k].len != 0:
    p = self.pools[k].pop()
  if p == nil:
    p = self.create(kind)
    if p == nil:
      return nil
  p.initImpl(pos, dir, data, self)
  let layer = p.layer
  let tex = p.getParticleTexture().get()
  self.layers[layer].mgetOrPut(tex, @[]).add p
  self.counts[k] = self.counts[k] + 1
  p

proc addCustomParticle(self: var ParticleEngine, particle: CustomParticle) {.impl: "particleengine_addCustomParticle".} =
  self.customParticles.add particle

proc createTrackingEmitter(self: var ParticleEngine, entity: Entity, kind: ParticleType) {.impl: "particleengine_createTrackingEmitter".} =
  let p = self.instance(ParticleType(0x23), entity.getPos(), Vec3.ZERO, 0)
  if p != nil:
    TrackingEmitter(p).setup(entity, kind)

proc tick(self: var ParticleEngine) {.impl: "particleengine_tick".} =
  for layer in 0 .. 2:
    for tex, list in self.layers[layer].mpairs:
      let initial = list.len
      var kept = 0
      for i in 0 ..< initial:
        let p = list[i]
        p.normalTick()
        inc p.vertexAge
        let age = p.age
        inc p.age
        if p.lifetime <= age:
          let k = ord(p.kind)
          dec self.counts[k]
          self.pools[k].add move(list[i])
        else:
          if kept != i:
            list[kept] = move(list[i])
          inc kept
      if kept != initial:
        # keep particles spawned during this tick for the next one
        for i in initial ..< list.len:
          list[kept] = move(list[i])
          inc kept
        list.setLen(kept)
  if self.customParticles.len != 0:
    var i = 0'u32
    while true:
      self.customParticles[int(i)].normalTick()
      if self.customParticles[int(i)].isRemoved():
        let c = self.customParticles[int(i)]
        self.customParticles.delete(int(i))
        if c != nil:
          c.destruct()
        i = i - 1
      i = i + 1
      if not (i < uint32(self.customParticles.len)):
        break

proc renderParticleLayer(self: var ParticleEngine, layer: var HashMap[ptr MceTexture, seq[Particle]], material: MceMaterialPtr, partialTicks: float32) {.impl: "particleengine_renderParticleLayer".} =
  let t = Tessellator.instance
  for tex, list in layer.mpairs:
    if list.len != 0:
      t.begin(int32(list.len * 4))
      let texture = list[0].getParticleTexture()
      var i = 1'u32
      while true:
        list[int(i - 1)].render(t, partialTicks)
        if i > 0x3ffe:
          break
        let more = i < uint32(list.len)
        i = i + 1
        if not more:
          break
      t.draw(material, texture)

proc setCamera(cameraPos: Vec3, off: Vec3, minDist: float32) =
  Particle.CameraPos = cameraPos
  Particle.Off = off
  Particle.MinDistSq = minDist * minDist

proc render(self: var ParticleEngine, cameraPos: Vec3, a1: Vec3, partialTicks: float32, a3: float32) {.impl: "particleengine_render".} =
  setCamera(cameraPos, a1, a3)
  self.renderParticleLayer(self.layers[0], self.materials[0], partialTicks)
  self.renderParticleLayer(self.layers[1], self.materials[1], partialTicks)

proc renderBlended(self: var ParticleEngine, cameraPos: Vec3, a1: Vec3, partialTicks: float32, a3: float32) {.impl: "particleengine_renderBlended".} =
  setCamera(cameraPos, a1, a3)
  self.renderParticleLayer(self.layers[2], self.materials[2], partialTicks)
  for c in self.customParticles:
    c.render(Particle.Off, partialTicks, a3 * a3)

proc crack(self: var ParticleEngine, fullBlock: FullBlock, pos: BlockPos, face: int8) {.impl: "particleengine_crack".} =
  if fullBlock.id.value == 0:
    return
  let blk = Block.mBlocks[fullBlock.id.value]
  var buf = initAABB()
  let shape = blk.getVisualShape(fullBlock.data, buf, false)
  let r0 = nextFloat01(self.random)
  let r1 = nextFloat01(self.random)
  let r2 = nextFloat01(self.random)
  let bounds = shape.getBounds()
  let bx = bounds.x + -0.2'f32
  let by = bounds.y + -0.2'f32
  let bz = -0.2'f32 + bounds.z
  let bp = initVec3(pos)
  var p: Vec3
  p.x = bx * r0 + 0.1'f32 + bp.x + shape.min.x
  p.y = by * r1 + 0.1'f32 + bp.y + shape.min.y
  p.z = bz * r2 + 0.1'f32 + bp.z + shape.min.z
  case face
  of 0: p.y = shape.min.y + -0.1'f32 + float32(pos.y)
  of 1: p.y = shape.max.y + 0.1'f32 + float32(pos.y)
  of 2: p.z = shape.min.z + -0.1'f32 + float32(pos.z)
  of 3: p.z = shape.max.z + 0.1'f32 + float32(pos.z)
  of 4: p.x = shape.min.x + -0.1'f32 + float32(pos.x)
  of 5: p.x = shape.max.x + 0.1'f32 + float32(pos.x)
  else: discard
  if fullBlock.id.value != Block.mSkull.blockId.value:
    let particle = self.level.addTerrainParticle(p, Vec3(),
      int32(fullBlock.id.value) or (int32(fullBlock.data) shl 8), pos)
    if particle != nil:
      particle.setPower(0.2'f32)

proc countParticles(self: var ParticleEngine): string {.impl: "particleengine_countParticles".} =
  var n = 0
  for layer in 0 .. 2:
    for tex, list in self.layers[layer].pairs:
      n = n + list.len
  $n
