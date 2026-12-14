import api
import game/mobs/gamemobsutil

proc construct(self: EnderCrystal, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "endercrystal_construct".} =
  construct(Entity(self), definitions, identifier)
  self.defineData(0x30, BlockPos.ZERO)
  self.unkf4 = 0x48

proc reloadHardcoded(self: EnderCrystal, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "endercrystal_reloadHardcoded".} =
  if not self.initialized:
    self.unk1d8 = true
    self.time = int32(self.getLevel().getRandom().genrand_int32() mod 100000'u32)

proc normalTick(self: EnderCrystal) {.impl: "endercrystal_normalTick".} =
  self.posOld = self.pos
  self.time = self.time +% 1
  if not self.getLevel().isClientSide():
    let here = initBlockPos(self.pos)
    let below = initBlockPos(self.pos.x, self.pos.y + -1.0'f32, self.pos.z)
    let region = self.getRegion()
    if int32(region.getDimensionId()) == 2:
      if region.getBlockID(below) != Block.mAir.blockId:
        if region.getBlockID(here) != Block.mFire.blockId:
          discard region.setBlock(here, Block.mFire.blockId, 3)
  Entity_normalTick(self)

proc getShadowRadius(self: EnderCrystal): float32 {.impl: "endercrystal_getShadowRadius".} =
  0.5'f32

proc getEntityTypeId(self: EnderCrystal): int32 {.impl: "endercrystal_getEntityTypeId".} =
  0x47

proc addAdditionalSaveData(self: EnderCrystal, tag: CompoundTag) {.impl: "endercrystal_addAdditionalSaveData".} =
  let target = self.getBlockTarget()
  if target.x != BlockPos.ZERO.x or target.y != BlockPos.ZERO.y or target.z != BlockPos.ZERO.z:
    tag.putInt("BlockTargetX", target.x)
    tag.putInt("BlockTargetY", target.y)
    tag.putInt("BlockTargetZ", target.z)

proc readAdditionalSaveData(self: EnderCrystal, tag: CompoundTag) {.impl: "endercrystal_readAdditionalSaveData".} =
  var target = BlockPos(x: 0, y: 0, z: 0)
  target.x = tag.getInt("BlockTargetX")
  target.y = tag.getInt("BlockTargetY")
  target.z = tag.getInt("BlockTargetZ")
  self.setBlockTarget(target)

proc isInvulnerableTo(self: EnderCrystal, source: EntityDamageSource): bool {.impl: "endercrystal_isInvulnerableTo".} =
  let attacker = source.getEntity()
  if attacker == nil or attacker.getEntityTypeId() != 0xb35:
    return Entity_isInvulnerableTo(self, source)
  true

proc hurtImpl(self: EnderCrystal, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "endercrystal_hurtImpl".} =
  let client = self.getLevel().isClientSide()
  if damage > 0 and not client:
    if int32(self.getRegion().getDimensionId()) == 2:
      TheEndDimension(self.getRegion().getDimension2()).dragonFight[].onCrystalDestroyed(self, source)
  Entity_hurtImpl(self, source, damage, knock, ignite)

proc setBeamTarget(self: EnderCrystal, pos: BlockPos) {.impl: "endercrystal_setBeamTarget".} =
  self.setData(0x30, pos)

proc isPickable(self: EnderCrystal): bool {.impl: "endercrystal_isPickable".} =
  true

proc destruct(self: EnderCrystal) {.impl: "endercrystal_destruct".} =
  Entity_destruct(self)
