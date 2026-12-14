import std/strutils
import api
import game/mobs/gamemobsutil

proc construct(self: Npc, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "npc_construct".} =
  construct(Mob(self), definitions, identifier)
  self.unkf4 = 0x3f
  self.defineData(0x29, Npc.Skins[0].id)
  self.unkf98 = false
  self.setPersistent()
  self.unke78 = 1.8'f32
  var component: ref NpcComponent
  new(component)
  construct(component[], self)
  self.npcComponent = component

proc reloadHardcoded(self: Npc, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "npc_reloadHardcoded".} =
  discard

proc initializeComponents(self: Npc, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "npc_initializeComponents".} =
  Mob_initializeComponents(self, initMethod, params)
  if int32(initMethod) == 2:
    self.setData(0x29, Npc.Skins[0].id)

proc setSkinId(self: Npc, skinId: string, a1: bool) {.impl: "npc_setSkinId".} =
  if not a1 and self.getLevel().isClientSide():
    self.setData(0x29, skinId)
    self.npcComponent[].sendChangedPacket()
    return
  self.setData(0x29, skinId)

proc useNewAi(self: Npc): bool {.impl: "npc_useNewAi".} =
  true

proc serverAiMobStep(self: Npc) {.impl: "npc_serverAiMobStep".} =
  discard

proc newServerAiStep(self: Npc) {.impl: "npc_newServerAiStep".} =
  Mob_newServerAiStep(self)

proc getFormattedNameTag(self: Npc): string {.impl: "npc_getFormattedNameTag".} =
  let name = self.getNameTag()
  if name.len == 0:
    return Util.EMPTY_STRING
  ColorFormat.YELLOW & name

proc addAdditionalSaveData(self: Npc, tag: CompoundTag) {.impl: "npc_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)
  let skin = self.entityData.getString(0x29)
  if skin.len != 0:
    tag.putString(Npc.SKIN_ID_TAG, skin)

proc getSkinId(self: Npc): string {.impl: "npc_getSkinId".} =
  self.entityData.getString(0x29)

proc readAdditionalSaveData(self: Npc, tag: CompoundTag) {.impl: "npc_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)
  if tag.contains(Npc.SKIN_ID_TAG):
    self.setData(0x29, tag.getString(Npc.SKIN_ID_TAG))

proc getEntityTypeId(self: Npc): int32 {.impl: "npc_getEntityTypeId".} =
  0x133

proc die(self: Npc, source: EntityDamageSource) {.impl: "npc_die".} =
  discard

proc acceptClientsideEntityData(self: Npc, player: Player, packet: SetEntityDataPacket): bool {.impl: "npc_acceptClientsideEntityData".} =
  result = player.isWorldBuilder()
  if result:
    self.getEntityData().assignValues(packet.items, self)

proc canBeAffected(self: Npc, effect: MobEffectInstance): bool {.impl: "npc_canBeAffected".} =
  false

proc canShowNameTag(self: Npc): bool {.impl: "npc_canShowNameTag".} =
  true

proc isPushable(self: Npc): bool {.impl: "npc_isPushable".} =
  false

proc isFishable(self: Npc): bool {.impl: "npc_isFishable".} =
  false

proc isTargetable(self: Npc): bool {.impl: "npc_isTargetable".} =
  false

proc getEyeHeight(self: Npc): float32 {.impl: "npc_getEyeHeight".} =
  1.62'f32

proc hurtImpl(self: Npc, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "npc_hurtImpl".} =
  let cause = int32(source.getCause())
  if uint32(cause - 0xc) > 1'u32:
    if cause != 2:
      return false
    if not Player(source.getEntity()).isWorldBuilder():
      return false
  if not self.getLevel().isClientSide():
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0x3d), 0)
  self.remove()
  false

proc knockback(self: Npc, source: Entity, damage: int32, dx: float32, dz: float32, power: float32) {.impl: "npc_knockback".} =
  discard

proc push(self: Npc, other: Entity, a1: bool) {.impl: "npc_push".} =
  Entity_push(self, other, true)

proc push(self: Npc, delta: Vec3) {.impl: "npc_pushV2".} =
  discard

proc buildDebugInfo(self: Npc, text: var string) {.impl: "npc_buildDebugInfo".} =
  var goals = ""
  self.goalSelector.buildDebugInfo(goals)
  if goals.len != 0:
    text.add(" : ")
    text.add(goals)
  text.add(Util.format(" %.2f", [fmtArg(self.getSpeed())]))

proc getDescriptionCharCount(self: Npc): int32 {.impl: "npc_getDescriptionCharCount".} =
  int32(self.npcComponent[].getInteractiveText().len)

proc hasLink(self: Npc): bool {.impl: "npc_hasLink".} =
  self.npcComponent[].getHyperLink() != ""

proc canExistWhenDisallowMob(self: Npc): bool {.impl: "npc_canExistWhenDisallowMob".} =
  true

proc breaksFallingBlocks(self: Npc): bool {.impl: "npc_breaksFallingBlocks".} =
  true

proc canBePulledIntoVehicle(self: Npc): bool {.impl: "npc_canBePulledIntoVehicle".} =
  false

proc destruct(self: Npc) {.impl: "npc_destruct".} =
  Mob_destruct(self)
