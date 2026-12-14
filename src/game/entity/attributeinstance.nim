import api

proc copyOf(m: AttributeModifier): AttributeModifier =
  result = AttributeModifier()
  result[] = m[]

proc copyOf(b: TemporalAttributeBuff): TemporalAttributeBuff =
  result = TemporalAttributeBuff()
  result[] = b[]

proc eraseModifier(self: AttributeInstance, i: int) =
  for j in i ..< self.modifiers.len - 1:
    discard self.modifiers[j].assign(self.modifiers[j + 1])
  self.modifiers.setLen(self.modifiers.len - 1)

proc eraseBuff(self: AttributeInstance, i: int) =
  for j in i ..< self.temporalBuffs.len - 1:
    self.temporalBuffs[j] = self.temporalBuffs[j + 1]
  self.temporalBuffs.setLen(self.temporalBuffs.len - 1)

proc construct(self: AttributeInstance, map: ptr BaseAttributeMap, attribute: ptr Attribute) {.impl: "attributeinstance_construct".} =
  self.map = map
  self.attribute = attribute
  self.delegate = nil
  self.defaultValues = [0'f32, 3.4028234663852886e38'f32, 0'f32]
  self.currentValues = [0'f32, 3.4028234663852886e38'f32, 0'f32]

proc construct(self: AttributeInstance) {.impl: "attributeinstance_constructV2".} =
  self.map = nil
  self.attribute = nil
  self.delegate = nil
  self.defaultValues = [0'f32, 0'f32, 0'f32]
  self.currentValues = [0'f32, 0'f32, 0'f32]

proc destruct(self: AttributeInstance) {.impl: "attributeinstance_destruct".} =
  discard

proc getAttribute(self: AttributeInstance): ptr Attribute {.impl: "attributeinstance_getAttribute".} =
  self.attribute

proc getModifiers(self: AttributeInstance, operation: int32): seq[AttributeModifier] {.impl: "attributeinstance_getModifiers".} =
  for m in self.modifiers:
    if m.getOperation() == operation:
      result.add copyOf(m)

proc getModifiers(self: AttributeInstance): seq[AttributeModifier] {.impl: "attributeinstance_getModifiersV2".} =
  for operation in 0'i32 .. 3'i32:
    result.add self.getModifiers(operation)

proc getModifier(self: AttributeInstance, id: MceUUID): AttributeModifier {.impl: "attributeinstance_getModifier".} =
  for m in self.modifiers:
    let mid = m.getId()
    if id.hi == mid.hi and id.lo == mid.lo:
      return copyOf(m)
  newAttributeModifier()

proc hasModifier(self: AttributeInstance, modifier: AttributeModifier): bool {.impl: "attributeinstance_hasModifier".} =
  for m in self.modifiers:
    if m.equals(modifier):
      return true
  false

proc hasModifierConst(self: AttributeInstance, modifier: AttributeModifier): bool {.impl: "attributeinstance_hasModifierConst".} =
  for m in self.modifiers:
    if m.equals(modifier):
      return true
  false

proc addModifiers(self: AttributeInstance, modifiers: ptr seq[AttributeModifier]) {.impl: "attributeinstance_addModifiers".} =
  for m in modifiers[]:
    self.addModifier(m)

proc addModifier(self: AttributeInstance, modifier: AttributeModifier) {.impl: "attributeinstance_addModifier".} =
  if not modifier.isInstantaneous():
    for m in self.modifiers:
      if m.equals(modifier):
        return
    self.modifiers.add copyOf(modifier)
  self.currentValues[2] = self.calculateValue()
  self.map[].onAttributeModified(self)

proc addModifier2(self: AttributeInstance, modifier: AttributeModifier) {.impl: "attributeinstance_addModifier2".} =
  self.addModifier(modifier)

proc calculateValue(self: AttributeInstance): float32 {.impl: "attributeinstance_calculateValue".} =
  var base = self.defaultValues
  for m in self.getModifiers(0):
    let amount = m.getAmount()
    let operand = m.getOperand()
    base[operand] = amount + base[operand]
  var res = base
  for m in self.getModifiers(1):
    let f = base[m.getOperand()]
    let amount = m.getAmount()
    let operand = m.getOperand()
    res[operand] = amount * f + res[operand]
  for m in self.getModifiers(2):
    let amount = m.getAmount()
    let operand = m.getOperand()
    res[operand] = (amount + 1.0'f32) * res[operand]
  self.currentValues[0] = res[0]
  self.currentValues[1] = res[1]
  self.sanitizeValue(res[2])

proc setDirty(self: AttributeInstance) {.impl: "attributeinstance_setDirty".} =
  self.map[].onAttributeModified(self)

proc removeModifier(self: AttributeInstance, modifier: AttributeModifier) {.impl: "attributeinstance_removeModifier".} =
  self.removeModifier2(modifier)

proc removeModifier2(self: AttributeInstance, modifier: AttributeModifier) {.impl: "attributeinstance_removeModifier2".} =
  var i = 0
  while i < self.modifiers.len:
    if self.modifiers[i].equals(modifier):
      self.eraseModifier(i)
    else:
      inc i
  let old = self.currentValues[2]
  let cur = self.calculateValue()
  self.currentValues[2] = cur
  if zfNe(cur, old) and self.delegate != nil:
    discard self.delegate.change(old, cur, initAttributeBuffInfo(AttributeBuffType(9)))
  self.map[].onAttributeModified(self)

proc getModifiers(self: AttributeInstance, name: string): seq[AttributeModifier] {.impl: "attributeinstance_getModifiersV3".} =
  for m in self.modifiers:
    if m.getName() == name:
      result.add copyOf(m)

proc removeModifiers(self: AttributeInstance, name: string) {.impl: "attributeinstance_removeModifiers".} =
  let found = self.getModifiers(name)
  if found.len != 0:
    for m in found:
      self.removeModifier2(m)
    let old = self.currentValues[2]
    let cur = self.calculateValue()
    self.currentValues[2] = cur
    if zfNe(old, cur) and self.delegate != nil:
      discard self.delegate.change(old, cur, initAttributeBuffInfo(AttributeBuffType(9)))
    self.map[].onAttributeModified(self)

proc removeModifier(self: AttributeInstance, id: MceUUID): bool {.impl: "attributeinstance_removeModifierV2".} =
  for i in 0 ..< self.modifiers.len:
    let mid = self.modifiers[i].getId()
    if id.hi == mid.hi and id.lo == mid.lo:
      self.eraseModifier(i)
      let old = self.currentValues[2]
      let cur = self.calculateValue()
      self.currentValues[2] = cur
      if zfNe(cur, old) and self.delegate != nil:
        discard self.delegate.change(old, cur, initAttributeBuffInfo(AttributeBuffType(9)))
      self.map[].onAttributeModified(self)
      return true
  false

proc removeModifiers(self: AttributeInstance) {.impl: "attributeinstance_removeModifiersV2".} =
  let found = self.getModifiers()
  if found.len != 0:
    for m in found:
      self.removeModifier2(m)
    let old = self.currentValues[2]
    let cur = self.calculateValue()
    self.currentValues[2] = cur
    if zfNe(old, cur) and self.delegate != nil:
      discard self.delegate.change(old, cur, initAttributeBuffInfo(AttributeBuffType(9)))
    self.map[].onAttributeModified(self)

proc getCurrentValue(self: AttributeInstance): float32 {.impl: "attributeinstance_getCurrentValue".} =
  self.currentValues[2]

proc recalculateModifiers(self: AttributeInstance) {.impl: "attributeinstance_recalculateModifiers".} =
  self.currentValues[2] = self.calculateValue()
  self.map[].onAttributeModified(self)

proc getAppliedModifiers(self: AttributeInstance, operation: int32): seq[AttributeModifier] {.impl: "attributeinstance_getAppliedModifiers".} =
  self.getModifiers(operation)

proc sanitizeValue(self: AttributeInstance, value: float32): float32 {.impl: "attributeinstance_sanitizeValue".} =
  var cap = self.currentValues[1]
  for m in self.getModifiers(3):
    let amount = m.getAmount()
    if not (amount >= cap):
      cap = amount
  if cap < value: cap else: maxss(value, self.currentValues[0])

proc calculateValue(self: AttributeInstance, buff: AttributeBuff): float32 {.impl: "attributeinstance_calculateValueV2".} =
  let amount =
    if self.delegate == nil: buff.getAmount()
    else: self.delegate.getBuffValue(buff)
  let operand = buff.getOperand()
  self.currentValues[operand] = self.currentValues[operand] + amount
  self.sanitizeValue(self.currentValues[2])

proc getMinValue(self: AttributeInstance): float32 {.impl: "attributeinstance_getMinValue".} =
  self.currentValues[0]

proc getDefaultValue(self: AttributeInstance, operand: int32): float32 {.impl: "attributeinstance_getDefaultValue".} =
  self.defaultValues[operand]

proc getMaxValue(self: AttributeInstance): float32 {.impl: "attributeinstance_getMaxValue".} =
  self.currentValues[1]

proc resetToMinValue(self: AttributeInstance) {.impl: "attributeinstance_resetToMinValue".} =
  self.currentValues[2] = self.currentValues[0]
  self.map[].onAttributeModified(self)

proc resetToDefaultValue(self: AttributeInstance) {.impl: "attributeinstance_resetToDefaultValue".} =
  self.currentValues[2] = self.defaultValues[2]
  self.map[].onAttributeModified(self)

proc resetToMaxValue(self: AttributeInstance) {.impl: "attributeinstance_resetToMaxValue".} =
  self.currentValues[2] = self.currentValues[1]
  self.map[].onAttributeModified(self)

proc setDefaultValue(self: AttributeInstance, value: float32, operand: int32) {.impl: "attributeinstance_setDefaultValue".} =
  if zfNe(self.defaultValues[operand], value):
    self.defaultValues[operand] = value
    self.currentValues[operand] = value
    self.map[].onAttributeModified(self)

proc setDefaultValueOnly(self: AttributeInstance, value: float32) {.impl: "attributeinstance_setDefaultValueOnly".} =
  if zfNe(self.defaultValues[2], value):
    self.defaultValues[2] = value
    self.map[].onAttributeModified(self)

proc setRange(self: AttributeInstance, minValue: float32, defaultValue: float32, maxValue: float32) {.impl: "attributeinstance_setRange".} =
  self.currentValues[0] = minValue
  self.defaultValues[0] = minValue
  self.currentValues[1] = maxValue
  self.defaultValues[1] = maxValue
  self.defaultValues[2] = defaultValue
  self.currentValues[2] = self.sanitizeValue(self.currentValues[2])
  self.map[].onAttributeModified(self)
  self.currentValues[2] = defaultValue

proc serializationSetRange(self: AttributeInstance, minValue: float32, defaultValue: float32, maxValue: float32) {.impl: "attributeinstance_serializationSetRange".} =
  self.currentValues[0] = minValue
  self.defaultValues[0] = minValue
  self.currentValues[1] = maxValue
  self.defaultValues[1] = maxValue
  self.defaultValues[2] = defaultValue
  self.currentValues[2] = self.sanitizeValue(self.currentValues[2])
  self.map[].onAttributeModified(self)

proc serializationSetValue(self: AttributeInstance, value: float32, operand: int32, maxValue: float32) {.impl: "attributeinstance_serializationSetValue".} =
  self.currentValues[operand] = minss(maxValue, value)

proc addBuff(self: AttributeInstance, buff: AttributeBuff) {.impl: "attributeinstance_addBuff".} =
  if not buff.isInstantaneous():
    self.temporalBuffs.add copyOf(TemporalAttributeBuff(buff))
  else:
    let old = self.currentValues[2]
    var cur = self.calculateValue(buff)
    self.currentValues[2] = cur
    if self.delegate != nil:
      if not self.delegate.change(old, cur, buff.getInfo()):
        self.currentValues[2] = old
        cur = old
      else:
        cur = self.currentValues[2]
    if zfNe(old, cur):
      self.map[].onAttributeModified(self)

proc addBuff2(self: AttributeInstance, buff: AttributeBuff) {.impl: "attributeinstance_addBuff2".} =
  self.addBuff(buff)

proc hasTemporalBuffs(self: AttributeInstance): bool {.impl: "attributeinstance_hasTemporalBuffs".} =
  self.temporalBuffs.len != 0

proc getBuffs(self: AttributeInstance): var seq[TemporalAttributeBuff] {.impl: "attributeinstance_getBuffs".} =
  self.temporalBuffs

proc removeBuffs(self: AttributeInstance) {.impl: "attributeinstance_removeBuffs".} =
  self.temporalBuffs.setLen(0)

proc tick(self: AttributeInstance) {.impl: "attributeinstance_tick".} =
  let old = self.currentValues[2]
  var i = 0
  while i < self.temporalBuffs.len:
    let buff = self.temporalBuffs[i]
    buff.tick()
    if not buff.shouldBuff():
      if not buff.isComplete():
        inc i
        continue
      self.eraseBuff(i)
    else:
      let count = self.temporalBuffs.len
      let saved = self.currentValues[2]
      let cur = self.calculateValue(buff)
      self.currentValues[2] = cur
      if self.delegate != nil:
        if not self.delegate.change(saved, cur, initAttributeBuffInfo(buff.getType())):
          self.currentValues[2] = saved
      if count != self.temporalBuffs.len:
        break
      inc i
  if self.delegate != nil:
    self.delegate.tick()
  if zfNe(old, self.currentValues[2]):
    self.map[].onAttributeModified(self)

proc setMaxValue(self: AttributeInstance, value: float32) {.impl: "attributeinstance_setMaxValue".} =
  self.currentValues[1] = value
  self.defaultValues[1] = value
  let cur = self.currentValues[2]
  self.currentValues[2] = if value < cur: value else: (if cur > self.currentValues[0]: cur else: self.currentValues[0])
  self.map[].onAttributeModified(self)

proc setMinValue(self: AttributeInstance, value: float32) {.impl: "attributeinstance_setMinValue".} =
  self.currentValues[0] = value
  self.defaultValues[0] = value
  let cur = self.currentValues[2]
  self.currentValues[2] = if self.currentValues[1] < cur: self.currentValues[1] else: (if value > cur: value else: cur)
  self.map[].onAttributeModified(self)

proc registerListener(self: AttributeInstance, listener: AttributeInstance) {.impl: "attributeinstance_registerListener".} =
  self.listeners.add AttributeInstanceHandle(name: listener.attribute[].getName(), map: listener.map)

proc getHandle(self: AttributeInstance): AttributeInstanceHandle {.impl: "attributeinstance_getHandle".} =
  AttributeInstanceHandle(name: self.attribute[].getName(), map: self.map)

proc notify(self: AttributeInstance, kind: int64) {.impl: "attributeinstance_notify".} =
  if self.delegate != nil:
    self.delegate.notify(kind)

proc setDelegate(self: AttributeInstance, delegate: AttributeInstanceDelegate) {.impl: "attributeinstance_setDelegate".} =
  self.delegate = delegate

proc removeBuff(self: AttributeInstance, buff: AttributeBuff) {.impl: "attributeinstance_removeBuff".} =
  if not buff.isInstantaneous():
    for i in 0 ..< self.temporalBuffs.len:
      if AttributeBuff(self.temporalBuffs[i]).equals(buff):
        self.eraseBuff(i)
        return

proc removeBuff2(self: AttributeInstance, buff: AttributeBuff) {.impl: "attributeinstance_removeBuff2".} =
  if not buff.isInstantaneous():
    for i in 0 ..< self.temporalBuffs.len:
      if AttributeBuff(self.temporalBuffs[i]).equals(buff):
        self.eraseBuff(i)
        return

proc getListeners(self: AttributeInstance): var seq[AttributeInstanceHandle] {.impl: "attributeinstance_getListeners".} =
  self.listeners

proc construct(self: AttributeInstance, other: AttributeInstance) {.impl: "attributeinstance_constructV3".} =
  self.map = other.map
  self.attribute = other.attribute
  self.modifiers = @[]
  for m in other.modifiers:
    self.modifiers.add copyOf(m)
  self.temporalBuffs = @[]
  for b in other.temporalBuffs:
    self.temporalBuffs.add copyOf(b)
  self.listeners = other.listeners
  self.delegate = other.delegate
  self.defaultValues = other.defaultValues
  self.currentValues = other.currentValues
