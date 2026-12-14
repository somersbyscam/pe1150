import api

proc construct(self: BowItem, name: string, id: int32) {.impl: "bowitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.pullingIcons.len:
    self.pullingIcons[i] = initTextureUVCoordinateSet()
  self.maxStackSize = 1
  discard self.setMaxDamage(0x180)
  self.frameCount = 0
  self.animatesInToolbar = false
  discard self.setUseAnimation(UseAnimation(4))
  discard self.setMaxUseDuration(72000)

proc setIcon(self: BowItem, name: string, index: int32): Item {.impl: "bowitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.frameCount = 3
  for i in 0'i32 ..< 3:
    self.pullingIcons[i] = Item.getTextureUVCoordinateSet("bow_pulling", i)
  self

proc releaseUsing(self: BowItem, inst: var ItemInstance, player: Player, durationLeft: int32) {.impl: "bowitem_releaseUsing".} =
  let d = float32(self.maxUseDuration - durationLeft)
  let a = 0.05000000074505806'f32 * d
  var power = (d * 0.10000000149011612'f32 + a * a) * 0.3333333432674408'f32
  power = minss(power, 1.0'f32)
  if not (0.10000000149011612'f32 <= power):
    return
  let infinity = EnchantUtils.getEnchantLevel(0x16, inst)
  let supplies = player.getSupplies()
  let plain = initItemInstance(Item.mArrow)
  var ammo: ItemInstance
  var fromOffhand = false
  if infinity == 0 and player.hasPriorityAmmunition():
    ammo = player.getOffhandSlot()[]
    fromOffhand = true
  else:
    ammo = supplies.getItem(supplies.getSlotWithItem(plain, false, false), ContainerID(0))
  if ammo.item != Item.mArrow:
    ammo = plain
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(5))
  let level = player.getLevel()
  level.broadcastSoundEvent(player.getRegion(), LevelSoundEvent(0x14), player.getAttachPos(EntityLocation(2)), -1, EntityType(1), false, false)
  if not level.isClientSide():
    let pos = player.getPos()
    let dir = Vec3.directionFromRotation(player.getRotation())
    let spawner = player.getLevel().getSpawner()
    let ident = initEntityDefinitionIdentifier(EntityType(0x400050))
    let back = Vec3(x: -dir.x, y: -dir.y, z: -dir.z)
    let projectile = spawner[].spawnProjectile(player.getRegion(), ident, player, pos, back)
    if not projectile.isNil:
      projectile.heightOffset = 0.0'f32
      let arrow = Arrow(projectile)
      let comp = projectile.getProjectileComponent()
      if comp == nil:
        arrow.shoot(dir, 3.0'f32 * power, 1.0'f32, Vec3.ZERO)
      else:
        let uncertainty = comp.getUncertainty(level.getDifficulty())
        let angle = comp.getShooterAngle(player)
        arrow.shoot(angle, comp.getThrowPower() * power, uncertainty, Vec3.ZERO)
        comp.unk188 = true
      ArrowItem(ammo.item).applyEffect(arrow, ammo)
      if zfEq(power, 1.0'f32):
        arrow.setCritical(true)
      var endless = 0'i32
      if infinity != 0:
        endless = int32(arrow.getAuxValue() == 0)
      arrow.setEnchantInfinity(endless)
      var lvl = EnchantUtils.getEnchantLevel(0x13, inst)
      if lvl > 0:
        arrow.setEnchantPower(lvl)
      lvl = EnchantUtils.getEnchantLevel(0x14, inst)
      if lvl > 0:
        arrow.setEnchantPunch(lvl)
      lvl = EnchantUtils.getEnchantLevel(0x15, inst)
      if lvl > 0:
        arrow.setEnchantFlame(1)
  if not player.abilities.getBool(Abilities.INSTABUILD):
    inst.hurtAndBreak(1, player)
    if inst.count == 0:
      let sel = player.getSupplies().getSelectedSlot()
      supplies.clearSlot(sel.slot, sel.containerId)
    if fromOffhand:
      var rest = initItemInstance(ammo)
      rest.remove(1)
      player.setOffhandSlot(rest)
    elif ammo.item.id == Item.mArrow.id:
      if cast[int16](uint16(ammo.getAuxValue() and 0xffff)) > 0 or infinity == 0:
        discard supplies.removeResource(ammo.getId())

proc getLaunchPower(self: BowItem, durationLeft: int32): float32 {.impl: "bowitem_getLaunchPower".} =
  let d = float32(self.maxUseDuration - durationLeft)
  let a = 0.05000000074505806'f32 * d
  result = (d * 0.10000000149011612'f32 + a * a) * 0.3333333432674408'f32
  result = minss(result, 1.0'f32)

proc getAnimationFrameFor(self: BowItem, mob: Mob): int32 {.impl: "bowitem_getAnimationFrameFor".} =
  let remaining = mob.getItemUseDuration()
  if remaining != 0:
    let used = float32(self.maxUseDuration - remaining)
    let a = 0.05'f32 * used
    var f = (used * 0.1'f32 + a * a) * 0.33333334'f32
    f = minss(f, 1.0'f32)
    result = ftoi(float32(self.frameCount) * 0.99'f32 * f) + 1

proc getEnchantSlot(self: BowItem): int32 {.impl: "bowitem_getEnchantSlot".} = 0x20

proc getEnchantValue(self: BowItem): int32 {.impl: "bowitem_getEnchantValue".} = 1

proc use(self: BowItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "bowitem_use".} =
  if not player.abilities.getBool(Abilities.INSTABUILD):
    let offhand = player.getOffhandSlot()
    if offhand[].item != Item.mArrow and not player.hasResource(int32(Item.mArrow.id)):
      return addr inst
  player.startUsingItem(inst, self.maxUseDuration)
  addr inst

proc mineBlock(self: BowItem, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "bowitem_mineBlock".} = true

proc hurtEnemy(self: BowItem, inst: var ItemInstance, target: Mob, attacker: Mob) {.impl: "bowitem_hurtEnemy".} = discard

proc destruct(self: BowItem) {.impl: "bowitem_destruct".} = Item_destruct(self)

proc getIcon(self: BowItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "bowitem_getIcon".} =
  if frame == 0:
    return self.icon
  addr self.pullingIcons[frame - 1]
