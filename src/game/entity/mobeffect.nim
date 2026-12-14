import api

proc initEffects(T: typedesc[MobEffect]) {.impl: "mobeffect_initEffects".} =
  template reg(slot: untyped, e: MobEffect) =
    let eff = e
    MobEffect.mEffectsByName[eff.resourceName] = eff
    MobEffect.mMobEffects[eff.id] = eff
    slot = eff
  reg MobEffect.MOVEMENT_SPEED, newMobEffect(1, "speed", "potion.moveSpeed", false, 0x7cafc6, 0)
  MobEffect.MOVEMENT_SPEED.addAttributeModifier(SharedAttributes.MOVEMENT_SPEED, SharedModifiers.MOVEMENT_SPEED)
  reg MobEffect.MOVEMENT_SLOWDOWN, newMobEffect(2, "slowness", "potion.moveSlowdown", true, 0x5a6c81, 1)
  MobEffect.MOVEMENT_SLOWDOWN.addAttributeModifier(SharedAttributes.MOVEMENT_SPEED, SharedModifiers.MOVEMENT_SLOWDOWN)
  reg MobEffect.DIG_SPEED, newMobEffect(3, "haste", "potion.digSpeed", false, 0xd9c043, 2)
  MobEffect.DIG_SPEED.durationModifier = 1.5
  reg MobEffect.DIG_SLOWDOWN, newMobEffect(4, "mining_fatigue", "potion.digSlowDown", true, 0x4a4217, 3)
  reg MobEffect.DAMAGE_BOOST, newAttackDamageMobEffect(5, "strength", "potion.damageBoost", false, 0x932423, 4)
  MobEffect.DAMAGE_BOOST.addAttributeModifier(SharedAttributes.ATTACK_DAMAGE, SharedModifiers.DAMAGE_BOOST)
  block:
    let e = InstantaneousMobEffect()
    construct(MobEffect(e), 6, "instant_health", "potion.heal", false, 0xf82423, -1)
    reg MobEffect.HEAL, e
  MobEffect.HEAL.addAttributeBuff(SharedAttributes.HEALTH, SharedBuffs.HEAL)
  MobEffect.HEAL.valueAmplifier = SharedAmplifiers.HEAL
  block:
    let e = InstantaneousMobEffect()
    construct(MobEffect(e), 7, "instant_damage", "potion.harm", true, 0x430a09, -1)
    reg MobEffect.HARM, e
  MobEffect.HARM.addAttributeBuff(SharedAttributes.HEALTH, SharedBuffs.HARM)
  MobEffect.HARM.valueAmplifier = SharedAmplifiers.HARM
  reg MobEffect.JUMP, newMobEffect(8, "jump_boost", "potion.jump", false, 0x22ff4c, 10)
  reg MobEffect.CONFUSION, newMobEffect(9, "nausea", "potion.confusion", true, 0x551d4a, 11)
  MobEffect.CONFUSION.durationModifier = 0.25
  reg MobEffect.REGENERATION, newMobEffect(10, "regeneration", "potion.regeneration", false, 0xcd5cab, 7)
  MobEffect.REGENERATION.durationModifier = 0.25
  MobEffect.REGENERATION.addAttributeBuff(SharedAttributes.HEALTH, SharedBuffs.REGENERATION)
  MobEffect.REGENERATION.durationAmplifier = SharedAmplifiers.REGENERATION
  reg MobEffect.DAMAGE_RESISTANCE, newMobEffect(11, "resistance", "potion.resistance", false, 0x99453a, 14)
  reg MobEffect.FIRE_RESISTANCE, newMobEffect(12, "fire_resistance", "potion.fireResistance", false, 0xe49a3a, 15)
  reg MobEffect.WATER_BREATHING, newMobEffect(13, "water_breathing", "potion.waterBreathing", false, 0x2e5299, 16)
  reg MobEffect.INVISIBILITY, newMobEffect(14, "invisibility", "potion.invisibility", false, 0x7f8392, 8)
  reg MobEffect.BLINDNESS, newMobEffect(15, "blindness", "potion.blindness", true, 0x1f1f23, 13)
  MobEffect.BLINDNESS.durationModifier = 0.25
  reg MobEffect.NIGHT_VISION, newMobEffect(16, "night_vision", "potion.nightVision", false, 0x1f1fa1, 12)
  reg MobEffect.HUNGER, newMobEffect(17, "hunger", "potion.hunger", true, 0x587653, 9)
  MobEffect.HUNGER.addAttributeBuff(Player.EXHAUSTION, SharedBuffs.FOOD_POSIONING)
  MobEffect.HUNGER.durationAmplifier = SharedAmplifiers.HUNGER_DURATION
  MobEffect.HUNGER.valueAmplifier = SharedAmplifiers.HUNGER_VALUE
  reg MobEffect.WEAKNESS, newAttackDamageMobEffect(18, "weakness", "potion.weakness", true, 0x484d48, 5)
  MobEffect.WEAKNESS.addAttributeModifier(SharedAttributes.ATTACK_DAMAGE, SharedModifiers.WEAKNESS)
  reg MobEffect.POISON, newMobEffect(19, "poison", "potion.poison", true, 0x4e9331, 6)
  MobEffect.POISON.addAttributeBuff(SharedAttributes.HEALTH, SharedBuffs.POISON)
  MobEffect.POISON.durationModifier = 0.25
  MobEffect.POISON.durationAmplifier = SharedAmplifiers.POISON
  reg MobEffect.WITHER, newMobEffect(20, "wither", "potion.wither", true, 0x352a27, 17)
  MobEffect.WITHER.durationModifier = 0.25
  MobEffect.WITHER.addAttributeBuff(SharedAttributes.HEALTH, SharedBuffs.WITHER)
  MobEffect.WITHER.durationAmplifier = SharedAmplifiers.WITHER
  reg MobEffect.HEALTH_BOOST, newMobEffect(21, "health_boost", "potion.healthBoost", false, 0xf87d23, 18)
  MobEffect.HEALTH_BOOST.addAttributeModifier(SharedAttributes.HEALTH, SharedModifiers.HEALTH_BOOST)
  reg MobEffect.ABSORPTION, newAbsorptionMobEffect(22, "absorption", "potion.absorption", false, 0x2552a5, 18)
  MobEffect.ABSORPTION.addAttributeBuff(SharedAttributes.ABSORPTION, SharedBuffs.ABSORPTION)
  MobEffect.ABSORPTION.valueAmplifier = SharedAmplifiers.ABSORPTION
  block:
    let e = InstantaneousMobEffect()
    construct(MobEffect(e), 23, "saturation", "potion.saturation", false, 0xf82423, -1)
    reg MobEffect.SATURATION, e
  MobEffect.SATURATION.addAttributeBuff(Player.HUNGER, SharedBuffs.SATURATION)
  MobEffect.SATURATION.valueAmplifier = SharedAmplifiers.SATURATION
  reg MobEffect.LEVITATION, newMobEffect(24, "levitation", "potion.levitation", true, 0xceffff, 19)

proc attrPtr(attribute: Attribute): ptr Attribute =
  let coll = AttributeCollection.instance()
  if AttributeCollection.hasAttribute(attribute.name):
    return coll[].getAttribute(attribute.name)
  result = create(Attribute)
  result[] = attribute
  coll[].addAttribute(attribute.name, result)

proc addAttributeModifier(self: MobEffect, attribute: Attribute, modifier: AttributeModifier) {.impl: "mobeffect_addAttributeModifier".} =
  self.attributeModifiers.add (attribute: attrPtr(attribute), modifier: modifier)

proc addAttributeBuff(self: MobEffect, attribute: Attribute, buff: AttributeBuff) {.impl: "mobeffect_addAttributeBuff".} =
  self.attributeBuffs.add (attribute: attrPtr(attribute), buff: buff)

proc setValueAmplifier(self: MobEffect, amplifier: Amplifier) {.impl: "mobeffect_setValueAmplifier".} =
  self.valueAmplifier = amplifier

proc setDurationAmplifier(self: MobEffect, amplifier: Amplifier) {.impl: "mobeffect_setDurationAmplifier".} =
  self.durationAmplifier = amplifier

proc teardownEffects(T: typedesc[MobEffect]) {.impl: "mobeffect_teardownEffects".} =
  for i in 0 ..< 25:
    MobEffect.mMobEffects[i] = nil

proc getByName(T: typedesc[MobEffect], name: string): MobEffect {.impl: "mobeffect_getByName".} =
  MobEffect.mEffectsByName.getOrDefault(name, nil)

proc getById(T: typedesc[MobEffect], id: int32): MobEffect {.impl: "mobeffect_getById".} =
  if cast[uint32](id) < 0x19:
    for e in MobEffect.mEffectsByName.values:
      if e != nil and e.id == id:
        return e
  nil

proc getId(self: MobEffect): int32 {.impl: "mobeffect_getId".} =
  self.id

proc getComponentName(self: MobEffect): string {.impl: "mobeffect_getComponentName".} =
  self.componentName

proc construct(self: MobEffect, id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32) {.impl: "mobeffect_construct".} =
  self.id = id
  self.harmful = harmful
  self.descriptionId = descriptionId
  self.icon = icon
  self.disabled = false
  self.resourceName = resourceName
  self.componentName = "minecraft:effect." & resourceName
  self.durationModifier = if harmful: 0.5 else: 1.0
  let c = cast[uint32](color)
  self.color.r = float32((c shr 16) and 0xff) * 0.003921569'f32
  self.color.g = float32((c shr 8) and 0xff) * 0.003921569'f32
  self.color.b = float32(c and 0xff) * 0.003921569'f32
  self.color.a = 1.0
  self.valueAmplifier = nil
  self.durationAmplifier = nil

proc getResourceName(self: MobEffect): string {.impl: "mobeffect_getResourceName".} =
  self.resourceName

proc applyEffects(self: MobEffect, mob: Mob, duration: int32, amplifier: int32) {.impl: "mobeffect_applyEffects".} =
  if mob.deathTime < 1:
    for pair in self.attributeBuffs:
      let instance = mob.getMutableAttribute(pair.attribute[])
      if instance != nil:
        if not pair.buff.isInstantaneous():
          instance.addBuff(self.createTemporalBuff(pair.buff, duration, amplifier))
        else:
          instance.addBuff(self.createInstantBuff(pair.buff, amplifier, 1.0))
    for pair in self.attributeModifiers:
      let instance = mob.getMutableAttribute(pair.attribute[])
      if instance != nil:
        instance.addModifier(self.createAttributeModifer(pair.modifier, amplifier))

proc createInstantBuff(self: MobEffect, buff: AttributeBuff, amplifier: int32, scale: float32): AttributeBuff {.impl: "mobeffect_createInstantBuff".} =
  let b = newInstantaneousAttributeBuff(buff.getAmount(), buff.getType())
  b.setValueAmplifier(self.valueAmplifier)
  b.setAmplificationAmount(amplifier, scale)
  b

proc createTemporalBuff(self: MobEffect, buff: AttributeBuff, duration: int32, amplifier: int32): AttributeBuff {.impl: "mobeffect_createTemporalBuff".} =
  let src = TemporalAttributeBuff(buff)
  let b = newTemporalAttributeBuff(src.getBaseAmount(), duration, src.getType(), src.isSerializable(), "")
  b.setOperand(buff.getOperand())
  AttributeBuff(b).setValueAmplifier(self.valueAmplifier)
  TemporalAttributeBuff_setDurationAmplifier(b, self.durationAmplifier)
  b.setId(buff.getId())
  b.setAmplificationAmount(amplifier, 1.0)
  b

proc createAttributeModifer(self: MobEffect, modifier: AttributeModifier, amplifier: int32): AttributeModifier {.impl: "mobeffect_createAttributeModifer".} =
  newAttributeModifier(modifier.getId(), modifier.getName(), self.getAttributeModifierValue(amplifier, modifier),
    modifier.getOperation(), modifier.getOperand(), false)

proc removeEffects(self: MobEffect, mob: Mob) {.impl: "mobeffect_removeEffects".} =
  for pair in self.attributeBuffs:
    let instance = mob.getMutableAttribute(pair.attribute[])
    if instance != nil:
      instance.removeBuff(pair.buff)
  for pair in self.attributeModifiers:
    let instance = mob.getMutableAttribute(pair.attribute[])
    if instance != nil:
      instance.removeModifier(pair.modifier)

proc applyInstantaneousEffect(self: MobEffect, source: Entity, owner: Entity, target: Mob, amplifier: int32, scale: float32) {.impl: "mobeffect_applyInstantaneousEffect".} =
  if target.deathTime > 0:
    return
  var check = false
  if source == nil or source.getEntityTypeId() != 0x13f:
    if owner != nil:
      let t = owner.getEntityTypeId()
      check = target != nil and t == 0x13f
  else:
    check = target != nil
  if check and target.getEntityTypeId() == 0x13f:
    if not target.getLevel().getGameRules().getBool("pvp"):
      return
  for pair in self.attributeBuffs:
    let instance = target.getMutableAttribute(pair.attribute[])
    if instance != nil:
      let buff = self.createInstantBuff(pair.buff, amplifier, scale)
      if target.getHealth() > 0 and target.isInvertedHealAndHarm():

        if int32(buff.getType()) == 3:
          buff.setId(4)
        elif int32(buff.getType()) == 2:
          buff.setId(7)
      buff.setSource(owner)
      instance.addBuff(buff)

proc isInstantaneous(self: MobEffect): bool {.impl: "mobeffect_isInstantaneous".} =
  false

proc getDescriptionId(self: MobEffect): string {.impl: "mobeffect_getDescriptionId".} =
  self.descriptionId

proc hasIcon(self: MobEffect): bool {.impl: "mobeffect_hasIcon".} =
  self.icon >= 0

proc getIcon(self: MobEffect): int32 {.impl: "mobeffect_getIcon".} =
  self.icon

proc isHarmful(self: MobEffect): bool {.impl: "mobeffect_isHarmful".} =
  self.harmful

proc getDurationModifier(self: MobEffect): float32 {.impl: "mobeffect_getDurationModifier".} =
  self.durationModifier

proc isDisabled(self: MobEffect): bool {.impl: "mobeffect_isDisabled".} =
  self.disabled

proc getColor(self: MobEffect): Color {.impl: "mobeffect_getColor".} =
  self.color

proc formatDuration(T: typedesc[MobEffect], effect: ptr MobEffectInstance): string {.impl: "mobeffect_formatDuration".} =
  if not effect[].isNoCounter() and effect[].getDuration() < 120000:
    return Util.formatTickDuration(effect[].getDuration())
  "**:**"

proc clearAttributeBuffs(self: MobEffect) {.impl: "mobeffect_clearAttributeBuffs".} =
  self.attributeBuffs.setLen(0)

proc clearAttributeModifiers(self: MobEffect) {.impl: "mobeffect_clearAttributeModifiers".} =
  self.attributeModifiers.setLen(0)

proc getAttributeModifierValue(self: MobEffect, amplifier: int32, modifier: AttributeModifier): float32 {.impl: "mobeffect_getAttributeModifierValue".} =
  float32(amplifier + 1) * modifier.getAmount()

proc viewAttributeModifiers(self: MobEffect): var seq[tuple[attribute: ptr Attribute, modifier: AttributeModifier]] {.impl: "mobeffect_viewAttributeModifiers".} =
  self.attributeModifiers

proc destruct(self: MobEffect) {.impl: "mobeffect_destruct".} =
  discard
