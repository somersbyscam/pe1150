import api

proc construct(self: ExperiencePotionItem, name: string, id: int32) {.impl: "experiencepotionitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.maxStackSize = 64

proc isGlint(self: ExperiencePotionItem, inst: ItemInstance): bool {.impl: "experiencepotionitem_isGlint".} = true

proc use(self: ExperiencePotionItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "experiencepotionitem_use".} =
  if not player.abilities.getBool(Abilities.INSTABUILD):
    inst.remove(1)
  player.swing()
  let level = player.getLevel()
  player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  if not level.isClientSide():
    discard level.getSpawner()[].spawnProjectile(player.getRegion(), initEntityDefinitionIdentifier(EntityType(0x400044)), player, player.getPos(), Vec3.ZERO)
  addr inst

proc isThrowable(self: ExperiencePotionItem): bool {.impl: "experiencepotionitem_isThrowable".} = true

proc dispense(self: ExperiencePotionItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "experiencepotionitem_dispense".} =
  let f = int(face)
  let dir = Vec3(x: float32(Facing.STEP_X[f]), y: float32(Facing.STEP_Y[f]) + 0.1'f32, z: float32(Facing.STEP_Z[f]))
  let level = region.getLevel2()
  let spawned = level.getSpawner()[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x400044)), nil, pos, dir)
  if not spawned.isNil:
    container.removeItem(slot, 1)
    level.broadcastLevelEvent(LevelEvent(0x3ea), pos, 0x13332, nil)
  not spawned.isNil

proc destruct(self: ExperiencePotionItem) {.impl: "experiencepotionitem_destruct".} = Item_destruct(self)
