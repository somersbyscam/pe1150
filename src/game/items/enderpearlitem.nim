import api

proc construct(self: EnderpearlItem, name: string, id: int32) {.impl: "enderpearlitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setMaxStackSize(self, 16)

proc use(self: EnderpearlItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "enderpearlitem_use".} =
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(4))
  player.swing()
  if not player.abilities.getBool(Abilities.INSTABUILD):
    inst.remove(1)
  let level = player.getLevel()
  player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  if not level.isClientSide():
    discard level.getSpawner()[].spawnProjectile(player.getRegion(), initEntityDefinitionIdentifier(EntityType(0x400057)), player, player.getPos(), Vec3.ZERO)
  inst.startCoolDown(player)
  addr inst

proc getCooldownType(self: EnderpearlItem): int32 {.impl: "enderpearlitem_getCooldownType".} = 1

proc getCooldownTime(self: EnderpearlItem): int32 {.impl: "enderpearlitem_getCooldownTime".} = 0x14

proc destruct(self: EnderpearlItem) {.impl: "enderpearlitem_destruct".} = Item_destruct(self)

proc isThrowable(self: EnderpearlItem): bool {.impl: "enderpearlitem_isThrowable".} = true
