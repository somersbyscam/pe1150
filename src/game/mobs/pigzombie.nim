import api

proc construct(self: PigZombie, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "pigzombie_construct".} =
  construct(Zombie(self), definitions, identifier)
  self.angerTime = 0
  self.playAngrySoundIn = 0
  self.categories = self.categories or 0x4004
  self.stunnedTime = 0x3c
  self.setZombieType(ZombieZombieType.Pigman)
  self.unke78 = 1.2000000476837158'f32

proc getExperienceReward(self: PigZombie): int32 {.impl: "pigzombie_getExperienceReward".} =
  if self.unkd04 > 0:
    if self.isBaby():
      return 0xc
    return Zombie_getExperienceReward(self)
  0

proc normalTick(self: PigZombie) {.impl: "pigzombie_normalTick".} =
  if self.stunnedTime > 0:
    self.stunnedTime = self.stunnedTime - 1
  if self.playAngrySoundIn > 0:
    self.playAngrySoundIn = self.playAngrySoundIn - 1
    if self.playAngrySoundIn == 0:
      self.playSynchronizedSound(LevelSoundEvent(0x12), self.getAttachPos(EntityLocation(3)), -1, false)
  Monster_normalTick(self)

proc checkSpawnRules(self: PigZombie, fromSpawner: bool): bool {.impl: "pigzombie_checkSpawnRules".} =
  let region = self.getRegion()
  if int32(self.getLevel().getDifficulty()) < 1:
    return false
  if not region.isUnobstructedByEntities(self.aabb, nil):
    return false
  region.fetchAABBs(self.aabb, true)[].len == 0

proc addAdditionalSaveData(self: PigZombie, tag: CompoundTag) {.impl: "pigzombie_addAdditionalSaveData".} =
  HumanoidMonster_addAdditionalSaveData(self, tag)
  tag.putShort("Anger", cast[int16](self.angerTime))

proc readAdditionalSaveData(self: PigZombie, tag: CompoundTag) {.impl: "pigzombie_readAdditionalSaveData".} =
  HumanoidMonster_readAdditionalSaveData(self, tag)
  self.angerTime = int32(tag.getShort("Anger"))

proc findAttackTarget(self: PigZombie): Entity {.impl: "pigzombie_findAttackTarget".} =
  var found: Entity = nil
  if self.stunnedTime == 0:
    let anger = self.angerTime
    found = Monster_findAttackTarget(self)
    if anger == 0:
      if found != nil and not (found.distanceTo(self.pos) >= 5.0'f32):
        return found
      found = nil
  found

proc hurtImpl(self: PigZombie, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "pigzombie_hurtImpl".} =
  if source.isEntitySource():
    let attacker = source.getEntity()
    let area = self.aabb.grow(Vec3(x: 12.0'f32, y: 12.0'f32, z: 12.0'f32))
    let region = self.getRegion()
    for other in region.getEntities(self, area)[]:
      if other.getEntityTypeId() == 0x10b24:
        let pig = PigZombie(other.get)
        pig.setTarget(attacker)
        pig.angerTime = int32((pig.random.genrand_int32() mod 400'u32) * 400'u32)
        pig.playAngrySoundIn = int32(pig.random.genrand_int32() mod 40'u32)
        pig.setLastHurtByMob(Mob(attacker))
  Monster_hurtImpl(self, source, damage, knock, ignite)

proc alert(self: PigZombie, target: Mob) {.impl: "pigzombie_alert".} =
  self.setTarget(target)
  self.angerTime = int32((self.random.genrand_int32() mod 400'u32) * 400'u32)
  self.playAngrySoundIn = int32(self.random.genrand_int32() mod 40'u32)
  self.setLastHurtByMob(target)

proc getEntityTypeId(self: PigZombie): int32 {.impl: "pigzombie_getEntityTypeId".} =
  0x10b24

proc getAttackTime(self: PigZombie): int32 {.impl: "pigzombie_getAttackTime".} =
  0x28

proc destruct(self: PigZombie) {.impl: "pigzombie_destruct".} =
  Mob_destruct(self)
