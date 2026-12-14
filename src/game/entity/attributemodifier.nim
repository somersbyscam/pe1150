import api

proc construct(self: AttributeModifier, id: MceUUID, name: string, amount: float32, operation: int32, operand: int32, serialize: bool) {.impl: "attributemodifier_construct".} =
  self.amount = amount
  self.operation = operation
  self.operand = operand
  self.name = name
  self.id = id
  self.serialize = serialize

proc construct(self: AttributeModifier) {.impl: "attributemodifier_constructV2".} =
  self.amount = 0
  self.operation = 4
  self.operand = 3
  self.name = "Invalid"
  self.id = AttributeModifier.mInvalidUUID
  self.serialize = false

proc destruct(self: AttributeModifier) {.impl: "attributemodifier_destruct".} =
  discard

proc getId(self: AttributeModifier): MceUUID {.impl: "attributemodifier_getId".} =
  self.id

proc getName(self: AttributeModifier): string {.impl: "attributemodifier_getName".} =
  self.name

proc getOperation(self: AttributeModifier): int32 {.impl: "attributemodifier_getOperation".} =
  self.operation

proc getOperand(self: AttributeModifier): int32 {.impl: "attributemodifier_getOperand".} =
  self.operand

proc getAmount(self: AttributeModifier): float32 {.impl: "attributemodifier_getAmount".} =
  self.amount

proc isInstantaneous(self: AttributeModifier): bool {.impl: "attributemodifier_isInstantaneous".} =
  false

proc isSerializable(self: AttributeModifier): bool {.impl: "attributemodifier_isSerializable".} =
  self.serialize

proc setSerialize(self: AttributeModifier, serialize: bool) {.impl: "attributemodifier_setSerialize".} =
  self.serialize = serialize

proc same(a, b: AttributeModifier): bool =
  a.id.hi == b.id.hi and a.id.lo == b.id.lo and a.name == b.name and
    a.operand == b.operand and a.operation == b.operation

proc assign(self: AttributeModifier, other: AttributeModifier): AttributeModifier {.impl: "attributemodifier_assign".} =
  if same(self, other):
    return self
  self.id = other.id
  self.name = other.name
  self.amount = other.amount
  self.operation = other.operation
  self.operand = other.operand
  self.serialize = other.serialize
  self

proc equals(self: AttributeModifier, other: AttributeModifier): bool {.impl: "attributemodifier_equals".} =
  same(self, other)

proc notEquals(self: AttributeModifier, other: AttributeModifier): bool {.impl: "attributemodifier_notEquals".} =
  not same(self, other)
