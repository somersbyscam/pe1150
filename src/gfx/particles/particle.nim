import gamemath
import api
import gfxparticlestypes

staticinit 75:

  construct(Particle.SharedRandom)

proc initStaticResources(T: typedesc[Particle], textures: MceTextureGroup) {.impl: "particle_initStaticResources".} =
  var t = textures.getTexture(ResourceLocation(path: "textures/particle/particles"), false)
  Particle.PARTICLE_ATLAS.assign(t)
  t = textures.getTexture(ResourceLocation(path: "atlas.terrain"), false)
  Particle.TERRAIN_ATLAS.assign(t)
  t = textures.getTexture(ResourceLocation(path: "atlas.items"), false)
  Particle.ITEMS_ATLAS.assign(t)
  t = textures.getTexture(ResourceLocation(path: "textures/flame_atlas"), false)
  Particle.FLAME_ATLAS.assign(t)
  t = textures.getTexture(ResourceLocation(path: "textures/forcefield_atlas"), false)
  Particle.FORCEFIELD_ATLAS.assign(t)

proc construct(self: Particle, region: BlockSource, kind: ParticleType) {.impl: "particle_construct".} =
  self.unk4 = 0
  self.lifetime = 0
  self.uv = initTextureUVCoordinateSet()
  self.color = Color()
  self.lightColor = Color()
  self.kind = kind
  self.layer = 1
  self.unk70 = false
  self.roll = 0
  self.oldRoll = 0
  self.region = region
  self.velocity = Vec3()
  self.pos = Vec3()
  self.oldPos = Vec3()
  self.noPhysics = true
  self.aabb = initAABB()

proc initImpl(self: Particle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "particle_initImpl".} =
  self.pos = pos
  self.oldPos = pos
  self.age = 0
  self.vertexAge = 0
  self.gravity = 0'f32
  self.color.r = 1'f32
  self.color.g = 1'f32
  self.color.b = 1'f32
  self.pos = pos
  self.aabb.centerAt(pos)
  self.aabb = self.aabb.resize(vec3(0.2'f32, 0.2'f32, 0.2'f32))
  let dx = dir.x + -0.4'f32
  let r0 = Math.random()
  self.velocity.x = r0 * 0.8'f32 + dx
  let dy = dir.y
  let r1 = Math.random()
  self.velocity.y = r1 * 0.8'f32 + (dy + -0.4'f32)
  let dz = dir.z
  let r2 = Math.random()
  self.velocity.z = 0.8'f32 * r2 + (-0.4'f32 + dz)
  let r3 = Math.random()
  let r4 = Math.random()
  let vx = self.velocity.x
  let vy = self.velocity.y
  let vz = self.velocity.z
  let f = ((r3 + 1'f32 + r4) * 0.060000002'f32) / sqrt(vz * vz + vx * vx + vy * vy)
  self.velocity.x = vx * f
  self.velocity.y = vy * f + 0.1'f32
  self.velocity.z = f * vz
  self.uOffset = nextFloat01(Particle.SharedRandom) * 3'f32
  self.vOffset = nextFloat01(Particle.SharedRandom) * 3'f32
  self.size = nextFloat01(Particle.SharedRandom) + 1'f32
  self.lifetime = f2i(4'f32 / (nextFloat01(Particle.SharedRandom) * 0.9'f32 + 0.1'f32))
  self.init(pos, dir, data, engine)
  self.lightColor = self.getParticleLightColor(0'f32)
  self.normalTick()
  self.updateVertexData(0'f32)

proc setPos(self: Particle, pos: Vec3) {.impl: "particle_setPos".} =
  self.pos = pos
  self.aabb.centerAt(pos)

proc setSize(self: Particle, size: float32) {.impl: "particle_setSize".} =
  self.aabb = self.aabb.resize(vec3(size, size, size))

proc updateVertexData(self: Particle, partialTicks: float32) {.impl: "particle_updateVertexData".} =
  if self.age < 2 or self.shouldUpdateVertexData(partialTicks):
    let cam = Particle.CameraPos
    let rot = MceMathUtility.getRotationFromNegZToVector(
      vec3(cam.x - self.pos.x, cam.y - self.pos.y, cam.z - self.pos.z))
    let scale = Math.mSinScale
    let ry = rot.y * scale
    let c = Math.mSin[int(f2i(ry + 16384'f32) and 0xffff)]
    let rx = scale * rot.x
    self.vertexData[0] = c
    let s = Math.mSin[int(f2i(ry) and 0xffff)]
    self.vertexData[1] = s
    let i = f2i(rx) and 0xffff
    self.vertexData[2] = -(s * Math.mSin[int(i)])
    self.vertexData[3] = c * Math.mSin[int(i)]
    self.vertexData[4] = Math.mSin[int(f2i(rx + 16384'f32) and 0xffff)]
    self.vertexAge = 0

proc setPower(self: Particle, power: float32) {.impl: "particle_setPower".} =
  self.velocity.x = self.velocity.x * power
  self.velocity.y = (self.velocity.y + -0.1'f32) * power + 0.1'f32
  self.velocity.z = power * self.velocity.z

proc scale(self: Particle, factor: float32): Particle {.impl: "particle_scale".} =
  let s = 0.2'f32 * factor
  self.aabb = self.aabb.resize(vec3(s, s, s))
  self.size = factor * self.size
  self

proc normalTick(self: Particle) {.impl: "particle_normalTick".} =
  self.oldPos = self.pos
  self.oldRoll = self.roll
  self.velocity.y = self.gravity * -0.04'f32 + self.velocity.y
  self.move(self.velocity)
  let vx = self.velocity.x
  self.velocity.x = vx * 0.98'f32
  self.velocity.y = self.velocity.y * 0.98'f32
  let vz = self.velocity.z
  self.velocity.z = 0.98'f32 * vz
  if self.onGround:
    self.velocity.x = vx * 0.686'f32
    self.velocity.z = vz * 0.686'f32

proc move(self: Particle, delta: Vec3) {.impl: "particle_move".} =
  if self.noPhysics:
    self.aabb.move(delta)
    self.pos = self.aabb.getCenter()
    return
  var d = delta
  let shapes = self.region.fetchCollisionShapes(self.region, self.aabb.expanded(d), nil, true, nil)
  var dy = d.y
  if shapes != nil:
    for i in 0 ..< shapes[].len:
      dy = shapes[][i].clipYCollide(self.aabb, dy, false)
      d.y = dy
  self.aabb.move(0'f32, dy, 0'f32)
  var dx = d.x
  if shapes != nil:
    for i in 0 ..< shapes[].len:
      dx = shapes[][i].clipXCollide(self.aabb, dx, false)
      d.x = dx
  self.aabb.move(dx, 0'f32, 0'f32)
  var dz = d.z
  if shapes != nil:
    for i in 0 ..< shapes[].len:
      dz = shapes[][i].clipZCollide(self.aabb, dz, false)
      d.z = dz
  self.aabb.move(0'f32, 0'f32, dz)
  self.pos = self.aabb.getCenter()
  self.onGround = 0'f32 >= delta.y and fne(delta.y, d.y)
  if fne(delta.x, d.x):
    self.velocity.x = 0
  if fne(delta.y, d.y):
    self.velocity.y = 0
  if fne(delta.z, d.z):
    self.velocity.z = 0

proc generateVertexOffsets(self: Particle, a0: var float32, a1: var float32, a2: var float32, a3: var float32, a4: var float32) {.impl: "particle_generateVertexOffsets".} =
  let cam = Particle.CameraPos
  let rot = MceMathUtility.getRotationFromNegZToVector(
    vec3(cam.x - self.pos.x, cam.y - self.pos.y, cam.z - self.pos.z))
  let scale = Math.mSinScale
  let ry = rot.y * scale
  let rx = scale * rot.x
  a0 = Math.mSin[int(f2i(ry + 16384'f32) and 0xffff)]
  let s = Math.mSin[int(f2i(ry) and 0xffff)]
  a1 = s
  let i = f2i(rx) and 0xffff
  a2 = -(s * Math.mSin[int(i)])
  a3 = Math.mSin[int(i)] * a0
  a4 = Math.mSin[int(f2i(rx + 16384'f32) and 0xffff)]

proc shouldUpdateVertexData(self: Particle, partialTicks: float32): bool {.impl: "particle_shouldUpdateVertexData".} =
  f2i(partialTicks * 0.25'f32) +% 5 <= self.vertexAge

proc render(self: Particle, tessellator: Tessellator, partialTicks: float32) {.impl: "particle_render".} =
  let off = Particle.Off
  let fVar10 = ((self.pos.x - self.oldPos.x) * partialTicks + self.oldPos.x) - off.x
  let fVar14 = ((self.pos.y - self.oldPos.y) * partialTicks + self.oldPos.y) - off.y
  let fVar16 = ((self.pos.z - self.oldPos.z) * partialTicks + self.oldPos.z) - off.z
  let distSq = fVar16 * fVar16 + fVar10 * fVar10 + fVar14 * fVar14
  if not (distSq >= Particle.MinDistSq):
    return
  var fVar19 = self.size
  var local_7c = 0.1'f32 * fVar19
  tessellator.color(Color(
    r: self.lightColor.r * self.color.r,
    g: self.lightColor.g * self.color.g,
    b: self.lightColor.b * self.color.b,
    a: self.lightColor.a * self.color.a))
  self.updateVertexData(distSq)
  fVar19 = fVar19 * -0.1'f32
  var fVar6 = self.vertexData[0]
  var fVar8 = self.vertexData[1]
  var fVar11 = self.vertexData[2]
  var fVar7 = fVar19 * fVar6 - fVar11 * local_7c
  var fVar15 = self.vertexData[3]
  var fVar1 = fVar19 * fVar8 - fVar15 * local_7c
  var local_8c = local_7c * (fVar8 - fVar15)
  fVar19 = fVar19 * self.vertexData[4]
  var fStack_84 = local_7c * (fVar6 - fVar11)
  var fStack_80 = local_7c * (fVar15 + fVar8)
  var fStack_40 = local_7c * (fVar11 - fVar6)
  var local_6c = local_7c * self.vertexData[4]
  var fStack_38 = local_7c * (fVar15 - fVar8)
  local_7c = local_7c * (fVar11 + fVar6)
  fVar6 = self.roll
  var fStack_88, fStack_3c: float32
  if feq(fVar6, 0'f32):
    fStack_88 = fVar19
    fStack_3c = local_6c
  else:
    let cam = Particle.CameraPos
    fVar8 = self.pos.x - cam.x
    fVar11 = self.pos.y - cam.y
    fVar15 = self.pos.z - cam.z
    var fVar20 = sqrt(fVar15 * fVar15 + fVar8 * fVar8 + fVar11 * fVar11)
    if fVar20 >= 0.0001'f32:
      fVar20 = 1'f32 / fVar20
      fVar8 = fVar8 * fVar20
      fVar11 = fVar11 * fVar20
      fVar15 = fVar15 * fVar20
    else:
      let z = Vec3.ZERO
      fVar8 = z.x
      fVar11 = z.y
      fVar15 = z.z
    fVar6 = (fVar6 - self.oldRoll) * partialTicks + fVar6
    var fVar12 = 1'f32 / (fVar6 * fVar6 + (fVar15 * fVar15 + fVar8 * fVar8) + fVar11 * fVar11)
    let fVar9 = -fVar8 * fVar12
    let fVar17 = -fVar11 * fVar12
    let fVar13 = fVar12 * -fVar15
    var fVar21 = fVar1 * fVar17 - fVar19 * fVar13
    let fVar22 = fVar7 * fVar13 - fVar1 * fVar9
    var fVar23 = fVar19 * fVar9 - fVar7 * fVar17
    var fVar24 = fStack_38 * fVar17 - local_6c * fVar13
    fVar20 = fStack_40 * fVar13 - fStack_38 * fVar9
    var fVar2 = local_6c * fVar9 - fStack_40 * fVar17
    let fVar3 = fStack_80 * fVar17 - local_6c * fVar13
    let fVar4 = local_7c * fVar13 - fStack_80 * fVar9
    fVar8 = fVar23 * fVar17 - fVar22 * fVar13
    let fVar18 = fVar21 * fVar13 - fVar23 * fVar9
    fVar11 = fVar22 * fVar9 - fVar21 * fVar17
    fVar15 = fVar2 * fVar17 - fVar20 * fVar13
    fVar12 = fVar6 * fVar12 + fVar6 * fVar12
    fVar7 = fVar7 + fVar8 + fVar8 + fVar21 * fVar12
    fVar1 = fVar1 + fVar11 + fVar11 + fVar23 * fVar12
    fStack_40 = fStack_40 + fVar15 + fVar15 + fVar24 * fVar12
    fVar6 = fVar19 * fVar9 - fStack_84 * fVar17
    fVar8 = fStack_84 * fVar13 - local_8c * fVar9
    fVar11 = local_8c * fVar17 - fVar19 * fVar13
    fVar15 = local_6c * fVar9 - local_7c * fVar17
    fVar21 = fVar24 * fVar13 - fVar2 * fVar9
    fVar23 = fVar20 * fVar9 - fVar24 * fVar17
    fVar24 = fVar15 * fVar17 - fVar4 * fVar13
    let fVar5 = fVar3 * fVar13 - fVar15 * fVar9
    fStack_3c = local_6c + fVar21 + fVar21 + fVar20 * fVar12
    fStack_38 = fStack_38 + fVar23 + fVar23 + fVar2 * fVar12
    local_7c = local_7c + fVar24 + fVar24 + fVar3 * fVar12
    local_6c = local_6c + fVar5 + fVar5 + fVar4 * fVar12
    fVar20 = fVar8 * fVar9 - fVar11 * fVar17
    fVar21 = fVar11 * fVar13 - fVar6 * fVar9
    fVar2 = fVar6 * fVar17 - fVar8 * fVar13
    fVar23 = fVar4 * fVar9 - fVar3 * fVar17
    fVar21 = fVar19 + fVar21 + fVar21
    local_8c = local_8c + fVar20 + fVar20 + fVar6 * fVar12
    fStack_84 = fStack_84 + fVar2 + fVar2 + fVar11 * fVar12
    fStack_80 = fStack_80 + fVar23 + fVar23 + fVar15 * fVar12
    fVar19 = fVar19 + fVar18 + fVar18 + fVar22 * fVar12
    fStack_88 = fVar21 + fVar8 * fVar12
  tessellator.vertexUV(fVar7 + fVar10, fVar19 + fVar14, fVar1 + fVar16, self.uv.u1, self.uv.v1)
  tessellator.vertexUV(fStack_40 + fVar10, fStack_3c + fVar14, fStack_38 + fVar16, self.uv.u1, self.uv.v0)
  tessellator.vertexUV(local_7c + fVar10, local_6c + fVar14, fStack_80 + fVar16, self.uv.u0, self.uv.v0)
  tessellator.vertexUV(fStack_84 + fVar10, fStack_88 + fVar14, local_8c + fVar16, self.uv.u0, self.uv.v1)

proc getParticleLightColor(self: Particle, partialTicks: float32): Color {.impl: "particle_getParticleLightColor".} =
  let lerped = Vec3(
    x: (self.pos.x - self.oldPos.x) * partialTicks + self.oldPos.x,
    y: (self.pos.y - self.oldPos.y) * partialTicks + self.oldPos.y,
    z: (self.pos.z - self.oldPos.z) * partialTicks + self.oldPos.z)
  var center: BlockPos
  construct(center, lerped)
  var best = self.region.getLightColor(center, Brightness.MIN)
  for offset in [(0'i32, 1'i32, 0'i32), (0'i32, -1'i32, 0'i32), (0'i32, 0'i32, -1'i32),
                 (0'i32, 0'i32, 1'i32), (1'i32, 0'i32, 0'i32), (-1'i32, 0'i32, 0'i32)]:
    let neighbour = BlockPos(x: center.x + offset[0], y: center.y + offset[1], z: center.z + offset[2])
    let other = self.region.getLightColor(neighbour, Brightness.MIN)
    if best.sky < other.sky:
      best.sky = other.sky
    if best.blk < other.blk:
      best.blk = other.blk
  result = LightTexture.getColorForUV(best)

proc destruct(self: Particle) {.impl: "particle_destruct".} =
  discard

proc getParticleTexture(self: Particle): MceTexturePtr {.impl: "particle_getParticleTexture".} =
  Particle.PARTICLE_ATLAS

proc setEmittingEntity(self: Particle, entity: Entity) {.impl: "particle_setEmittingEntity".} =
  discard
