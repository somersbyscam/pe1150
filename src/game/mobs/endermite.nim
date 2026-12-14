import api
import game/mobs/gamemobsutil

proc construct(self: Endermite, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "endermite_construct".} =
  construct(Monster(self), definitions, identifier)
  self.lifetime = 0
  self.categories = self.categories or 0x2000
  self.unkf4 = 0x49

proc getEyeHeight(self: Endermite): float32 {.impl: "endermite_getEyeHeight".} =
  0.1'f32

proc checkSpawnRules(self: Endermite, fromSpawner: bool): bool {.impl: "endermite_checkSpawnRules".} =
  let spawn = Monster_checkSpawnRules(self, fromSpawner)
  if spawn:
    return self.getDimension().getNearestPlayer(self, 5.0'f32) == nil
  fromSpawner

proc aiStep(self: Endermite) {.impl: "endermite_aiStep".} =
  Monster_aiStep(self)
  for i in 0 ..< 2:
    let ox = (self.random.nextFloat() + -0.5'f32) * self.width
    let oy = (self.random.nextFloat() + -0.5'f32) * self.height
    let oz = (self.random.nextFloat() + -0.5'f32) * self.width
    var vx = self.random.nextFloat() + -0.5'f32
    vx = vx + vx
    let vy = -self.random.nextFloat()
    var vz = self.random.nextFloat() + -0.5'f32
    vz = vz + vz
    discard self.getLevel().addParticle(ParticleType(0x14),
      Vec3(x: ox + self.pos.x, y: oy + self.pos.y, z: oz + self.pos.z), Vec3(x: vx, y: vy, z: vz), 0)
  if not self.getLevel().isClientSide():
    var keep = false
    if self.hasComponent("minecraft:nameable"):
      keep = self.getNameTag() != ""
    if not keep:
      self.lifetime = self.lifetime +% 1
    if self.lifetime > 0x95f:
      self.remove()

proc normalTick(self: Endermite) {.impl: "endermite_normalTick".} =
  self.yBodyRot = self.rot.y
  Monster_normalTick(self)

proc getRidingHeight(self: Endermite): float32 {.impl: "endermite_getRidingHeight".} =
  0.1'f32

proc readAdditionalSaveData(self: Endermite, tag: CompoundTag) {.impl: "endermite_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  self.lifetime = tag.getInt("Lifetime")

proc addAdditionalSaveData(self: Endermite, tag: CompoundTag) {.impl: "endermite_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  tag.putInt("Lifetime", self.lifetime)

proc getExperienceReward(self: Endermite): int32 {.impl: "endermite_getExperienceReward".} =
  if self.unkd04 > 0: 3'i32 else: 0'i32

proc getEntityTypeId(self: Endermite): int32 {.impl: "endermite_getEntityTypeId".} =
  0x40b37

proc destruct(self: Endermite) {.impl: "endermite_destruct".} =
  Mob_destruct(self)
