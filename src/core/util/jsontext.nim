import api
import game/components/componentstypes
from std/strutils import find

{.push raises: [].}

type
  JsonStyledWriter = object

    childValues: seq[string]
    document: string
    indentString: string
    rightMargin: int
    indentSize: int
    indentation: string
    addChildValues: bool
    stream: bool

type Big = seq[uint32]

func bigTrim(a: var Big) =
  while a.len > 0 and a[^1] == 0:
    a.setLen(a.len - 1)

func bigMulAdd(a: var Big, m, c: uint32, base: uint64) =
  var carry = uint64(c)
  for i in 0 ..< a.len:
    let t = uint64(a[i]) * uint64(m) + carry
    a[i] = uint32(t mod base)
    carry = t div base
  while carry != 0:
    a.add uint32(carry mod base)
    carry = carry div base

func bigMulAdd2(a: var Big, m, c: uint32) =
  var carry = uint64(c)
  for i in 0 ..< a.len:
    let t = uint64(a[i]) * uint64(m) + carry
    a[i] = uint32(t and 0xffffffff'u64)
    carry = t shr 32
  if carry != 0:
    a.add uint32(carry)

func bigBits(a: Big): int =
  if a.len == 0:
    return 0
  var top = a[^1]
  result = (a.len - 1) * 32
  while top != 0:
    inc result
    top = top shr 1

func bigShl(a: var Big, n: int) =
  if a.len == 0 or n == 0:
    return
  let words = n div 32
  let bits = n mod 32
  if bits != 0:
    var carry = 0'u32
    for i in 0 ..< a.len:
      let t = a[i]
      a[i] = (t shl bits) or carry
      carry = t shr (32 - bits)
    if carry != 0:
      a.add carry
  if words != 0:
    let old = a.len
    a.setLen(old + words)
    for i in countdown(old - 1, 0):
      a[i + words] = a[i]
    for i in 0 ..< words:
      a[i] = 0

func bigCmp(a, b: Big): int =
  if a.len != b.len:
    return (if a.len < b.len: -1 else: 1)
  for i in countdown(a.len - 1, 0):
    if a[i] != b[i]:
      return (if a[i] < b[i]: -1 else: 1)
  0

func bigSub(a: var Big, b: Big) =
  var borrow = 0'u64
  for i in 0 ..< a.len:
    let x = uint64(a[i])
    let y = (if i < b.len: uint64(b[i]) else: 0'u64) + borrow
    if x >= y:
      a[i] = uint32(x - y)
      borrow = 0
    else:
      a[i] = uint32(x + 0x100000000'u64 - y)
      borrow = 1
  bigTrim(a)

func bigPow10(a: var Big, n: int) =
  var left = n
  while left >= 9:
    bigMulAdd2(a, 1000000000'u32, 0)
    left -= 9
  var m = 1'u32
  for _ in 0 ..< left:
    m *= 10
  if m != 1:
    bigMulAdd2(a, m, 0)

func scanFloatPrefix(s: string): int =
  var signOk, noDigits, pointOk, expOk = true
  var n = 0
  while n < s.len and n < 512:
    let c = s[n]
    if c in {'0' .. '9'}:
      signOk = false
      noDigits = false
    elif c in {'+', '-'}:
      if not signOk: break
      signOk = false
    elif c == '.':
      if not pointOk: break
      signOk = false
      pointOk = false
    elif c in {'e', 'E'}:
      if noDigits or not expOk: break
      expOk = false
      pointOk = false
      signOk = true
      noDigits = true
    else:
      break
    inc n
  if noDigits:
    if expOk:
      return -1
    dec n
    if s[n] notin {'e', 'E'}:
      dec n
  n

func strtodDecimal(s: string, len: int): float64 =
  var i = 0
  var negative = false
  if i < len and s[i] in {'+', '-'}:
    negative = s[i] == '-'
    inc i
  var digits = ""
  var exp10 = 0
  var seenPoint = false
  while i < len:
    let c = s[i]
    if c == '.':
      seenPoint = true
    elif c in {'0' .. '9'}:
      if digits.len != 0 or c != '0':
        digits.add c
      if seenPoint:
        dec exp10
    else:
      break
    inc i
  if i < len and s[i] in {'e', 'E'}:
    inc i
    var expNegative = false
    if i < len and s[i] in {'+', '-'}:
      expNegative = s[i] == '-'
      inc i
    var e = 0
    while i < len and s[i] in {'0' .. '9'}:
      if e < 100000:
        e = e * 10 + (ord(s[i]) - ord('0'))
      inc i
    exp10 += (if expNegative: -e else: e)
  while digits.len > 0 and digits[^1] == '0':
    digits.setLen(digits.len - 1)
    inc exp10
  var bits = 0'u64
  block convert:
    if digits.len == 0:
      break convert
    if digits.len + exp10 > 309:
      bits = 0x7ff0000000000000'u64
      break convert
    if digits.len + exp10 < -323:
      break convert
    if digits.len <= 15 and exp10 >= -22 and exp10 <= 22:

      var m = 0'u64
      for c in digits:
        m = m * 10 + uint64(ord(c) - ord('0'))
      var p = 1.0
      for _ in 0 ..< abs(exp10):
        p *= 10.0
      let v = if exp10 < 0: float64(m) / p else: float64(m) * p
      bits = cast[uint64](v)
      break convert
    var num: Big
    for c in digits:
      bigMulAdd2(num, 10, uint32(ord(c) - ord('0')))
    var den: Big = @[1'u32]
    if exp10 >= 0:
      bigPow10(num, exp10)
    else:
      bigPow10(den, -exp10)

    var scale = 63 - (bigBits(num) - bigBits(den))
    if scale >= 0:
      bigShl(num, scale)
    else:
      bigShl(den, -scale)
    bigShl(den, 63)
    if bigCmp(num, den) < 0:
      bigShl(num, 1)
      inc scale
    var q = 0'u64
    for _ in 0 ..< 64:
      q = q shl 1
      if bigCmp(num, den) >= 0:
        bigSub(num, den)
        q = q or 1
      bigShl(num, 1)
    let sticky = num.len != 0
    var e2 = 63 - scale
    var drop = 11
    if e2 < -1022:
      drop += -1022 - e2
    var mant: uint64
    if drop > 64:
      mant = 0
    elif drop == 64:
      mant = if q > 0x8000000000000000'u64 or sticky: 1 else: 0
    else:
      mant = q shr drop
      let rest = q and ((1'u64 shl drop) - 1)
      let half = 1'u64 shl (drop - 1)
      if rest > half or (rest == half and (sticky or (mant and 1) == 1)):
        inc mant
    if e2 < -1022:
      bits = mant
    else:
      if mant == 0x20000000000000'u64:
        mant = mant shr 1
        inc e2
      if e2 > 1023:
        bits = 0x7ff0000000000000'u64
      else:
        bits = (uint64(e2 + 1023) shl 52) or (mant and 0xfffffffffffff'u64)
  if negative:
    bits = bits or 0x8000000000000000'u64
  cast[float64](bits)

func formatG16(value: float64): string =
  let bits = cast[uint64](value)
  let negative = (bits shr 63) != 0
  let expField = int((bits shr 52) and 0x7ff)
  let frac = bits and 0xfffffffffffff'u64
  if expField == 0x7ff:
    if frac != 0:
      return "nan"
    return (if negative: "-inf" else: "inf")
  if negative:
    result.add '-'
  var digits = ""
  var sci = 0
  if expField == 0 and frac == 0:
    digits = "0"
  else:
    let m = if expField == 0: frac else: frac or 0x10000000000000'u64
    let e = (if expField == 0: 1 else: expField) - 1075
    var n: Big = @[uint32(m mod 1000000000), uint32((m div 1000000000) mod 1000000000),
        uint32(m div 1000000000000000000'u64)]
    bigTrim(n)
    var scaled = 0
    if e >= 0:
      var left = e
      while left > 0:
        let k = min(left, 29)
        bigMulAdd(n, 1'u32 shl k, 0, 1000000000)
        left -= k
    else:
      var left = -e
      scaled = left
      while left > 0:
        let k = min(left, 13)
        var p = 1'u32
        for _ in 0 ..< k:
          p *= 5
        bigMulAdd(n, p, 0, 1000000000)
        left -= k
    for i in countdown(n.len - 1, 0):
      var part = $n[i]
      if i != n.len - 1:
        while part.len < 9:
          part = "0" & part
      digits.add part
    sci = digits.len - 1 - scaled
  if digits.len > 16:
    var up = digits[16] > '5'
    if digits[16] == '5':
      up = (ord(digits[15]) and 1) == 1
      for i in 17 ..< digits.len:
        if digits[i] != '0':
          up = true
          break
    digits.setLen(16)
    if up:
      var i = 15
      while i >= 0 and digits[i] == '9':
        digits[i] = '0'
        dec i
      if i >= 0:
        digits[i] = chr(ord(digits[i]) + 1)
      else:
        digits = "1000000000000000"
        inc sci
  while digits.len < 16:
    digits.add '0'
  if sci < -4 or sci >= 16:
    result.add digits[0]
    result.add '.'
    result.add digits[1 .. 15]
    result.add 'e'
    result.add (if sci < 0: '-' else: '+')
    let a = abs(sci)
    if a < 10:
      result.add '0'
    result.add $a
  elif sci >= 0:
    result.add digits[0 .. sci]
    result.add '.'
    result.add digits[sci + 1 .. 15]
  else:
    result.add "0."
    for _ in 0 ..< -sci - 1:
      result.add '0'
    result.add digits

func valueToString*(value: uint64): string =
  var v = value
  while true:
    result.insert($char(ord('0') + int(v mod 10)), 0)
    v = v div 10
    if v == 0:
      break

func valueToString*(value: int64): string =
  if value < 0:
    "-" & valueToString(0'u64 - cast[uint64](value))
  else:
    valueToString(cast[uint64](value))

func valueToString*(value: int32): string = valueToString(int64(value))
func valueToString*(value: uint32): string = valueToString(uint64(value))

func valueToString*(value: float64): string =
  result = formatG16(value)
  var ch = result.len - 1
  if result[ch] != '0':
    return
  while ch > 0 and result[ch] == '0':
    dec ch
  let lastNonzero = ch
  while ch >= 0:
    if result[ch] in {'0' .. '9'}:
      dec ch
    elif result[ch] == '.':
      result.setLen(lastNonzero + 2)
      return
    else:
      return

func valueToString*(value: bool): string =
  if value: "true" else: "false"

func valueToQuotedString*(value: string): string =
  let s = jsonCStr(value)
  var plain = true
  for c in s:
    if c in {'"', '\\', '\b', '\f', '\n', '\r', '\t'} or (c >= '\x01' and c <= '\x1f'):
      plain = false
      break
  if plain:
    return "\"" & s & "\""
  const hex = "0123456789ABCDEF"
  result = "\""
  for c in s:
    case c
    of '"': result.add "\\\""
    of '\\': result.add "\\\\"
    of '\b': result.add "\\b"
    of '\f': result.add "\\f"
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    else:
      if c >= '\x01' and c <= '\x1f':
        result.add "\\u00"
        result.add hex[ord(c) shr 4]
        result.add hex[ord(c) and 15]
      else:
        result.add c
  result.add "\""

func jsonFeaturesAll*(): JsonFeatures =
  JsonFeatures(allowComments: true, strictRoot: false)

func jsonFeaturesStrictMode*(): JsonFeatures =
  JsonFeatures(allowComments: false, strictRoot: true)

func initJsonReader*(features = JsonFeatures(allowComments: true, strictRoot: false)): JsonReader =
  JsonReader(features: features, lastValueEnd: -1)

func peekChar(r: JsonReader, i: int): char {.inline.} =
  if i < r.document.len: r.document[i] else: '\0'

template currentValue(r: untyped): untyped = r.nodes[^1].value[]

proc addError(r: var JsonReader, message: string, token: JsonToken, extra = -1): bool =
  r.errors.add JsonErrorInfo(token: token, message: message, extra: extra)
  false

proc skipSpaces(r: var JsonReader) =
  while r.current != r.stop and r.document[r.current] in {' ', '\t', '\r', '\n'}:
    inc r.current

proc getNextChar(r: var JsonReader): char =
  if r.current == r.stop:
    return '\0'
  result = r.document[r.current]
  inc r.current

proc match(r: var JsonReader, pattern: string): bool =
  if r.stop - r.current < pattern.len:
    return false
  for i in countdown(pattern.len - 1, 0):
    if r.document[r.current + i] != pattern[i]:
      return false
  r.current += pattern.len
  true

proc readString(r: var JsonReader): bool =
  var c = '\0'
  while r.current != r.stop:
    c = r.getNextChar()
    if c == '\\':
      discard r.getNextChar()
    elif c == '"':
      break
  c == '"'

proc readNumber(r: var JsonReader) =
  while r.current != r.stop:
    let c = r.document[r.current]
    if not (c in {'0' .. '9'} or c in {'.', 'e', 'E', '+', '-'}):
      break
    inc r.current

proc readCStyleComment(r: var JsonReader): bool =
  while r.current != r.stop:
    let c = r.getNextChar()
    if c == '*' and r.peekChar(r.current) == '/':
      break
  r.getNextChar() == '/'

proc readCppStyleComment(r: var JsonReader): bool =
  while r.current != r.stop:
    let c = r.getNextChar()
    if c == '\r' or c == '\n':
      break
  true

func containsNewLine(r: JsonReader, first, last: int): bool =
  for i in first ..< last:
    if r.document[i] == '\n' or r.document[i] == '\r':
      return true
  false

proc lastValue(r: var JsonReader): ptr JsonValue =
  if r.lastDepth == 0:
    return r.nodes[0].value
  let parent = r.nodes[r.lastDepth - 1].value
  if r.lastNode.isIndex:
    addr parent[].elems[r.lastNode.index]
  else:
    addr mget(parent[], r.lastNode.key)

proc addComment(r: var JsonReader, first, last: int, placement: JsonCommentPlacement) =
  if placement == jcAfterOnSameLine:
    setComment(r.lastValue[], r.document[first ..< last], placement)
  else:
    if r.commentsBefore.len != 0:
      r.commentsBefore.add "\n"
    r.commentsBefore.add r.document[first ..< last]

proc readComment(r: var JsonReader): bool =
  let commentBegin = r.current - 1
  let c = r.getNextChar()
  var successful = false
  if c == '*':
    successful = r.readCStyleComment()
  elif c == '/':
    successful = r.readCppStyleComment()
  if not successful:
    return false
  if r.collectComments:
    var placement = jcBefore
    if r.lastValueEnd >= 0 and not r.containsNewLine(r.lastValueEnd, commentBegin):
      if c != '*' or not r.containsNewLine(commentBegin, r.current):
        placement = jcAfterOnSameLine
    r.addComment(commentBegin, r.current, placement)
  true

proc readToken(r: var JsonReader, token: var JsonToken): bool =
  r.skipSpaces()
  token.start = r.current
  let c = r.getNextChar()
  var ok = true
  case c
  of '{': token.kind = tokenObjectBegin
  of '}': token.kind = tokenObjectEnd
  of '[': token.kind = tokenArrayBegin
  of ']': token.kind = tokenArrayEnd
  of '"':
    token.kind = tokenString
    ok = r.readString()
  of '/':
    token.kind = tokenComment
    ok = r.readComment()
  of '0' .. '9', '-':
    token.kind = tokenNumber
    r.readNumber()
  of 't':
    token.kind = tokenTrue
    ok = r.match("rue")
  of 'f':
    token.kind = tokenFalse
    ok = r.match("alse")
  of 'n':
    token.kind = tokenNull
    ok = r.match("ull")
  of ',': token.kind = tokenArraySeparator
  of ':': token.kind = tokenMemberSeparator
  of '\0': token.kind = tokenEndOfStream
  else: ok = false
  if not ok:
    token.kind = tokenError
  token.stop = r.current
  true

proc skipCommentTokens(r: var JsonReader, token: var JsonToken) =
  if r.features.allowComments:
    while true:
      discard r.readToken(token)
      if token.kind != tokenComment:
        break
  else:
    discard r.readToken(token)

proc recoverFromError(r: var JsonReader, skipUntilToken: JsonTokenType): bool =
  let errorCount = r.errors.len
  var skip: JsonToken
  while true:
    if not r.readToken(skip):
      r.errors.setLen(errorCount)
    if skip.kind == skipUntilToken or skip.kind == tokenEndOfStream:
      break
  r.errors.setLen(errorCount)
  false

proc addErrorAndRecover(r: var JsonReader, message: string, token: JsonToken,
    skipUntilToken: JsonTokenType): bool =

  discard r.addError(message, token)
  r.recoverFromError(skipUntilToken)

proc decodeUnicodeEscapeSequence(r: var JsonReader, token: JsonToken, current: var int, stop: int,
    unicode: var uint32): bool =

  if stop - current < 4:
    return r.addError("Bad unicode escape sequence in string: four digits expected.", token, current)
  unicode = 0
  for _ in 0 ..< 4:
    let c = r.document[current]
    inc current
    unicode = unicode * 16
    if c >= '0' and c <= '9':
      unicode += uint32(ord(c) - ord('0'))
    elif c >= 'a' and c <= 'f':
      unicode += uint32(ord(c) - ord('a') + 10)
    elif c >= 'A' and c <= 'F':
      unicode += uint32(ord(c) - ord('A') + 10)
    else:
      return r.addError("Bad unicode escape sequence in string: hexadecimal digit expected.", token, current)
  true

proc decodeUnicodeCodePoint(r: var JsonReader, token: JsonToken, current: var int, stop: int,
    unicode: var uint32): bool =

  if not r.decodeUnicodeEscapeSequence(token, current, stop, unicode):
    return false
  if unicode >= 0xd800 and unicode <= 0xdbff:
    if stop - current < 6:
      return r.addError("additional six characters expected to parse unicode surrogate pair.", token, current)
    var surrogatePair: uint32
    inc current
    var isEscape = r.document[current - 1] == '\\'
    if isEscape:
      inc current
      isEscape = r.document[current - 1] == 'u'
    if isEscape:
      if r.decodeUnicodeEscapeSequence(token, current, stop, surrogatePair):
        unicode = 0x10000'u32 + ((unicode and 0x3ff) shl 10) + (surrogatePair and 0x3ff)
      else:
        return false
    else:
      return r.addError("expecting another \\u token to begin the second half of a unicode surrogate pair",
          token, current)
  true

func codePointToUtf8(cp: uint32): string =
  if cp <= 0x7f:
    result.add char(cp)
  elif cp <= 0x7ff:
    result.add char(0xc0 or (0x1f and (cp shr 6)))
    result.add char(0x80 or (0x3f and cp))
  elif cp <= 0xffff:
    result.add char(0xe0 or (0xf and (cp shr 12)))
    result.add char(0x80 or (0x3f and (cp shr 6)))
    result.add char(0x80 or (0x3f and cp))
  elif cp <= 0x10ffff:
    result.add char(0xf0 or (0x7 and (cp shr 18)))
    result.add char(0x80 or (0x3f and (cp shr 12)))
    result.add char(0x80 or (0x3f and (cp shr 6)))
    result.add char(0x80 or (0x3f and cp))

proc decodeString(r: var JsonReader, token: JsonToken, decoded: var string): bool =
  var current = token.start + 1
  let stop = token.stop - 1
  while current != stop:
    let c = r.document[current]
    inc current
    if c == '"':
      break
    elif c == '\\':
      if current == stop:
        return r.addError("Empty escape sequence in string", token, current)
      let escape = r.document[current]
      inc current
      case escape
      of '"': decoded.add '"'
      of '/': decoded.add '/'
      of '\\': decoded.add '\\'
      of 'b': decoded.add '\b'
      of 'f': decoded.add '\f'
      of 'n': decoded.add '\n'
      of 'r': decoded.add '\r'
      of 't': decoded.add '\t'
      of 'u':
        var unicode: uint32
        if not r.decodeUnicodeCodePoint(token, current, stop, unicode):
          return false
        decoded.add codePointToUtf8(unicode)
      else:
        return r.addError("Bad escape sequence in string", token, current)
    else:
      decoded.add c
  true

proc decodeString(r: var JsonReader, token: JsonToken): bool =
  var decoded = ""
  if not r.decodeString(token, decoded):
    return false
  assign(r.currentValue, toJson(decoded))
  true

proc decodeDouble(r: var JsonReader, token: JsonToken): bool =
  let text = r.document[token.start ..< token.stop]
  let taken = scanFloatPrefix(text)
  if taken < 0:
    return r.addError("'" & text & "' is not a number.", token)
  assign(r.currentValue, toJson(strtodDecimal(text, taken)))
  true

proc decodeNumber(r: var JsonReader, token: JsonToken): bool =
  var isDouble = false
  for inspect in token.start ..< token.stop:
    let c = r.document[inspect]
    isDouble = isDouble or c in {'.', 'e', 'E', '+'} or (c == '-' and inspect != token.start)
  if isDouble:
    return r.decodeDouble(token)
  var current = token.start
  let isNegative = r.peekChar(current) == '-'
  if isNegative:
    inc current
  let maxIntegerValue = if isNegative: 0x8000000000000000'u64 else: 0xffffffffffffffff'u64
  let threshold = maxIntegerValue div 10
  let lastDigitThreshold = uint32(maxIntegerValue mod 10)
  var value = 0'u64
  while current < token.stop:
    let c = r.document[current]
    inc current
    if c < '0' or c > '9':
      return r.addError("'" & r.document[token.start ..< token.stop] & "' is not a number.", token)
    let digit = uint32(ord(c) - ord('0'))
    if value >= threshold:

      if current != token.stop or digit > lastDigitThreshold:
        return r.decodeDouble(token)
    value = value * 10 + uint64(digit)
  if isNegative:
    assign(r.currentValue, toJson(cast[int64](0'u64 - value)))
  elif value <= 0x7fffffff'u64:
    assign(r.currentValue, toJson(cast[int64](value)))
  else:
    assign(r.currentValue, toJson(value))
  true

proc readValue(r: var JsonReader): bool

proc readObject(r: var JsonReader, tokenStart: JsonToken): bool =
  var tokenName: JsonToken
  var name = ""
  assign(r.currentValue, newJsonObject())
  while r.readToken(tokenName):
    var initialTokenOk = true
    while tokenName.kind == tokenComment and initialTokenOk:
      initialTokenOk = r.readToken(tokenName)
    if not initialTokenOk:
      break
    if tokenName.kind == tokenObjectEnd and name.len == 0:
      return true
    if tokenName.kind != tokenString:
      break
    name = ""
    if not r.decodeString(tokenName, name):
      return r.recoverFromError(tokenObjectEnd)
    var colon: JsonToken
    if not r.readToken(colon) or colon.kind != tokenMemberSeparator:
      return r.addErrorAndRecover("Missing ':' after object member name", colon, tokenObjectEnd)
    let key = jsonCStr(name)
    r.nodes.add JsonReaderNode(value: addr mget(r.currentValue, key), key: key)
    let ok = r.readValue()
    r.nodes.setLen(r.nodes.len - 1)
    if not ok:
      return r.recoverFromError(tokenObjectEnd)
    var comma: JsonToken
    if not r.readToken(comma) or comma.kind notin {tokenObjectEnd, tokenArraySeparator, tokenComment}:
      return r.addErrorAndRecover("Missing ',' or '}' in object declaration", comma, tokenObjectEnd)
    var finalizeTokenOk = true
    while comma.kind == tokenComment and finalizeTokenOk:
      finalizeTokenOk = r.readToken(comma)
    if comma.kind == tokenObjectEnd:
      return true
  r.addErrorAndRecover("Missing '}' or object member name", tokenName, tokenObjectEnd)

proc readArray(r: var JsonReader, tokenStart: JsonToken): bool =
  assign(r.currentValue, newJsonArray())
  r.skipSpaces()
  if r.peekChar(r.current) == ']':
    var endArray: JsonToken
    discard r.readToken(endArray)
    return true
  var index = 0
  while true:
    r.nodes.add JsonReaderNode(value: addr mget(r.currentValue, index), isIndex: true, index: index)
    inc index
    var ok = r.readValue()
    r.nodes.setLen(r.nodes.len - 1)
    if not ok:
      return r.recoverFromError(tokenArrayEnd)
    var token: JsonToken
    ok = r.readToken(token)
    while token.kind == tokenComment and ok:
      ok = r.readToken(token)
    let badTokenType = token.kind != tokenArraySeparator and token.kind != tokenArrayEnd
    if not ok or badTokenType:
      return r.addErrorAndRecover("Missing ',' or ']' in array declaration", token, tokenArrayEnd)
    if token.kind == tokenArrayEnd:
      break
  true

proc readValue(r: var JsonReader): bool =
  var token: JsonToken
  r.skipCommentTokens(token)
  # deeper documents overflow the stack
  if r.nodes.len > 1000:
    return r.addError("Exceeded stackLimit in readValue().", token)
  var successful = true
  if r.collectComments and r.commentsBefore.len != 0:
    setComment(r.currentValue, r.commentsBefore, jcBefore)
    r.commentsBefore = ""
  case token.kind
  of tokenObjectBegin: successful = r.readObject(token)
  of tokenArrayBegin: successful = r.readArray(token)
  of tokenNumber: successful = r.decodeNumber(token)
  of tokenString: successful = r.decodeString(token)
  of tokenTrue: assign(r.currentValue, toJson(true))
  of tokenFalse: assign(r.currentValue, toJson(false))
  of tokenNull: assign(r.currentValue, jsonNull())
  else:
    return r.addError("Syntax error: value, object or array expected.", token)
  if r.collectComments:
    r.lastValueEnd = r.current
    r.lastDepth = r.nodes.len - 1
    r.lastNode = r.nodes[^1]
  successful

proc parse*(r: var JsonReader, document: string, root: var JsonValue, collectComments = true): bool =
  r.document = document
  r.stop = document.len
  r.collectComments = r.features.allowComments and collectComments
  r.current = 0
  r.lastValueEnd = -1
  r.lastDepth = 0
  r.lastNode = JsonReaderNode()
  r.commentsBefore = ""
  r.errors.setLen(0)
  r.nodes.setLen(0)
  r.nodes.add JsonReaderNode(value: addr root)
  let successful = r.readValue()
  var token: JsonToken
  r.skipCommentTokens(token)
  if r.collectComments and r.commentsBefore.len != 0:
    setComment(root, r.commentsBefore, jcAfter)
  r.nodes.setLen(0)
  if r.features.strictRoot:
    if not root.isArray and not root.isObject:
      token.kind = tokenError
      token.start = 0
      token.stop = r.stop
      discard r.addError("A valid JSON document must be either an array or an object value.", token)
      return false
  successful

func getLocationLineAndColumn(r: JsonReader, location: int): string =
  var current = 0
  var lastLineStart = current
  var line = 0
  while current < location and current != r.stop:
    let c = r.document[current]
    inc current
    if c == '\r':
      if r.peekChar(current) == '\n':
        inc current
      lastLineStart = current
      inc line
    elif c == '\n':
      lastLineStart = current
      inc line
  "Line " & $(line + 1) & ", Column " & $(location - lastLineStart + 1)

func getFormattedErrorMessages*(r: JsonReader): string =
  for error in r.errors:
    result.add "* " & r.getLocationLineAndColumn(error.token.start) & "\n"
    result.add "  " & error.message & "\n"
    if error.extra >= 0:
      result.add "See " & r.getLocationLineAndColumn(error.extra) & " for detail.\n"

func getFormatedErrorMessages*(r: JsonReader): string = r.getFormattedErrorMessages()

proc jsonParse*(document: string, root: var JsonValue, collectComments = true): bool =
  var r = initJsonReader()
  r.parse(document, root, collectComments)

proc jsonParse*(document: string, root: var JsonValue, errors: var string, collectComments = true): bool =
  var r = initJsonReader()
  result = r.parse(document, root, collectComments)
  errors = r.getFormattedErrorMessages()

proc fastWriteValue(document: var string, value: JsonValue, yaml: bool) =
  case value.kind
  of jvNull: document.add "null"
  of jvInt: document.add valueToString(value.asLargestInt)
  of jvUInt: document.add valueToString(value.asLargestUInt)
  of jvReal: document.add valueToString(value.asDouble)
  of jvString: document.add valueToQuotedString(value.asCString)
  of jvBool: document.add valueToString(value.asBool)
  of jvArray:
    document.add "["
    for index in 0 ..< int(value.size):
      if index > 0:
        document.add ","
      fastWriteValue(document, value[index], yaml)
    document.add "]"
  of jvObject:
    document.add "{"
    for i in 0 ..< value.keys.len:
      if i != 0:
        document.add ","
      document.add valueToQuotedString(value.keys[i])
      document.add (if yaml: ": " else: ":")
      fastWriteValue(document, value.vals[i], yaml)
    document.add "}"

proc jsonWriteFast*(root: JsonValue, yamlCompatibility = false): string =
  fastWriteValue(result, root, yamlCompatibility)
  result.add "\n"

proc normalizeEOL(text: string): string =
  var i = 0
  while i < text.len:
    let c = text[i]
    inc i
    if c == '\r':
      if i < text.len and text[i] == '\n':
        inc i
      result.add '\n'
    else:
      result.add c

proc writeCommentBeforeValue(w: var JsonStyledWriter, root: JsonValue) =
  if not root.hasComment(jcBefore):
    return
  w.document.add normalizeEOL(root.getComment(jcBefore))
  w.document.add "\n"

proc writeCommentAfterValueOnSameLine(w: var JsonStyledWriter, root: JsonValue) =
  if root.hasComment(jcAfterOnSameLine):
    w.document.add " " & normalizeEOL(root.getComment(jcAfterOnSameLine))
  if root.hasComment(jcAfter):
    w.document.add "\n"
    w.document.add normalizeEOL(root.getComment(jcAfter))
    w.document.add "\n"

proc pushValue(w: var JsonStyledWriter, value: string) =
  if w.addChildValues:
    w.childValues.add value
  else:
    w.document.add value

proc writeIndent(w: var JsonStyledWriter) =
  if w.stream:
    w.document.add '\n'
    w.document.add w.indentString
    return
  if w.document.len != 0:
    let last = w.document[^1]
    if last == ' ':
      return
    if last != '\n':
      w.document.add '\n'
  w.document.add w.indentString

proc writeWithIndent(w: var JsonStyledWriter, value: string) =
  w.writeIndent()
  w.document.add value

proc indent(w: var JsonStyledWriter) =
  if w.stream:
    w.indentString.add w.indentation
  else:
    for _ in 0 ..< w.indentSize:
      w.indentString.add ' '

proc unindent(w: var JsonStyledWriter) =
  w.indentString.setLen(w.indentString.len - (if w.stream: w.indentation.len else: w.indentSize))

proc writeValue(w: var JsonStyledWriter, value: JsonValue)

proc isMultineArray(w: var JsonStyledWriter, value: JsonValue): bool =
  let size = int(value.size)
  var isMultiLine = size * 3 >= w.rightMargin
  w.childValues.setLen(0)
  var index = 0
  while index < size and not isMultiLine:
    isMultiLine = isMultiLine or ((value[index].isArray or value[index].isObject) and value[index].size > 0)
    inc index
  if not isMultiLine:
    w.addChildValues = true
    var lineLength = 4 + (size - 1) * 2
    for index in 0 ..< size:
      w.writeValue(value[index])
      lineLength += w.childValues[index].len
    w.addChildValues = false
    isMultiLine = isMultiLine or lineLength >= w.rightMargin
  isMultiLine

proc writeArrayValue(w: var JsonStyledWriter, value: JsonValue) =
  let size = int(value.size)
  if size == 0:
    w.pushValue("[]")
  else:
    let isArrayMultiLine = w.isMultineArray(value)
    if isArrayMultiLine:
      w.writeWithIndent("[")
      w.indent()
      let hasChildValue = w.childValues.len != 0
      var index = 0
      while true:
        w.writeCommentBeforeValue(value[index])
        if hasChildValue:
          w.writeWithIndent(w.childValues[index])
        else:
          w.writeIndent()
          w.writeValue(value[index])
        inc index
        if index == size:
          w.writeCommentAfterValueOnSameLine(value[index - 1])
          break
        w.document.add ","
        w.writeCommentAfterValueOnSameLine(value[index - 1])
      w.unindent()
      w.writeWithIndent("]")
    else:
      w.document.add "[ "
      for index in 0 ..< size:
        if index > 0:
          w.document.add ", "
        w.document.add w.childValues[index]
      w.document.add " ]"

proc writeValue(w: var JsonStyledWriter, value: JsonValue) =
  case value.kind
  of jvNull: w.pushValue("null")
  of jvInt: w.pushValue(valueToString(value.asLargestInt))
  of jvUInt: w.pushValue(valueToString(value.asLargestUInt))
  of jvReal: w.pushValue(valueToString(value.asDouble))
  of jvString: w.pushValue(valueToQuotedString(value.asCString))
  of jvBool: w.pushValue(valueToString(value.asBool))
  of jvArray: w.writeArrayValue(value)
  of jvObject:
    if value.keys.len == 0:
      w.pushValue("{}")
    else:
      w.writeWithIndent("{")
      w.indent()
      var i = 0
      while true:
        w.writeCommentBeforeValue(value.vals[i])
        w.writeWithIndent(valueToQuotedString(value.keys[i]))
        w.document.add " : "
        w.writeValue(value.vals[i])
        inc i
        if i == value.keys.len:
          w.writeCommentAfterValueOnSameLine(value.vals[i - 1])
          break
        w.document.add ","
        w.writeCommentAfterValueOnSameLine(value.vals[i - 1])
      w.unindent()
      w.writeWithIndent("}")

proc jsonWriteStyled*(root: JsonValue): string =
  var w = JsonStyledWriter(rightMargin: 74, indentSize: 3)
  w.writeCommentBeforeValue(root)
  w.writeValue(root)
  w.writeCommentAfterValueOnSameLine(root)
  w.document.add "\n"
  w.document

proc toStyledString*(value: JsonValue): string = jsonWriteStyled(value)

proc jsonWriteStyledStream*(root: JsonValue, indentation = "\t"): string =
  var w = JsonStyledWriter(rightMargin: 74, indentation: indentation, stream: true)
  w.writeCommentBeforeValue(root)
  w.writeValue(root)
  w.writeCommentAfterValueOnSameLine(root)
  w.document.add "\n"
  w.document

func jsonStreamDocument*(stream: string): string =
  let cut = stream.find('\xff')
  if cut < 0: stream else: stream[0 ..< cut]

{.pop.}
