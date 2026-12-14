import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: DragonFlamingGoal, dragon: EnderDragon) {.impl: "dragonflaminggoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon
  self.unkc = 0
  self.unk10 = 0

proc canUse(self: DragonFlamingGoal): bool {.impl: "dragonflaminggoal_canUse".} =
  not self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonFlamingGoal): bool {.impl: "dragonflaminggoal_canContinueToUse".} =
  if DragonFlamingGoal.FLAME_DURATION <= self.unk10:
    if DragonFlamingGoal.SITTING_FLAME_ATTACK_COUNT <= self.dragon.getFlameCount():
      let dragon = self.dragon
      if dragon.description != nil and dragon.description.onStartTakeoff != nil:
        var params: VariantParameterList
        discard dragon.description[].executeTrigger(dragon, dragon.description.onStartTakeoff.trigger, params)
    return false
  true

proc start(self: DragonFlamingGoal) {.impl: "dragonflaminggoal_start".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.unkc = 0
  self.dragon.setSitting(true)
  self.dragon.incrementFlameCount()

proc stop(self: DragonFlamingGoal) {.impl: "dragonflaminggoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setTarget(nil)
  self.unk10 = 0
  self.unkc = 0

proc tick(self: DragonFlamingGoal) {.impl: "dragonflaminggoal_tick".} =
  let roar = self.unkc
  self.unkc = roar + 1
  if roar < DragonFlamingGoal.ROAR_DURATION:
    let dragon = self.dragon
    dragon.playSynchronizedSound(LevelSoundEvent(0x12), dragon.getAttachPos(EntityLocation(1)), -1, false)
    return
  var flame = self.unk10 + 1
  self.unk10 = flame
  var warmup = DragonFlamingGoal.WARMUP_TIME
  if (flame and 1) == 0 and flame < warmup:
    let look = self.dragon.getHeadLookVector(1.0'f32)
    let length = sqrt(look.z * look.z + look.x * look.x + look.y * look.y)
    var lx, ly, lz: float32
    if length >= 9.999999747378752e-05'f32:
      let inv = 1.0'f32 / length
      lx = look.x * inv
      ly = look.y * inv
      lz = look.z * inv
    else:
      lx = Vec3.ZERO.x
      ly = Vec3.ZERO.y
      lz = Vec3.ZERO.z
    let pi = Math.PI
    let quarter = -0.25'f32 * pi
    let c = cos(quarter)
    let s = sin(quarter)
    var dirX = s * lz + c * lx
    var dirZ = c * lz - s * lx
    let hx = float32(self.dragon.getHeadPos().x)
    let hy = float32(self.dragon.getHeadPos().y)
    let hz = float32(self.dragon.getHeadPos().z)
    ly = ly * -0.6000000238418579'f32
    let step = pi * 0.0625'f32
    for i in 0 ..< 8:
      let off = self.dragon.getLevel().getRandom().nextGaussian() * 0.5'f32
      let at = Vec3(x: off + hx, y: off + hy, z: off + hz)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at, Vec3(x: 0.0'f32, y: ly, z: 0.0'f32), 0)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at,
        Vec3(x: dirX * -0.07999999821186066'f32, y: ly, z: dirZ * -0.07999999821186066'f32), 0)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at,
        Vec3(x: dirX * -0.1599999964237213'f32, y: ly, z: dirZ * -0.1599999964237213'f32), 0)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at,
        Vec3(x: dirX * -0.23999999463558197'f32, y: ly, z: dirZ * -0.23999999463558197'f32), 0)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at,
        Vec3(x: dirX * -0.3199999928474426'f32, y: ly, z: dirZ * -0.3199999928474426'f32), 0)
      discard self.dragon.getLevel().addParticle(ParticleType(0x29), at,
        Vec3(x: dirX * -0.3999999761581421'f32, y: ly, z: dirZ * -0.3999999761581421'f32), 0)
      let c2 = cos(step)
      let s2 = sin(step)
      let nextX = s2 * dirZ + c2 * dirX
      let nextZ = c2 * dirZ - s2 * dirX
      dirZ = nextZ
      dirX = nextX
    flame = self.unk10
    warmup = DragonFlamingGoal.WARMUP_TIME
  if flame != warmup:
    return
  var dx = float32(self.dragon.getHeadPos().x) - self.dragon.pos.x
  var dz = float32(self.dragon.getHeadPos().z) - self.dragon.pos.z
  let flat = sqrt(dz * dz + dx * dx)
  if flat >= 9.999999747378752e-05'f32:
    let inv = 1.0'f32 / flat
    dx = dx * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dz = Vec3.ZERO.z
  let x = dx * 2.5'f32 + float32(self.dragon.getHeadPos().x)
  let z = dz * 2.5'f32 + float32(self.dragon.getHeadPos().z)
  var y = float32(self.dragon.getHeadPos().y)
  let bx = floorToInt(x)
  let bz = floorToInt(z)
  if self.dragon.region.isEmptyBlock(BlockPos(x: bx, y: floorToInt(y), z: bz)):
    while true:
      y = y + -1.0'f32
      if not self.dragon.region.isEmptyBlock(BlockPos(x: bx, y: floorToInt(y), z: bz)):
        break
  let top = float32(floorToInt(y)) + 1.0'f32
  let spawned = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x5f)), self.dragon,
    Vec3(x: x, y: top, z: z), Vec2(x: 0.0'f32, y: 0.0'f32))
  if spawned != nil:
    let level = self.dragon.getLevel()
    let added = level.addEntity(self.dragon.getRegion(), spawned)
    if added != nil and added.getEntityTypeId() == 0x5f:
      let cloud = AreaEffectCloud(added)
      var color = Color(r: 0.8627451658248901'f32, g: 0.0'f32, b: 0.9372549653053284'f32, a: 1.0'f32)
      cloud.setOwner(self.dragon.getUniqueID())
      cloud.setDuration(DragonFlamingGoal.FLAME_DURATION)
      cloud.setRadius(5.0'f32)
      cloud.setRadiusOnUse(0.0'f32)
      cloud.setPotion(0x17)
      cloud.setWaitTime(10)
      cloud.setRadiusPerTick(-5.0'f32 / float32(cloud.getDuration()))
      cloud.addEffect(initMobEffectInstance(MobEffect.HARM.getId()))
      cloud.setParticle(ParticleType(0x29))
      cloud.setParticleColor(color)
      cloud.setAffectOwner(false)
      cloud.setReapplicationDelay(0)

proc appendDebugInfo(self: DragonFlamingGoal, info: var string) {.impl: "dragonflaminggoal_appendDebugInfo".} =
  info.add "DragonFlamingGoal"

proc destruct(self: DragonFlamingGoal) {.impl: "dragonflaminggoal_destruct".} =
  Goal_destruct(self)
