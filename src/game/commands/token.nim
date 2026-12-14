import std/parseutils
import api

proc scanInt(text: string, value: var int32): int32 =
  var i = 0
  while i < text.len and text[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  if i >= text.len:
    return -1
  var negative = false
  if text[i] in {'+', '-'}:
    negative = text[i] == '-'
    inc i
  if i >= text.len or text[i] notin {'0' .. '9'}:
    return 0
  var acc = 0'i64
  while i < text.len and text[i] in {'0' .. '9'}:
    if acc <= int64(high(int32)) + 1:
      acc = acc * 10 + int64(ord(text[i]) - ord('0'))
    inc i
  if negative:
    acc = -acc
  value = int32(max(min(acc, int64(high(int32))), int64(low(int32))))
  1

proc scanFloat(text: string, value: var float32): int32 =
  var i = 0
  while i < text.len and text[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  if i >= text.len:
    return -1
  var parsed: float
  if parseFloat(text, parsed, i) == 0:
    return 0
  value = float32(parsed)
  1

proc construct(self: var Token, text: string) {.impl: "token_construct".} =
  self.text = text
  self.kind = TokenType(int32(scanInt(text, self.value) != 0))
  let lower = Util.toLower(self.text)
  if lower == "true":
    self.kind = tokBool
    self.value = (self.value and not 0xff'i32) or 1
  elif lower == "false":
    self.kind = tokBool
    self.value = self.value and not 0xff'i32
  elif self.kind == tokText:
    if self.parseRandom():
      self.kind = tokNumber
  self.isDefault = self.text.len == 0

proc parseRandom(self: var Token): bool {.impl: "token_parseRandom".} =
  let size = self.text.len
  if size == 0 or self.text[0] != '[' or self.text[size - 1] != ']':
    return false
  let colon = self.text.find(':')
  if colon == -1:
    return false
  let low = initToken(self.text.substr(1, colon - 1))
  let high = initToken(self.text.substr(colon + 1))
  if low.kind != tokNumber or high.kind != tokNumber or low.value >= high.value:
    return false
  var random {.global.}: Random
  var seeded {.global.}: bool
  if not seeded:
    random = initRandom()
    seeded = true
  let range = cast[uint32](high.value -% low.value)
  var pick = 0'u32
  if range != 0:
    pick = random.genrand_int32() mod range
  self.value = cast[int32](pick + cast[uint32](low.value))
  true

proc getValue(self: Token, default: int32): int32 {.impl: "token_getValue".} =
  if not self.isDefault or self.kind != tokNumber:
    return self.value
  default

proc compatibleWith(self: Token, kind: TokenType): bool {.impl: "token_compatibleWith".} =
  case kind
  of tokText: true
  of tokNumber: self.kind == tokNumber
  of tokBool: self.kind == tokNumber or self.kind == tokBool

proc getValueAsFloat(self: Token, default: float32): float32 {.impl: "token_getValueAsFloat".} =
  result = default
  if not self.isDefault or self.kind != tokNumber:
    var parsed = 0'f32
    if scanFloat(self.text, parsed) == 1:
      result = parsed

proc getBool(self: Token, default: bool): bool {.impl: "token_getBool".} =
  result = default
  if not self.isDefault or (self.kind != tokNumber and self.kind != tokBool):
    if self.kind == tokNumber:
      result = self.value != 0
    elif self.kind == tokBool:
      result = (self.value and 0xff) != 0

proc getText(self: Token, default: string): string {.impl: "token_getText".} =
  if self.isDefault: default else: self.text

proc tokenize(T: typedesc[Token], text: string): seq[Token] {.impl: "token_tokenize".} =
  if text.len <= 0:
    return
  var current = ""
  var state = 0
  var i = 1
  while true:
    let c = if i < text.len: text[i] else: '\0'
    if state == 2:
      if c == '"' or c == '\0':
        result.add(initToken(current))
        current.setLen(0)
        state = 0
      else:
        current.add(c)
    elif state == 1:
      if c != '\0' and c != ' ' and c != '\t':
        current.add(c)
      else:
        result.add(initToken(current))
        state = 0
        current.setLen(0)
    else:
      if c == '"':
        state = 2
      elif c != '\0' and c != '\t' and c != ' ':
        current.add(c)
        state = 1
    let more = i < text.len
    inc i
    if not more:
      break
