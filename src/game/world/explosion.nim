import gamemath
import api
import worldcorehelpers

func truncFloor(f: float32): int32 =
  result = ftoi(f)
  if float32(result) > f:
    result = result -% 1

proc construct(self: var Explosion, region: BlockSource, source: Entity, pos: Vec3, radius: float32, a4: bool) {.impl: "explosion_construct".} =
  self.pos = pos
  self.radius = radius
  self.toBlow = initHashSetStd[BlockPos](10)
  self.fire = false
  self.breaking = true
  self.source = source
  self.region = region
  self.maxResistance = 3.4028235e38'f32
  construct(self.random)
  self.unka10 = a4

proc explode(self: var Explosion) {.impl: "explosion_explode".} =
  let savedRadius = self.radius
  var inWater = false
  if self.breaking:
    for i in 0'i32 ..< 16'i32:
      let dx = float32(i) * 0.13333334'f32 + -1.0'f32
      let dx2 = dx * dx
      for j in 0'i32 ..< 16'i32:
        let dy = float32(j) * 0.13333334'f32 + -1.0'f32
        let dxy2 = dy * dy + dx2
        let edge = i == 0xf or i == 0 or j == 0 or j == 0xf
        for k in 0'i32 ..< 16'i32:
          if not (edge or k == 0xf or k == 0):
            continue
          let radius = self.radius
          var strength = (self.random.nextFloat() * 0.6'f32 + 0.7'f32) * radius
          var cur = self.pos
          if strength > 0.0'f32:
            let dz = float32(k) * 0.13333334'f32 + -1.0'f32
            let inv = 1.0'f32 / sqrt(dz * dz + dxy2)
            let stepZ = (dz * inv) * 0.3'f32
            let stepY = (dy * inv) * 0.3'f32
            let stepX = (inv * dx) * 0.3'f32
            while true:
              let bp = initBlockPos(cur)
              if self.region.getMaterial(bp).isType(MaterialType(5)):
                strength = 0.0'f32
                inWater = true
              let blk = self.region.getBlock(bp)
              if not blk.isType(Block.mAir):
                var resistance = blk.getExplosionResistance(self.source)
                if not self.source.isNil and self.source.canDestroyBlock(blk):
                  if resistance >= self.maxResistance:
                    resistance = self.maxResistance
                strength = (strength + -0.09'f32) + resistance * -0.060000002'f32
                if strength > 0.0'f32:
                  self.toBlow.incl bp
              cur.x = cur.x + stepX
              cur.y = cur.y + stepY
              cur.z = cur.z + stepZ
              strength = strength + -0.22500001'f32
              if not (strength > 0.0'f32):
                break
  let radius = self.radius
  let reach = radius + radius
  let outer = 1.0'f32 + reach
  let minX = truncFloor((self.pos.x - reach) + -1.0'f32)
  let maxX = truncFloor(self.pos.x + outer)
  let maxY = truncFloor(outer + self.pos.y)
  let minY = truncFloor((self.pos.y - reach) + -1.0'f32)
  let maxZ = truncFloor(outer + self.pos.z)
  let minZ = truncFloor((self.pos.z - reach) + -1.0'f32)
  let box = initAABB(Vec3(x: float32(minX), y: float32(minY), z: float32(minZ)),
    Vec3(x: float32(maxX), y: float32(maxY), z: float32(maxZ)))
  let list = self.region.getEntities(self.source, box)[]
  var sourceRadius = 0.0'f32
  var center = self.pos
  if not self.source.isNil:
    sourceRadius = self.source.getRadius()
    center = self.source.getPos()
  if list.len != 0:
    let damageScale = radius * 8.0'f32
    var n = 0
    while n < list.len:
      let e = list[n]
      inc n
      let ey = e.aabb.min.y
      let ex = e.pos.x
      let ez = e.pos.z
      let entityRadius = e.getRadius()
      let ddx = ex - center.x
      let ddz = ez - center.z
      var d = ddz * ddz + ddx * ddx
      let ddy = ey - center.y
      d = d + ddy * ddy
      var dist = (sqrt(d) - entityRadius) - sourceRadius
      dist = maxss(dist, 0.0'f32)
      dist = dist / reach
      if dist > 1.0'f32:
        continue
      let seen = self.region.getSeenPercent(self.pos, e.aabb)
      let impact = (1.0'f32 - dist) * seen
      let damage = ftoi((impact * impact + impact) * damageScale + 1.0'f32)
      if self.source.isNil:
        discard e.hurt(newEntityDamageSource(EntityDamageCause(10)), damage, true, false)
      else:
        let dealt = if self.unka10 or not inWater: damage else: 0'i32
        let owner = self.region.getLevel2().fetchEntity(self.source.getSourceUniqueID(), false)
        if not owner.isNil:
          discard e.hurt(newEntityDamageByChildEntitySource(self.source, owner, EntityDamageCause(0xb)), dealt, true, false)
        elif self.source.hasCategory(EntityCategory(2)):
          discard e.hurt(newEntityDamageByEntitySource(self.source, EntityDamageCause(0xb)), dealt, true, false)
        else:
          discard e.hurt(newEntityDamageSource(EntityDamageCause(10)), dealt, true, false)
      let kx = e.pos.x - self.pos.x
      let ky = e.pos.y - self.pos.y
      let kz = e.pos.z - self.pos.z
      var l2 = kz * kz + kx * kx
      l2 = l2 + ky * ky
      let y = cast[float32](0x5f3759df'i32 -% ashr(cast[int32](l2), 1))
      let invLen = (((l2 * -0.5'f32) * y) * y + 1.5'f32) * y
      e.partialPush(Vec3(x: (kx * impact) * invLen, y: (ky * impact) * invLen, z: (kz * impact) * invLen))
  self.radius = savedRadius

proc growBounds(lo, hi: var BlockPos, p: BlockPos) =
  if p.x <= lo.x: lo.x = p.x
  if p.y <= lo.y: lo.y = p.y
  if p.z <= lo.z: lo.z = p.z
  if hi.x < p.x: hi.x = p.x
  if hi.y < p.y: hi.y = p.y
  if hi.z < p.z: hi.z = p.z

proc finalizeExplosion(self: var Explosion) {.impl: "explosion_finalizeExplosion".} =
  let level = self.region.getLevel2()
  var lo = BlockPos.MAX
  var hi = BlockPos.MIN
  if not (0.0'f32 >= self.radius):
    level.broadcastSoundEvent(self.region, LevelSoundEvent(0x2d), self.pos, -1, EntityType(1), false, false)
    let kind = if not (2.0'f32 > self.radius): 0xf'i32 else: 0xe'i32
    discard level.addParticle(ParticleType(kind), self.pos, Vec3.ZERO, 0)
  let origin = self.pos
  var count = 0'i32
  var node = self.toBlow.firstNode()
  while node != 0:
    let bp = self.toBlow.nodeKey(node)
    let id = self.region.getBlockID(bp).value
    if (self.random.genrand_int32() and 7) == 0:
      let fx = self.random.nextFloat()
      let fy = self.random.nextFloat()
      let fz = self.random.nextFloat()

      let off = initBlockPos(Vec3(x: fx, y: fy, z: fz))
      let p = v3(BlockPos(x: off.x + bp.x, y: off.y + bp.y, z: off.z + bp.z))
      var dir = Vec3(x: p.x - origin.x, y: p.y - origin.y, z: p.z - origin.z)
      let dd = dir.z * dir.z + dir.x * dir.x + dir.y * dir.y
      let radius = self.radius
      let ra = self.random.nextFloat()
      let rb = self.random.nextFloat()
      let scale = (rb * ra + 0.3'f32) * (radius / (dd + dd + 0.1'f32))
      dir.x = dir.x * scale
      dir.y = dir.y * scale
      dir.z = scale * dir.z
      let mid = Vec3(x: (self.pos.x + p.x) * 0.5'f32, y: (self.pos.y + p.y) * 0.5'f32, z: (self.pos.z + p.z) * 0.5'f32)
      discard level.addParticle(ParticleType(5), mid, dir, 0)
      discard level.addParticle(ParticleType(4), p, dir, 0)
    if id != 0:
      if not level.isClientSide():
        let blk = blockOf(id)
        if int32(level.getLevelData().getGameType()) != 1:
          blk.spawnResources(self.region, bp, int32(self.region.getData(bp)), 0.3'f32, 0)
        blk.onExploded(self.region, bp, self.source)
      discard self.region.setBlockAndData(bp, FullBlock(id: BlockID(value: 0), data: 0), 1, nil)
      growBounds(lo, hi, bp)
      inc count
    node = self.toBlow.nextNode(node)
  if self.fire:
    node = self.toBlow.firstNode()
    while node != 0:
      let bp = self.toBlow.nodeKey(node)
      let id = self.region.getBlockID(bp).value
      let below = self.region.getBlockID(BlockPos(x: bp.x, y: bp.y - 1, z: bp.z)).value
      if id == 0 and Block.mSolid[below] and self.random.genrand_int32() mod 3'u32 == 0:
        discard self.region.setBlockAndData(bp, FullBlock(id: Block.mFire.blockId, data: 0), 3, nil)
        growBounds(lo, hi, bp)
      node = self.toBlow.nextNode(node)
  if 0 < count:
    self.region.fireAreaChanged(BlockPos(x: lo.x - 1, y: lo.y - 1, z: lo.z - 1), BlockPos(x: hi.x + 1, y: hi.y + 1, z: hi.z + 1))

proc getFire(self: Explosion): bool {.impl: "explosion_getFire".} =
  self.fire

proc setFire(self: var Explosion, value: bool) {.impl: "explosion_setFire".} =
  self.fire = value

proc setBreaking(self: var Explosion, value: bool) {.impl: "explosion_setBreaking".} =
  self.breaking = value

proc getToBlow(self: var Explosion): ptr HashSetStd[BlockPos] {.impl: "explosion_getToBlow".} =
  addr self.toBlow

proc setMaxResistance(self: var Explosion, value: float32) {.impl: "explosion_setMaxResistance".} =
  self.maxResistance = value
