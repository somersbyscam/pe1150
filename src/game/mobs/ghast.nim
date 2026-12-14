import gamemath
import api
import game/achievements/progress
import game/entity/entitytypes

proc construct(self: Ghast, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "ghast_construct".} =
  construct(Mob(self), definitions, identifier)
  self.target = initTempEPtr[Player]()
  self.unkfb0 = Vec3.ZERO
  self.unkfbc = 0
  self.unkfc0 = 0
  self.unkfc4 = 0
  self.explosionPower = 1
  self.unk13c = -3.5'f32
  self.unkf4 = 0x13
  self.unkf24 = 100

proc getEntityTypeId(self: Ghast): int32 {.impl: "ghast_getEntityTypeId".} =
  0xb29

proc hurtImpl(self: Ghast, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "ghast_hurtImpl".} =
  let attacker = source.getEntity()
  let damaging = source.getDamagingEntity()
  if attacker == nil or damaging == nil or damaging.getEntityTypeId() != 0x400055 or
      not attacker.hasCategory(EntityCategory(1)):
    return Mob_hurtImpl(self, source, damage, knock, ignite)
  discard Mob_hurtImpl(self, source, 1000, knock, ignite)
  let player = Player(attacker)
  player.sendEventPacket(newEventPacket(player, MinecraftEventingAchievementIds(0x25), true))
  achievementsGrant(player, achGhast)
  true

proc getExperienceReward(self: Ghast): int32 {.impl: "ghast_getExperienceReward".} =
  if self.unkd04 > 0:
    let count = self.getEquipmentCount()
    let r = self.getLevelConst().getRandom().genrand_int32()
    return (int32(r and 1) +% 1) *% count +% 5
  0

proc newServerAiStep(self: Ghast) {.impl: "ghast_newServerAiStep".} =
  Mob_newServerAiStep(self)
  if not self.getLevel().isClientSide():
    if int32(self.getLevel().getDifficulty()) == 0:
      self.remove()
  self.checkDespawn()
  self.unkfc0 = self.unkfc4
  let wanted = self.getTarget()
  if wanted != nil and wanted.hasCategory(EntityCategory(1)) and Entity(self.target.entity) != wanted:
    self.target.set(Player(wanted))
  discard self.target.lock()
  if self.target.entity != nil:
    var drop = self.target.entity.isRemoved()
    if not drop:
      drop = self.target.lock().isInCreativeMode()
    if drop:
      self.target.unset()
  discard self.target.lock()
  var search = self.target.entity == nil
  if not search:
    let ticks = self.unkfbc
    self.unkfbc = ticks -% 1
    search = ticks < 1
  if search:
    let nearest = self.getDimension().getNearestPlayer(self, 100.0'f32)
    if nearest != nil and not nearest.isInCreativeMode():
      self.unkfbc = 0x14
      if self.target.entity != nearest:
        self.target.set(nearest)
      self.setPersistent()
  discard self.target.lock()
  var angle: float64
  if self.target.entity != nil and not (self.target.entity.distanceToSqr(self) >= 4096.0'f32):
    let found = self.target.lock()
    angle = arctan2(float64(found.pos.x - self.pos.x), float64(found.pos.z - self.pos.z))
  else:
    angle = arctan2(float64(self.velocity.x), float64(self.velocity.z))
  let yaw = float32(angle) * -180.0'f32 / Math.PI
  self.rot.y = yaw
  self.yBodyRot = yaw
  self.yHeadRot = yaw

proc useNewAi(self: Ghast): bool {.impl: "ghast_useNewAi".} =
  true

proc checkSpawnRules(self: Ghast, fromSpawner: bool): bool {.impl: "ghast_checkSpawnRules".} =
  if self.random.genrand_int32() mod 20 == 0:
    if not Mob_checkSpawnRules(self, fromSpawner):
      return false
    return int32(self.getLevel().getDifficulty()) != 0
  false

proc addAdditionalSaveData(self: Ghast, tag: CompoundTag) {.impl: "ghast_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)
  tag.putInt("ExplosionPower", self.explosionPower)

proc readAdditionalSaveData(self: Ghast, tag: CompoundTag) {.impl: "ghast_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)
  if tag.contains("ExplosionPower", TagType(3)):
    self.explosionPower = tag.getInt("ExplosionPower")

proc isCharging(self: Ghast): bool {.impl: "ghast_isCharging".} =
  self.entityData.getInt8(0x16) != 0

proc canReach(self: Ghast, pos: Vec3, distance: float32): bool {.impl: "ghast_canReach".} =
  let scale = 1.0'f32 / distance
  let step = Vec3(x: (pos.x - self.pos.x) * scale, y: (pos.y - self.pos.y) * scale,
                  z: scale * (pos.z - self.pos.z))
  var box = self.aabb
  if not (1.0'f32 >= distance):
    var i = 2'i32
    while true:
      box.move(step)
      if self.getRegion().fetchAABBs(box, true)[].len != 0:
        return false
      let walked = float32(i)
      inc i
      if walked >= distance:
        break
  true

proc getAmbientSoundPostponeTicks(self: Ghast): int32 {.impl: "ghast_getAmbientSoundPostponeTicks".} =
  100

proc destruct(self: Ghast) {.impl: "ghast_destruct".} =
  self.target.unset()
  Mob_destruct(self)
