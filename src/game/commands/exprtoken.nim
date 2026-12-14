import api
import game/commands/commandstypes
import game/components/componentstypes

proc construct(self: ExprToken, value: int32) {.impl: "exprtoken_construct".} =
  self.value = toJson(value)
  self.expression = @[]
  self.unk1c = true
  self.operatorType = 0
  self.literalType = 2
  self.tokenType = 1

proc construct(self: ExprToken, expression: UiExpression) {.impl: "exprtoken_constructV2".} =
  self.value = jsonNull()
  self.expression = expression.tokens
  self.unk1c = expression.isStaticFlag
  self.operatorType = 0
  self.literalType = 0
  self.tokenType = 4

proc construct(self: ExprToken, value: float32) {.impl: "exprtoken_constructV3".} =
  self.value = toJson(value)
  self.expression = @[]
  self.unk1c = true
  self.operatorType = 0
  self.literalType = 3
  self.tokenType = 1

proc construct(self: ExprToken, value: bool) {.impl: "exprtoken_constructV4".} =
  self.value = toJson(value)
  self.expression = @[]
  self.unk1c = true
  self.operatorType = 0
  self.literalType = 1
  self.tokenType = 1

proc construct(self: ExprToken, text: string) {.impl: "exprtoken_constructV5".} =
  self.value = jsonNull()
  self.expression = @[]
  self.unk1c = true
  self.operatorType = 0
  self.literalType = 0
  self.tokenType = 0
  if text.len != 0:
    self.parseToken(text)

proc parseToken(self: ExprToken, text: string) {.impl: "exprtoken_parseToken".} =
  if text == "and":
    self.tokenType = 3
    self.operatorType = 1
    return
  if text == "or":
    self.tokenType = 3
    self.operatorType = 2
    return
  if text == "not":
    self.tokenType = 3
    self.operatorType = 10
    return
  let first = text[0]
  if first == '"' or first == '\'':
    if text.len > 1 and first == text[text.len - 1]:
      self.tokenType = 1
      self.literalType = 4
      self.value = toJson(text[1 ..< text.len - 1])
      return
  elif first == '#':
    self.tokenType = 5
    self.value = toJson(text)
    return
  var flag = false
  var number = 0'i32
  var real = 0'f32
  if Util.toBool(text, flag) != 0:
    self.tokenType = 1
    self.literalType = 1
    self.value = toJson(flag)
  elif Util.toInt(text, number) == 0:
    self.tokenType = 1
    self.literalType = 2
    self.value = toJson(number)
  elif Util.toFloat(text, real) == 0:
    self.tokenType = 1
    self.literalType = 3
    self.value = toJson(float64(real))
  else:
    case first
    of '*': self.operatorType = 8
    of '+': self.operatorType = 6
    of '-': self.operatorType = 7
    of '/': self.operatorType = 9
    of '<': self.operatorType = 4
    of '=': self.operatorType = 5
    of '>': self.operatorType = 3
    else:
      if self.operatorType == 0:
        self.tokenType = 1
        self.literalType = 4
        self.value = toJson(text)
        return
    self.tokenType = 3

proc construct(self: ExprToken, value: JsonValue) {.impl: "exprtoken_constructV6".} =
  self.value = value
  self.expression = @[]
  self.unk1c = true
  self.tokenType = 1
  self.literalType = 5
  self.operatorType = 0

proc replaceWith(self: ExprToken, value: string) {.impl: "exprtoken_replaceWith".} =
  self.value = toJson(value)
  self.tokenType = 1
  self.literalType = 4
  self.operatorType = 0

proc replaceWith(self: ExprToken, expression: UiExpression) {.impl: "exprtoken_replaceWithV2".} =
  self.value = jsonNull()
  self.expression = expression.tokens
  self.unk1c = expression.isStaticFlag
  self.tokenType = 4
  self.literalType = 0
  self.operatorType = 0

proc replaceWith(self: ExprToken, value: float32) {.impl: "exprtoken_replaceWithV3".} =
  self.value = toJson(value)
  self.tokenType = 1
  self.literalType = 3
  self.operatorType = 0

proc replaceWith(self: ExprToken, value: int32) {.impl: "exprtoken_replaceWithV4".} =
  self.value = toJson(value)
  self.tokenType = 1
  self.literalType = 2
  self.operatorType = 0

proc replaceWith(self: ExprToken, value: bool) {.impl: "exprtoken_replaceWithV5".} =
  self.value = toJson(value)
  self.tokenType = 1
  self.literalType = 1
  self.operatorType = 0

proc isValid(self: ExprToken): bool {.impl: "exprtoken_isValid".} =
  self.tokenType != 0

proc isVariable(self: ExprToken): bool {.impl: "exprtoken_isVariable".} =
  self.tokenType == 2

proc isOperator(self: ExprToken): bool {.impl: "exprtoken_isOperator".} =
  self.tokenType == 3

proc isUnaryOperator(self: ExprToken): bool {.impl: "exprtoken_isUnaryOperator".} =
  let k = cast[uint32](self.operatorType - 6)
  if k < 5:
    return ((0x13'u32 shr k) and 1) != 0
  false

proc toType(self: ExprToken): int32 {.impl: "exprtoken_toType".} =
  self.operatorType

proc literalType(self: ExprToken): int32 {.impl: "exprtoken_literalType".} =
  self.literalType

proc asBool(self: ExprToken): bool {.impl: "exprtoken_asBool".} =
  self.value.asBool(false)

proc asInt(self: ExprToken): int32 {.impl: "exprtoken_asInt".} =
  self.value.asInt(0)

proc asFloat(self: ExprToken): float32 {.impl: "exprtoken_asFloat".} =
  self.value.asFloat(0)

proc asString(self: ExprToken): string {.impl: "exprtoken_asString".} =
  self.value.asString("")

proc asValue(self: ExprToken): JsonValue {.impl: "exprtoken_asValue".} =
  self.value

proc parseOperator(self: ExprToken, text: string) {.impl: "exprtoken_parseOperator".} =
  case text[0]
  of '*': self.operatorType = 8
  of '+': self.operatorType = 6
  of '-': self.operatorType = 7
  of '/': self.operatorType = 9
  of '<': self.operatorType = 4
  of '=': self.operatorType = 5
  of '>': self.operatorType = 3
  else: discard

proc assign(self: ExprToken, other: ExprToken): ExprToken {.impl: "exprtoken_assign".} =
  self.value = other.value
  self.expression = move(other.expression)
  self.unk1c = other.unk1c
  self.tokenType = other.tokenType
  self.operatorType = other.operatorType
  self.literalType = other.literalType
  self
