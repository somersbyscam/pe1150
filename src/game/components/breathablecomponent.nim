import std/hashes
import api
import game/components/componentstypes

func hash(blk: Block): Hash = hash(cast[pointer](blk))

proc construct(self: BreathableComponent, mob: Mob) {.impl: "breathablecomponent_construct".} = self.mob = mob

proc initFromDefinition(self: BreathableComponent) {.impl: "breathablecomponent_initFromDefinition".} =
  let description = self.mob.description
  let d = description.breathable
  self.mob.entityData.setShortData(0x2b'u16, cast[int16](d.totalSupply *% 20))
  self.suffocateTime = d.suffocateTime *% 20
  self.breathesAir = d.breathesAir
  self.breathesWater = d.breathesWater
  self.breathesLava = d.breathesLava
  self.breathesSolids = d.breathesSolids
  self.breatheBlocks = d.breatheBlocks
  self.nonBreatheBlocks = d.nonBreatheBlocks
  self.generatesBubbles = d.generatesBubbles
  let total = self.mob.entityData.getShort(0x2b)
  self.mob.entityData.setShortData(7'u16, total)

proc setTotalAirSupply(self: BreathableComponent, supply: int16) {.impl: "breathablecomponent_setTotalAirSupply".} =
  self.mob.entityData.setShortData(0x2b'u16, supply)

proc setAirSupply(self: BreathableComponent, supply: int16) {.impl: "breathablecomponent_setAirSupply".} =
  self.mob.entityData.setShortData(7'u16, supply)

proc getTotalAirSupply(self: BreathableComponent): int32 {.impl: "breathablecomponent_getTotalAirSupply".} =
  int32(self.mob.entityData.getShort(0x2b))

proc addAdditionalSaveData(self: BreathableComponent, tag: CompoundTag) {.impl: "breathablecomponent_addAdditionalSaveData".} =
  tag.putShort("Air", self.mob.entityData.getShort(7))

proc getAirSupply(self: BreathableComponent): int32 {.impl: "breathablecomponent_getAirSupply".} =
  int32(self.mob.entityData.getShort(7))

proc readAdditionalSaveData(self: BreathableComponent, tag: CompoundTag) {.impl: "breathablecomponent_readAdditionalSaveData".} =
  self.mob.entityData.setShortData(7'u16, tag.getShort("Air"))

proc randomUnit(self: BreathableComponent): float32 =
  float32(float64(self.mob.random.genrand_int32()) * 2.3283064365386963e-10)

proc negativeUnit(self: BreathableComponent): float32 =
  float32((0.0 - float64(self.mob.random.genrand_int32())) * 2.3283064365386963e-10)

proc spreadAround(self: BreathableComponent): float32 =
  let a = self.randomUnit()
  let b = self.negativeUnit()
  b + a

proc tick(self: BreathableComponent) {.impl: "breathablecomponent_tick".} =
  if not self.mob.isAlive():
    return
  let breathing = self.canBreathe()
  self.mob.setStatusFlag(EntityFlags(0x21), breathing)
  var safe = breathing
  if self.mob.hasCategory(EntityCategory(1)):
    if Player(self.mob).abilities.getBool(Abilities.INSTABUILD):
      safe = true
  var air = self.mob.entityData.getShort(7)
  if not safe:
    let level = EnchantUtils.getBestEnchantLevel(6, self.mob, EquipmentFilter(3))
    let underWater = self.mob.isUnderLiquid(MaterialType(5))
    if underWater and self.generatesBubbles:
      for i in 0 ..< 8:
        let dx = self.spreadAround()
        let dy = self.spreadAround()
        let dz = self.spreadAround()
        let level2 = self.mob.getLevel()
        let pos = Vec3(x: dx + self.mob.pos.x, y: dy + self.mob.pos.y, z: dz + self.mob.pos.z)
        discard level2.addParticle(ParticleType(1), pos, self.mob.velocity, 0)
    let chance = cast[uint32](level +% 1)
    var consume = true
    if chance != 0:
      consume = self.mob.random.genrand_int32() mod chance == 0
    air = cast[int16](cast[uint16](air) - uint16(ord(consume)))
    if int32(air) <= cast[int32](chance * cast[uint32](self.suffocateTime)):
      if not self.mob.getLevel().isClientSide():
        let source = newEntityDamageSource(EntityDamageCause(int32(ord(underWater)) * 5 + 4))
        discard self.mob.hurt(source, 2, true, false)
      air = 0
  else:
    air = self.mob.entityData.getShort(0x2b)
  self.mob.entityData.setShortData(7'u16, air)

proc canBreathe(self: BreathableComponent): bool {.impl: "breathablecomponent_canBreathe".} =
  let head = self.mob.getHeadHeight()
  let point = Vec3(x: self.mob.pos.x, y: self.mob.pos.y + head, z: self.mob.pos.z)
  let pos = initBlockPos(point)
  let full = self.mob.getRegion().getBlockAndData(pos)
  let blk = Block.mBlocks[int(full.id.value)]
  let material = blk.getMaterial()
  for effect in self.mob.getAllEffects():
    if effect.getId() == MobEffect.WATER_BREATHING.getId():
      return true
  if unowned(blk) in self.breatheBlocks:
    return true
  if unowned(blk) in self.nonBreatheBlocks:
    return false
  var buffer = initAABB()
  buffer = blk.getAABB(self.mob.getRegion(), pos, buffer, int32(full.data), false, 0)
  let inside = buffer.contains(point)
  if blk != Block.mAir and (material.isSolid() or material.isLiquid()):
    if material.isLiquid() and not material.isSuperHot():
      return self.breathesWater
    if material.isLiquid() and material.isSuperHot():
      return self.breathesLava
    if blk.isSolidBlockingBlock():
      let considered = self.mob.getRegion().isConsideredSolidBlock(pos)
      if inside and considered:
        return self.breathesSolids
  self.breathesAir
