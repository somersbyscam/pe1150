import api

proc construct(self: var MobEffectInstance) {.impl: "mobeffectinstance_construct".} =
  self.id = 0
  self.duration = 0
  self.amplifier = 0
  self.ambient = false
  self.noCounter = false
  self.effectVisible = false

proc construct(self: var MobEffectInstance, id: int32) {.impl: "mobeffectinstance_constructV2".} =
  self.id = id
  self.duration = 0
  self.amplifier = 0
  self.ambient = false
  self.noCounter = false
  self.effectVisible = true

proc construct(self: var MobEffectInstance, id: int32, duration: int32) {.impl: "mobeffectinstance_constructV3".} =
  self.id = id
  self.duration = duration
  self.amplifier = 0
  self.ambient = false
  self.noCounter = false
  self.effectVisible = true

proc construct(self: var MobEffectInstance, id: int32, duration: int32, amplifier: int32) {.impl: "mobeffectinstance_constructV4".} =
  self.id = id
  self.duration = duration
  self.amplifier = amplifier
  self.ambient = false
  self.noCounter = false
  self.effectVisible = true

proc construct(self: var MobEffectInstance, id: int32, duration: int32, amplifier: int32, ambient: bool, effectVisible: bool) {.impl: "mobeffectinstance_constructV5".} =
  self.id = id
  self.duration = duration
  self.amplifier = amplifier
  self.ambient = ambient
  self.noCounter = false
  self.effectVisible = effectVisible

proc update(self: var MobEffectInstance, other: MobEffectInstance) {.impl: "mobeffectinstance_update".} =
  if self.amplifier < other.amplifier:
    self.amplifier = other.amplifier
    self.duration = other.duration
  elif other.amplifier == self.amplifier and self.duration < other.duration:
    self.duration = other.duration
  elif not other.ambient and self.ambient:
    self.ambient = false
  self.effectVisible = other.effectVisible

proc getId(self: MobEffectInstance): int32 {.impl: "mobeffectinstance_getId".} =
  self.id

proc getDuration(self: MobEffectInstance): int32 {.impl: "mobeffectinstance_getDuration".} =
  self.duration

proc setDuration(self: var MobEffectInstance, duration: int32) {.impl: "mobeffectinstance_setDuration".} =
  self.duration = duration

proc getAmplifier(self: MobEffectInstance): int32 {.impl: "mobeffectinstance_getAmplifier".} =
  self.amplifier

proc getSplashDuration(self: MobEffectInstance): int32 {.impl: "mobeffectinstance_getSplashDuration".} =
  ftoi(float32(self.duration) * 0.75'f32)

proc getLingerDuration(self: MobEffectInstance): int32 {.impl: "mobeffectinstance_getLingerDuration".} =
  ftoi(float64(self.duration) * 0.25)

proc getSplashEffect(self: MobEffectInstance): MobEffectInstance {.impl: "mobeffectinstance_getSplashEffect".} =
  MobEffectInstance(id: self.id, duration: ftoi(float32(self.duration) * 0.75'f32), amplifier: self.amplifier, ambient: self.ambient, noCounter: false, effectVisible: self.effectVisible)

proc isAmbient(self: MobEffectInstance): bool {.impl: "mobeffectinstance_isAmbient".} =
  self.ambient

proc isEffectVisible(self: MobEffectInstance): bool {.impl: "mobeffectinstance_isEffectVisible".} =
  self.effectVisible

proc tick(self: var MobEffectInstance, mob: Mob): bool {.impl: "mobeffectinstance_tick".} =
  if self.id != 0:
    let d = self.duration
    self.duration = d - 1
    return d > 1
  true

proc tickDownDuration(self: var MobEffectInstance) {.impl: "mobeffectinstance_tickDownDuration".} =
  dec self.duration

proc applyEffects(self: MobEffectInstance, mob: Mob) {.impl: "mobeffectinstance_applyEffects".} =
  MobEffect.mMobEffects[self.id].applyEffects(mob, self.duration, self.amplifier)

proc removeEffects(self: MobEffectInstance, mob: Mob) {.impl: "mobeffectinstance_removeEffects".} =
  MobEffect.mMobEffects[self.id].removeEffects(mob)

proc getDescriptionId(self: MobEffectInstance): string {.impl: "mobeffectinstance_getDescriptionId".} =
  MobEffect.mMobEffects[self.id].getDescriptionId()

proc getDisplayName(self: MobEffectInstance): string {.impl: "mobeffectinstance_getDisplayName".} =
  let name = I18n.get(MobEffect.mMobEffects[self.id].getDescriptionId())
  if cast[uint32](self.amplifier - 1) < 3:
    return name & " " & I18n.get("potion.potency." & $self.amplifier)
  name

proc getComponentName(self: MobEffectInstance): string {.impl: "mobeffectinstance_getComponentName".} =
  MobEffect.mMobEffects[self.id].getComponentName()

proc toString(self: MobEffectInstance): string {.impl: "mobeffectinstance_toString".} =
  var s = ""
  if self.amplifier < 1:
    s = MobEffect.mMobEffects[self.id].getDescriptionId() & ", Duration: " & $self.duration
  else:
    s = MobEffect.mMobEffects[self.id].getDescriptionId() & " x " & $(self.amplifier + 1) &
      ", Duration: " & $self.duration
  if not self.effectVisible:
    s.add ", Particles: false"
  if not MobEffect.mMobEffects[self.id].isDisabled():
    return s
  "(" & s & ")"

proc `==`(self: MobEffectInstance, other: MobEffectInstance): bool {.impl: "mobeffectinstance_operator".} =
  self.id == other.id

proc `!=`(self: MobEffectInstance, other: MobEffectInstance): bool {.impl: "mobeffectinstance_operatorV2".} =
  self.id != other.id

proc `<`(self: MobEffectInstance, other: MobEffectInstance): bool {.impl: "mobeffectinstance_operatorV3".} =
  self.id < other.id

proc save(self: MobEffectInstance): CompoundTag {.impl: "mobeffectinstance_save".} =
  result = newCompoundTag()
  result.putByte("Id", cast[uint8](self.id and 0xff))
  result.putByte("Amplifier", cast[uint8](self.amplifier and 0xff))
  result.putInt("Duration", self.duration)
  result.putBoolean("Ambient", self.ambient)
  result.putBoolean("ShowParticles", self.effectVisible)

proc load(T: typedesc[MobEffectInstance], tag: CompoundTag): MobEffectInstance {.impl: "mobeffectinstance_load".} =
  let id = tag.getByte("Id")
  if uint8(id - 1) < 0x18 and MobEffect.mMobEffects[id] != nil:
    let amplifier = tag.getByte("Amplifier")
    let duration = tag.getInt("Duration")
    let ambient = tag.getBoolean("Ambient")
    var visible = true
    if tag.contains("ShowParticles", tagByte):
      visible = tag.getBoolean("ShowParticles")
    result.id = int32(id)
    result.duration = duration
    result.amplifier = int32(amplifier)
    result.ambient = ambient
    result.noCounter = false
    result.effectVisible = visible
  else:
    result = MobEffectInstance(effectVisible: true)

proc setNoCounter(self: var MobEffectInstance, noCounter: bool) {.impl: "mobeffectinstance_setNoCounter".} =
  self.noCounter = noCounter

proc isNoCounter(self: MobEffectInstance): bool {.impl: "mobeffectinstance_isNoCounter".} =
  self.noCounter

proc getColorValue(T: typedesc[MobEffectInstance], effects: seq[MobEffectInstance]): Color {.impl: "mobeffectinstance_getColorValue".} =
  if effects.len == 0:
    return Color(r: 0.2196078598499298'f32, g: 0.364705890417099'f32, b: 0.7764706611633301'f32, a: 1.0)

  var r = 0'f32
  var g = 0'f32
  var b = 0'f32
  var a = 1'f32
  var count = 0'f32
  for e in effects:
    if e.effectVisible and MobEffect.mMobEffects[e.id] != nil:
      let c = MobEffect.mMobEffects[e.id].getColor()
      if e.amplifier < 0:
        continue
      var left = e.amplifier + 1
      if left >= 8:

        let rounds = left shr 3
        template lanes(sum: var float32, v: float32) =
          var empty = 0'f32
          var first = sum
          for _ in 0 ..< rounds:
            empty = empty + v
            first = first + v
          sum = ((empty + empty) + (empty + first)) + ((empty + empty) + (empty + empty))
        lanes(r, c.r)
        lanes(g, c.g)
        lanes(b, c.b)
        lanes(a, c.a)
        count = count + float32(rounds * 8)
        left = left and 7
      for i in 0 ..< left:
        r = r + c.r
        g = g + c.g
        b = b + c.b
        a = a + c.a
        count = count + 1.0'f32
  if zfEq(count, 0'f32):
    return Color(r: 0, g: 0, b: 0, a: 0)

  let inv = rcpss(count)
  let f = (1.0'f32 - count * inv) * inv + inv
  result.r = minss(maxss(0'f32, r * f), 1'f32)
  result.g = minss(maxss(0'f32, g * f), 1'f32)
  result.b = minss(maxss(0'f32, b * f), 1'f32)
  result.a = minss(maxss(0'f32, a * f), 1'f32)

proc areAllEffectsAmbient(T: typedesc[MobEffectInstance], effects: seq[MobEffectInstance]): bool {.impl: "mobeffectinstance_areAllEffectsAmbient".} =
  for e in effects:
    if not e.ambient:
      return false
  true
