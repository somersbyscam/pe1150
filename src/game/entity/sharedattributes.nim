import api

staticinit 853:

  template reg(a: var Attribute) =
    let name = a.name
    construct(a, name, a.redefinitionMode, a.syncable)
  reg SharedAttributes.HEALTH
  reg SharedAttributes.FOLLOW_RANGE
  reg SharedAttributes.KNOCKBACK_RESISTANCE
  reg SharedAttributes.MOVEMENT_SPEED
  reg SharedAttributes.ATTACK_DAMAGE
  reg SharedAttributes.ABSORPTION
  reg SharedAttributes.LUCK
  reg SharedAttributes.FALL_DAMAGE
  reg SharedAttributes.JUMP_STRENGTH

proc saveAttributes(T: typedesc[SharedAttributes], map: ptr BaseAttributeMap): ListTag {.impl: "sharedattributes_saveAttributes".} =
  result = newListTag()
  for instance in map[].instances.values:
    result.add SharedAttributes.saveAttribute(instance)

proc saveAttribute(T: typedesc[SharedAttributes], instance: AttributeInstance): CompoundTag {.impl: "sharedattributes_saveAttribute".} =
  result = newCompoundTag()
  result.putString("Name", instance.getAttribute()[].getName())
  result.putFloat("Base", instance.getDefaultValue(2))
  result.putFloat("Current", instance.getCurrentValue())
  result.putFloat("Max", instance.getMaxValue())
  let modifiers = instance.getModifiers()
  if modifiers.len != 0:
    let list = newListTag()
    for m in modifiers:
      if m.isSerializable():
        list.add SharedAttributes.saveAttributeModifier(m)
    result.put("Modifiers", list)
  if instance.hasTemporalBuffs():
    let list = newListTag()
    for b in instance.getBuffs():
      if b.isSerializable():
        list.add SharedAttributes.saveAttributeBuff(b)
    result.put("TemporalBuffs", list)

proc saveAttributeModifier(T: typedesc[SharedAttributes], modifier: AttributeModifier): CompoundTag {.impl: "sharedattributes_saveAttributeModifier".} =
  result = newCompoundTag()
  result.putString("Name", modifier.getName())
  result.putFloat("Amount", modifier.getAmount())
  result.putInt("Operation", modifier.getOperation())
  result.putInt("Operand", modifier.getOperand())
  let id = modifier.getId()
  result.putInt64("UUIDMost", cast[int64](id.hi))
  result.putInt64("UUIDLeast", cast[int64](id.lo))

proc saveAttributeBuff(T: typedesc[SharedAttributes], buff: TemporalAttributeBuff): CompoundTag {.impl: "sharedattributes_saveAttributeBuff".} =
  result = newCompoundTag()
  result.putFloat("Amount", buff.getBaseAmount())
  result.putInt("Duration", buff.getDuration())
  result.putInt("LifeTime", buff.getLifeTimer())
  result.putInt("Type", int32(buff.getType()))

proc loadAttributes(T: typedesc[SharedAttributes], map: ptr BaseAttributeMap, list: ListTag) {.impl: "sharedattributes_loadAttributes".} =
  var i = 0'u32
  while int32(i) < list.size():
    let tag = list.getCompound(i)
    var name = tag.getString("Name")
    name = SharedAttributes.legacyGetName(name)
    var instance = SharedAttributes.legacyGetInstance(map, name)
    if instance == nil:
      let attribute = Attribute.getByName(name)
      discard map[].registerAttribute(attribute[])
      instance = SharedAttributes.legacyGetInstance(map, name)
    if instance != nil:
      SharedAttributes.loadAttribute(instance, tag)
    inc i

proc legacyGetName(T: typedesc[SharedAttributes], name: string): string {.impl: "sharedattributes_legacyGetName".} =
  case name
  of "generic.absorption": "minecraft:absorption"
  of "generic.attackDamage": "minecraft:attack_damage"
  of "generic.followRange": "minecraft:follow_range"
  of "generic.health": "minecraft:health"
  of "generic.knockbackResistance": "minecraft:knockback_resistance"
  of "generic.movementSpeed": "minecraft:movement"
  of "horse.jumpStrength": "minecraft:horse.jump_strength"
  of "player.exhaustion": "minecraft:player.exhaustion"
  of "player.experience": "minecraft:player.experience"
  of "player.hunger": "minecraft:player.hunger"
  of "player.level": "minecraft:player.level"
  of "player.saturation": "minecraft:player.saturation"
  of "zombie.spawnReinforcements": "minecraft:zombie.spawn_reinforcements"
  else: name

proc legacyGetInstance(T: typedesc[SharedAttributes], map: ptr BaseAttributeMap, name: string): AttributeInstance {.impl: "sharedattributes_legacyGetInstance".} =
  map[].getMutableInstance(SharedAttributes.legacyGetName(name))

proc loadAttribute(T: typedesc[SharedAttributes], instance: AttributeInstance, tag: CompoundTag) {.impl: "sharedattributes_loadAttribute".} =
  instance.setDefaultValue(tag.getFloat("Base"), 2)
  if tag.contains("Current"):
    instance.serializationSetValue(tag.getFloat("Current"), 2, instance.getMaxValue())
  if tag.contains("Max"):
    instance.serializationSetValue(tag.getFloat("Max"), 1, instance.getMaxValue())
  if tag.contains("Modifiers", tagList):
    let list = tag.getList("Modifiers")
    var i = 0'u32
    while int32(i) < list.size():
      let modifier = SharedAttributes.loadAttributeModifier(list.getCompound(i))
      if modifier != nil:
        if instance.hasModifier(modifier):
          instance.removeModifier(modifier)
        instance.addModifier2(modifier)
      inc i
  if tag.contains("TemporalBuffs", tagList):
    let list = tag.getList("TemporalBuffs")
    var i = 0'u32
    while int32(i) < list.size():
      instance.addBuff(SharedAttributes.loadAttributeBuff(list.getCompound(i)))
      inc i

proc loadAttributeModifier(T: typedesc[SharedAttributes], tag: CompoundTag): AttributeModifier {.impl: "sharedattributes_loadAttributeModifier".} =
  let most = tag.getInt64("UUIDMost")
  let least = tag.getInt64("UUIDLeast")
  let name = tag.getString("Name")
  let amount = tag.getFloat("Amount")
  let operation = tag.getInt("Operation")
  var operand = 2'i32
  if tag.contains("Operand"):
    operand = tag.getInt("Operand")
  newAttributeModifier(MceUUID(hi: cast[uint64](most), lo: cast[uint64](least)), name, amount, operation, operand, true)

proc loadAttributeBuff(T: typedesc[SharedAttributes], tag: CompoundTag): TemporalAttributeBuff {.impl: "sharedattributes_loadAttributeBuff".} =
  let amount = tag.getFloat("Amount")
  let duration = tag.getInt("Duration")
  let kind = tag.getInt("Type")
  result = newTemporalAttributeBuff(amount, duration, AttributeBuffType(kind), true, "")
  result.serializationSetLifeTime(tag.getInt("LifeTime"))
