import api

proc construct(self: AttributeBuff, amount: float32, operand: int32, kind: AttributeBuffType) {.impl: "attributebuff_construct".} =
  self.amount = amount
  self.info.kind = kind
  self.info.source = EntityUniqueID(id: -1)
  self.valueAmplifier = nil
  self.durationAmplifier = nil
  self.scale = 1.0
  self.amplification = 0
  self.id = 0
  self.operand = operand

proc destruct(self: AttributeBuff) {.impl: "attributebuff_destruct".} =
  self.valueAmplifier = nil
  self.durationAmplifier = nil

proc getAmount(self: AttributeBuff): float32 {.impl: "attributebuff_getAmount".} =
  if self.valueAmplifier == nil:
    return self.amount
  self.valueAmplifier.getAmount(self.amplification, self.scale)

proc getType(self: AttributeBuff): AttributeBuffType {.impl: "attributebuff_getType".} =
  self.info.kind

proc getInfo(self: AttributeBuff): AttributeBuffInfo {.impl: "attributebuff_getInfo".} =
  self.info

proc setValueAmplifier(self: AttributeBuff, amplifier: Amplifier) {.impl: "attributebuff_setValueAmplifier".} =
  self.valueAmplifier = amplifier

proc setDurationAmplifier(self: AttributeBuff, amplifier: Amplifier) {.impl: "attributebuff_setDurationAmplifier".} =
  self.durationAmplifier = amplifier

proc setAmplificationAmount(self: AttributeBuff, amplification: int32, scale: float32) {.impl: "attributebuff_setAmplificationAmount".} =
  self.amplification = amplification
  self.scale = scale

proc setSource(self: AttributeBuff, source: Entity) {.impl: "attributebuff_setSource".} =
  if source != nil:
    self.info.source = source.getUniqueID()

proc getId(self: AttributeBuff): uint32 {.impl: "attributebuff_getId".} =
  self.id

proc setId(self: AttributeBuff, id: uint32) {.impl: "attributebuff_setId".} =
  self.id = id

proc getOperand(self: AttributeBuff): int32 {.impl: "attributebuff_getOperand".} =
  self.operand

proc setOperand(self: AttributeBuff, operand: int32) {.impl: "attributebuff_setOperand".} =
  self.operand = operand

proc equals(self: AttributeBuff, other: AttributeBuff): bool {.impl: "attributebuff_equals".} =
  if int32(self.info.kind) != int32(other.info.kind):
    return false
  if other.info.source.id != self.info.source.id:
    return false
  if self.isInstantaneous() != other.isInstantaneous():
    return false
  if self.id != other.id:
    return false
  self.operand == other.operand

proc buffTypeToDamageCause(T: typedesc[AttributeBuff], kind: AttributeBuffType): EntityDamageCause {.impl: "attributebuff_buffTypeToDamageCause".} =
  const causes = [16'i32, -1, -1, -1, 14, 14, 15, 14]
  let i = cast[uint32](int32(kind))
  if i < 8:
    return EntityDamageCause(causes[i])
  EntityDamageCause(-1)

proc assign(self: AttributeBuff, other: AttributeBuff): AttributeBuff {.impl: "attributebuff_assign".} =
  self.amount = other.amount
  self.info = other.info
  self.valueAmplifier = other.valueAmplifier
  self.durationAmplifier = other.durationAmplifier
  self.scale = other.scale
  self.amplification = other.amplification
  self.id = other.id
  self.operand = other.operand
  self
