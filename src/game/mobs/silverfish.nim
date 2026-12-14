import api
import game/mobs/gamemobsutil

proc construct(self: Silverfish, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "silverfish_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x17
  self.categories = self.categories or 0x2000

proc aiStep(self: Silverfish) {.impl: "silverfish_aiStep".} =
  Monster_aiStep(self)

proc normalTick(self: Silverfish) {.impl: "silverfish_normalTick".} =
  Monster_normalTick(self)

proc getEntityTypeId(self: Silverfish): int32 {.impl: "silverfish_getEntityTypeId".} =
  0x40b27

proc findAttackTarget(self: Silverfish): Entity {.impl: "silverfish_findAttackTarget".} =
  if not (self.getBrightness(1.0'f32) >= 0.5'f32):
    return self.getDimension().getNearestPlayer(self, 16.0'f32)
  nil

proc playStepSound(self: Silverfish, pos: BlockPos, blockId: int32) {.impl: "silverfish_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc handleEntityEvent(self: Silverfish, event: EntityEvent, data: int32) {.impl: "silverfish_handleEntityEvent".} =
  if int32(event) == 0x1b:
    self.spawnAnim()
  else:
    Mob_handleEntityEvent(self, event, data)

proc getWalkTargetValue(self: Silverfish, pos: BlockPos): float32 {.impl: "silverfish_getWalkTargetValue".} =
  if self.getRegion().getBlockID(pos) == Block.mStone.blockId:
    return 10.0'f32
  Monster_getWalkTargetValue(self, pos)

proc isDarkEnoughToSpawn(self: Silverfish): bool {.impl: "silverfish_isDarkEnoughToSpawn".} =
  true

proc spawnAnim(self: Silverfish) {.impl: "silverfish_spawnAnim".} =
  for i in 0 ..< 0x14:
    let gx = self.random.nextGaussian()
    let gy = self.random.nextGaussian()
    let gz = self.random.nextGaussian()
    let r1 = self.random.nextFloat()
    let r2 = self.random.nextFloat()
    let r3 = self.random.nextFloat()
    let vel = Vec3(x: gx * 0.019999999552965164'f32, y: gy * 0.019999999552965164'f32,
                   z: gz * 0.019999999552965164'f32)
    let pos = Vec3(
      x: ((gx * -0.19999998807907104'f32 + self.pos.x) - self.width) + (r1 + r1) * self.width,
      y: r2 * self.height + (gy * -0.19999998807907104'f32 + self.pos.y),
      z: ((gz * -0.19999998807907104'f32 + self.pos.z) - self.width) + (r3 + r3) * self.width)
    discard self.getLevel().addParticle(ParticleType(5), pos, vel, 0)

proc useNewAi(self: Silverfish): bool {.impl: "silverfish_useNewAi".} =
  true

proc checkSpawnRules(self: Silverfish, fromSpawner: bool): bool {.impl: "silverfish_checkSpawnRules".} =
  let p = self.getPos()
  if self.getDimension().getNearestPlayer(p.x, p.y, p.z, 5.0'f32) == nil:
    return Monster_checkSpawnRules(self, fromSpawner)
  false

proc destruct(self: Silverfish) {.impl: "silverfish_destruct".} =
  Mob_destruct(self)
