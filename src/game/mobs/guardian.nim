import gamemath
import api
import game/mobs/gamemobsutil
import game/ai/aitypes

proc construct(self: Guardian, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "guardian_construct".} =
  construct(Monster(self), definitions, identifier)
  self.attackSound = "mob.guardian.attack"
  self.unkfa4 = 2.35'f32
  self.unkfa8 = 0
  self.unkfac = 2
  self.unkfb0 = 4
  self.unkfb4 = [0'i32, 0, 0]
  self.unkfe0 = EntityUniqueID(id: -1)
  self.attackLoopSound = 0
  self.unkf4 = 0x3e
  let start = self.random.nextFloat()
  self.tailAnimO = start
  self.tailAnim = start
  self.guardianAttackTime = 0
  self.spikesAnimO = 0
  self.spikesAnim = 0
  self.elderGhost = false
  self.defineData(6, 0'i64)
  self.eyeTarget = EntityUniqueID(id: -1)

proc reloadHardcoded(self: Guardian, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "guardian_reloadHardcoded".} =
  if int32(initMethod) != 5 and not self.initialized:
    self.registerLoopingSounds()

proc registerLoopingSounds(self: Guardian) {.impl: "guardian_registerLoopingSounds".} =
  let self {.cursor.} = self
  let player = self.getLevel().soundPlayer
  player.unregisterLoop(self.attackLoopSound)
  self.attackLoopSound = player.registerLoop("mob.guardian.attack_loop", proc (state: var LoopingSoundState) {.closure, raises: [].} =
    state.volume = 0.0'f32
    state.pitch = 1.0'f32
    state.pos = self.getPos()
    if self.level != nil:
      if self.getLevelConst().fetchEntity(EntityUniqueID(id: self.entityData.getInt64(6)), false) != nil:
        let total = if self.getStatusFlag(EntityFlags(0x1f)): 60.0'f32 else: 80.0'f32
        var scale = float32(self.guardianAttackTime) / total
        scale = scale * scale
        scale = scale * 3.0'f32
        state.pitch = scale
        state.volume = scale)

proc reloadHardcodedClient(self: Guardian, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "guardian_reloadHardcodedClient".} =
  Mob_reloadHardcodedClient(self, initMethod, params)
  self.registerLoopingSounds()

proc destruct(self: Guardian) {.impl: "guardian_destruct".} =
  if self.initialized:
    self.getLevel().soundPlayer.unregisterLoop(self.attackLoopSound)
  Mob_destruct(self)

proc getEntityTypeId(self: Guardian): int32 {.impl: "guardian_getEntityTypeId".} =
  int32(self.getStatusFlag(EntityFlags(0x1f))) + 0xb31

proc isElder(self: Guardian): bool {.impl: "guardian_isElder".} =
  self.getStatusFlag(EntityFlags(0x1f))

proc addAdditionalSaveData(self: Guardian, tag: CompoundTag) {.impl: "guardian_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  tag.putBoolean("Elder", self.getStatusFlag(EntityFlags(0x1f)))

proc readAdditionalSaveData(self: Guardian, tag: CompoundTag) {.impl: "guardian_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  if tag.contains("Elder"):
    self.setStatusFlag(EntityFlags(0x1f), tag.getBoolean("Elder"))
    self.setPersistent()

proc setElder(self: Guardian, elder: bool) {.impl: "guardian_setElder".} =
  self.setStatusFlag(EntityFlags(0x1f), elder)
  self.setPersistent()

proc getAttackDuration(self: Guardian): int32 {.impl: "guardian_getAttackDuration".} =
  if self.isElder(): 0x3c else: 0x50

proc setElderGhost(self: Guardian) {.impl: "guardian_setElderGhost".} =
  if not self.getStatusFlag(EntityFlags(0x1f)):
    self.setStatusFlag(EntityFlags(0x1f), true)
    self.setPersistent()
  self.elderGhost = true
  self.spikesAnim = 1.0'f32
  self.spikesAnimO = 1.0'f32

proc getAmbientSoundPostponeTicks(self: Guardian): int32 {.impl: "guardian_getAmbientSoundPostponeTicks".} =
  0xa0

proc makeStepSound(self: Guardian): bool {.impl: "guardian_makeStepSound".} =
  false

proc getEyeHeight(self: Guardian): float32 {.impl: "guardian_getEyeHeight".} =
  self.height * 0.5'f32

proc getWalkTargetValue(self: Guardian, pos: BlockPos): float32 {.impl: "guardian_getWalkTargetValue".} =
  let material = self.getRegion().getMaterial(pos)
  let probe = newMaterial(MaterialType(5), MaterialSettings(0), 0.0'f32)
  if material.equals(probe):
    return self.getRegion().getBrightness(pos) + 9.5'f32
  Monster_getWalkTargetValue(self, pos)

proc aiStep(self: Guardian) {.impl: "guardian_aiStep".} =
  let self {.cursor.} = self
  if not self.getLevel().isClientSide() and self.getStatusFlag(EntityFlags(0x1f)):
    let threshold = 1200.0'f32
    let duration = 6000.0'f32
    let amplifier = 2.0'f32
    let low = cast[int32](cast[uint64](self.getUniqueID().id) and 0xffffffff'u64)
    var magnitude = 0'i32 -% low
    if magnitude < 0:
      magnitude = low
    let phase = magnitude mod 100 +% self.tickCount
    if phase mod 0x4b0 == 0:
      let effect = MobEffect.DIG_SLOWDOWN
      self.getDimension().forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
        if not (self.distanceToSqr(player) >= 2500.0'f32) and player.isSurvival():
          let current = player.getEffect(effect)
          var apply = true
          if player.hasEffect(effect):
            if float32(current[].getAmplifier()) >= amplifier:
              if float32(current[].getDuration()) >= threshold:
                apply = false
          if apply:
            player.addEffect(initMobEffectInstance(effect.getId(), ftoi(duration), ftoi(amplifier)))
            self.getLevel().broadcastEntityEvent(player, EntityEvent(0x23), 0)
        true)
  if not self.hasRestriction():
    self.restrictTo(initBlockPos(self.pos), 16.0'f32)
  self.tailAnimO = self.tailAnim
  var tailSpeed: float32
  if self.isInWater():
    let moving = self.isMoving()
    let speed = self.unkfc8
    if moving:
      if speed >= 0.5'f32:
        tailSpeed = (0.5'f32 - speed) * 0.10000000149011612'f32 + speed
        self.unkfc8 = tailSpeed
      else:
        self.unkfc8 = 4.0'f32
        tailSpeed = 4.0'f32
    else:
      tailSpeed = (0.125'f32 - speed) * 0.20000000298023224'f32 + speed
      self.unkfc8 = tailSpeed
  else:
    self.unkfc8 = 2.0'f32
    if not (0.0'f32 >= self.velocity.y) and self.touchedGround:
      if not self.isSilent():
        self.playSound(LevelSoundEvent(0x55), self.pos, -1)
    let at = initBlockPos(self.pos)
    var solid = false
    if 0.0'f32 > self.velocity.y:
      solid = self.getRegion().isSolidBlockingBlock(BlockPos(x: at.x, y: at.y -% 1, z: at.z))
    self.touchedGround = solid
    tailSpeed = self.unkfc8
  self.tailAnim = tailSpeed + self.tailAnim
  self.spikesAnimO = self.spikesAnim
  if self.isInWater():
    if self.isMoving():
      self.spikesAnim = self.spikesAnim * 0.75'f32
    else:
      self.spikesAnim = (1.0'f32 - self.spikesAnim) * 0.05999999865889549'f32 + self.spikesAnim
  else:
    self.spikesAnim = self.random.nextFloat()
  if self.isMoving() and self.isInWater():
    let view = self.getViewVector(0.0'f32)
    for i in 0 ..< 2:
      let px = ((self.random.nextFloat() + -0.5'f32) * self.width + self.pos.x) + view.x * -1.5'f32
      let py = (self.random.nextFloat() * self.height + self.pos.y) + view.y * -1.5'f32
      let pz = ((self.random.nextFloat() + -0.5'f32) * self.width + self.pos.z) + view.z * -1.5'f32
      discard self.getLevel().addParticle(ParticleType(1), Vec3(x: px, y: py, z: pz), Vec3(x: 0, y: 0, z: 0), 0)
  block search:
    if self.level != nil:
      let target = self.getLevelConst().fetchEntity(EntityUniqueID(id: self.entityData.getInt64(6)), false)
      if target != nil:
        let limit = if self.getStatusFlag(EntityFlags(0x1f)): 0x3c'i32 else: 0x50'i32
        if self.guardianAttackTime < limit:
          inc self.guardianAttackTime
        self.lookControl.setLookAt(target, 90.0'f32, 90.0'f32)
        self.lookControl.tick()
        let aimY = self.height * -0.5'f32 + target.pos.y
        let ownY = self.pos.y
        let dx = target.pos.x - self.pos.x
        let dz = target.pos.z - self.pos.z
        let dy = (aimY - ownY) - self.getEyeHeight()
        let attackTime = self.guardianAttackTime
        let total = if self.getStatusFlag(EntityFlags(0x1f)): 60.0'f32 else: 80.0'f32
        let dist = sqrt((dy * dy + dx * dx) + dz * dz)
        var step = self.random.nextFloat()
        if not (step >= dist):
          let progress = float32(attackTime) / total
          let inv = 1.0'f32 / dist
          let ux = dx * inv
          let uy = dy * inv
          let uz = inv * dz
          let base = 1.7999999523162842'f32 - progress
          let spread = 1.7000000476837158'f32 - progress
          while true:
            let extra = self.random.nextFloat() * spread
            step = step + base
            step = step + extra
            let level = self.getLevel()
            discard level.addParticle(ParticleType(1),
              Vec3(x: ux * step + self.pos.x, y: uy * step + self.pos.y, z: uz * step + self.pos.z),
              Vec3(x: 0, y: 0, z: 0), 0)
            if step >= dist:
              break
        break search
    if self.onGround and not self.isInWater():
      self.velocity.y = self.velocity.y + 0.5'f32
      self.velocity.x = (self.velocity.x + -0.4000000059604645'f32) + self.random.nextFloat() * 0.800000011920929'f32
      self.velocity.z = (-0.4000000059604645'f32 + self.velocity.z) + self.random.nextFloat() * 0.800000011920929'f32
      self.rot.y = self.random.nextFloat() * 360.0'f32
      self.onGround = false
    self.guardianAttackTime = 0
    self.eyeTarget = EntityUniqueID(id: -1)
    var near = self.getRegion().getEntities(self, self.aabb.grow(Vec3(x: 15.0'f32, y: 15.0'f32, z: 15.0'f32)))[]
    if near.len != 0:
      sortByDistance(near, self)
      for other in near:
        if other.hasCategory(EntityCategory(1)):
          self.eyeTarget = other.getUniqueID()
          break
  if self.getTarget() != nil:
    self.rot.y = self.yHeadRot
  Monster_aiStep(self)

proc getTargetEntity(self: Guardian): Entity {.impl: "guardian_getTargetEntity".} =
  if self.level == nil:
    return nil
  self.level.fetchEntity(EntityUniqueID(id: self.entityData.getInt64(6)), false)

proc getAttackAnimationScale(self: Guardian, a: float32): float32 {.impl: "guardian_getAttackAnimationScale".} =
  (float32(self.guardianAttackTime) + a) / (if self.isElder(): 60'f32 else: 80'f32)

proc getTailAnimation(self: Guardian, a: float32): float32 {.impl: "guardian_getTailAnimation".} =
  (self.tailAnim - self.tailAnimO) * a + self.tailAnimO

proc getSpikesAnimation(self: Guardian, a: float32): float32 {.impl: "guardian_getSpikesAnimation".} =
  (self.spikesAnim - self.spikesAnimO) * a + self.spikesAnimO

proc getExperienceReward(self: Guardian): int32 {.impl: "guardian_getExperienceReward".} =
  if self.unkd04 > 0: 10'i32 else: 0'i32

proc isDarkEnoughToSpawn(self: Guardian): bool {.impl: "guardian_isDarkEnoughToSpawn".} =
  true

proc isElderGhost(self: Guardian): bool {.impl: "guardian_isElderGhost".} =
  self.elderGhost

proc setAttackTime(self: Guardian, time: int32) {.impl: "guardian_setAttackTime".} =
  self.guardianAttackTime = time

proc getEyeTarget(self: Guardian): var EntityUniqueID {.impl: "guardian_getEyeTarget".} =
  self.eyeTarget

proc checkSpawnRules(self: Guardian, fromSpawner: bool): bool {.impl: "guardian_checkSpawnRules".} =
  if self.random.genrand_int32() mod 5 != 0:
    return self.getRegion().canSeeSkyFromBelowWater(initBlockPos(self.pos))
  true

proc setTarget(self: Guardian, target: Entity) {.impl: "guardian_setTarget".} =
  var id = 0'i64
  if target != nil:
    id = target.getUniqueID().id
  self.setData(6, id)
  Entity_setTarget(self, target)

proc hurtImpl(self: Guardian, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "guardian_hurtImpl".} =
  if not self.isMoving() and int32(source.getCause()) != 0xe:
    if source.getEntity() != nil and source.getEntity().hasCategory(EntityCategory(2)):
      let attacker = source.getEntity()
      if int32(source.getCause()) != 10 and int32(source.getCause()) != 3:
        discard attacker.hurt(newEntityDamageSource(EntityDamageCause(0x12)), 2, true, false)
  Monster_hurtImpl(self, source, damage, knock, ignite)

proc getMaxHeadXRot(self: Guardian): float32 {.impl: "guardian_getMaxHeadXRot".} =
  180'f32

proc canSeeInvisible(self: Guardian): bool {.impl: "guardian_canSeeInvisible".} =
  true
