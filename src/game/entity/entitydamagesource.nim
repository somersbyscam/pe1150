import api

proc lookupCause(T: typedesc[EntityDamageSource], name: string): EntityDamageCause {.impl: "entitydamagesource_lookupCause".} =
  const names = ["override", "contact", "entity_attack", "projectile", "suffocation", "fall", "fire",
    "fire_tick", "lava", "drowning", "block_explosion", "entity_explosion", "void", "suicide", "magic",
    "wither", "starve", "anvil", "thorns", "falling_block", "piston"]
  for i, n in names:
    if n == name:
      return EntityDamageCause(i)
  if name == "magma":
    return EntityDamageCause(0x16)
  if name == "all":
    return EntityDamageCause(0x1f)
  EntityDamageCause(-1)

proc construct(self: EntityDamageSource, name: string) {.impl: "entitydamagesource_construct".} =
  self.cause = EntityDamageSource.lookupCause(name)

proc construct(self: EntityDamageSource, cause: EntityDamageCause) {.impl: "entitydamagesource_constructV2".} =
  self.cause = cause

proc getCause(self: EntityDamageSource): EntityDamageCause {.impl: "entitydamagesource_getCause".} =
  self.cause

proc isEntitySource(self: EntityDamageSource): bool {.impl: "entitydamagesource_isEntitySource".} =
  false

proc getEntity(self: EntityDamageSource): Entity {.impl: "entitydamagesource_getEntity".} =
  nil

proc isChildEntitySource(self: EntityDamageSource): bool {.impl: "entitydamagesource_isChildEntitySource".} =
  false

proc getDamagingEntity(self: EntityDamageSource): Entity {.impl: "entitydamagesource_getDamagingEntity".} =
  nil

proc isBlockSource(self: EntityDamageSource): bool {.impl: "entitydamagesource_isBlockSource".} =
  false

proc getDeathMessage(self: EntityDamageSource, name: string, entity: Entity): tuple[message: string, params: seq[string]] {.impl: "entitydamagesource_getDeathMessage".} =
  let key =
    case int32(self.cause)
    of 4: "death.attack.inWall"
    of 5:
      if entity == nil or entity.fallDistance <= 5.0'f32: "death.attack.fall"
      else: "death.fell.accident.generic"
    of 6: "death.attack.inFire"
    of 7: "death.attack.onFire"
    of 8: "death.attack.lava"
    of 9: "death.attack.drown"
    of 10, 0xb: "death.attack.explosion"
    of 0xc: "death.attack.outOfWorld"
    of 0xe: "death.attack.magic"
    of 0xf: "death.attack.wither"
    of 0x10: "death.attack.starve"
    of 0x11: "death.attack.anvil"
    of 0x15: "death.attack.flyIntoWall"
    else: "death.attack.generic"
  (message: key, params: @[name])

proc destruct(self: EntityDamageSource) {.impl: "entitydamagesource_destruct".} =
  discard
