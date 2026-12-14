import std/[strutils, parseutils]

const
  utf8InvalidError* = -3'i32

func utf8Class(b: byte): int32 =
  if b < 0x80: 1
  elif b < 0xc0: 0
  elif b < 0xe0: 2
  elif b < 0xf0: 3
  elif b < 0xf8: 4
  else: 0

func utf8Iterate*(s: string, pos: int, dst: var int32): int32 =
  dst = -1
  let remaining = s.len - pos
  if remaining <= 0:
    return 0
  let b0 = uint32(byte(s[pos]))
  let cls = utf8Class(byte(b0))
  if cls == 0 or cls > int32(remaining):
    return utf8InvalidError
  if b0 >= 0xc0 and b0 < 0xf8:
    for i in 1 ..< int(cls):
      if (byte(s[pos + i]) and 0xc0'u8) != 0x80'u8:
        return utf8InvalidError
  var uc: int32 = -1
  case cls
  of 1:
    uc = int32(b0)
  of 2:
    let v = int32((b0 and 0x1f'u32) shl 6) or int32(uint32(byte(s[pos + 1])) and 0x3f'u32)
    uc = if v >= 0x80: v else: -1
  of 3:
    let v = int32((b0 and 0xf'u32) shl 12) or int32((uint32(byte(s[pos + 1])) and 0x3f'u32) shl 6) or
      int32(uint32(byte(s[pos + 2])) and 0x3f'u32)
    uc = v
    if v - 0xfdd0'i32 >= 0 and v - 0xfdd0'i32 < 0x20: uc = -1
    if (v and 0xf800'i32) == 0xd800'i32: uc = -1
    if v < 0x800: uc = -1
  else:
    let v = int32((b0 and 7'u32) shl 18) or int32((uint32(byte(s[pos + 1])) and 0x3f'u32) shl 12) or
      int32((uint32(byte(s[pos + 2])) and 0x3f'u32) shl 6) or int32(uint32(byte(s[pos + 3])) and 0x3f'u32)
    uc = if v >= 0x10000 and v <= 0x10ffff: v else: -1
  if uc < 0:
    return utf8InvalidError
  if (uc and 0xfffe) > 0xfffd:
    return utf8InvalidError
  dst = uc
  cls

func utf8Encode*(c: int32): string =
  if c < 0:
    return ""
  if c <= 0x7f:
    return $char(c)
  if c <= 0x7ff:
    return $char(0xc0 + (c shr 6)) & $char(0x80 or (c and 0x3f))
  if c == 0xfffe:
    return $char(0xfe)
  if c == 0xffff:
    return $char(0xff)
  if c <= 0xffff:
    return $char(0xe0 + (c shr 12)) & $char(0x80 or ((c shr 6) and 0x3f)) & $char(0x80 or (c and 0x3f))
  if c <= 0x10ffff:
    return $char(0xf0 + (c shr 18)) & $char(0x80 or ((c shr 12) and 0x3f)) &
      $char(0x80 or ((c shr 6) and 0x3f)) & $char(0x80 or (c and 0x3f))
  ""

func exactDigits(v: float64, exp10: var int): string =
  const base = 1000000000'u64
  let bits = cast[uint64](v)
  var m = bits and 0xfffffffffffff'u64
  var e = int((bits shr 52) and 0x7ff'u64)
  if e == 0:
    e = -1074
  else:
    m = m or (1'u64 shl 52)
    e = e - 1075
  var limbs = @[uint32(m mod base), uint32(m div base)]
  let factor = if e >= 0: 2'u64 else: 5'u64
  for step in 0 ..< abs(e):
    var carry = 0'u64
    for i in 0 ..< limbs.len:
      let t = uint64(limbs[i]) * factor + carry
      limbs[i] = uint32(t mod base)
      carry = t div base
    if carry != 0:
      limbs.add uint32(carry)
  var top = limbs.len - 1
  while top > 0 and limbs[top] == 0:
    dec top
  result = $limbs[top]
  for i in countdown(top - 1, 0):
    let part = $limbs[i]
    for pad in part.len ..< 9:
      result.add '0'
    result.add part
  exp10 = result.len - (if e < 0: -e else: 0)

func formatG*(v: float64, precision = 6): string =
  if v != v:
    return "nan"
  if (cast[uint64](v) shr 63) != 0:
    result.add '-'
  let a = abs(v)
  if a > 1.7976931348623157e308:
    result.add "inf"
    return
  if a == 0.0:
    result.add '0'
    return
  let p = max(precision, 1)
  var exp10 = 0
  var d = exactDigits(a, exp10)
  if d.len > p:

    var up = d[p] > '5'
    if d[p] == '5':
      up = ((ord(d[p - 1]) - ord('0')) and 1) == 1
      for i in p + 1 ..< d.len:
        if d[i] != '0':
          up = true
          break
    d.setLen(p)
    if up:
      var i = p - 1
      while i >= 0 and d[i] == '9':
        d[i] = '0'
        dec i
      if i >= 0:
        d[i] = chr(ord(d[i]) + 1)
      else:
        d[0] = '1'
        inc exp10
  var n = d.len
  while n > 1 and d[n - 1] == '0':
    dec n
  d.setLen(n)
  let x = exp10 - 1
  if x < -4 or x >= p:
    result.add d[0]
    if d.len > 1:
      result.add '.'
      result.add d[1 .. ^1]
    result.add 'e'
    result.add (if x < 0: '-' else: '+')
    if abs(x) < 10:
      result.add '0'
    result.add $abs(x)
  elif x < 0:
    result.add "0."
    for i in 0 ..< -x - 1:
      result.add '0'
    result.add d
  elif d.len <= x + 1:
    result.add d
    for i in d.len ..< x + 1:
      result.add '0'
  else:
    result.add d[0 .. x]
    result.add '.'
    result.add d[x + 1 .. ^1]

func roundDigitsAt(ds: var string, keep: int): bool =
  if ds.len <= keep:
    while ds.len < keep:
      ds.add '0'
    return false
  var up = ds[keep] > '5'
  if ds[keep] == '5':
    up = ((ord(ds[keep - 1]) - ord('0')) and 1) == 1
    for i in keep + 1 ..< ds.len:
      if ds[i] != '0':
        up = true
        break
  ds.setLen(keep)
  if up:
    var i = keep - 1
    while i >= 0 and ds[i] == '9':
      ds[i] = '0'
      dec i
    if i >= 0:
      ds[i] = chr(ord(ds[i]) + 1)
    else:
      ds.insert("1", 0)
      return true
  false

func formatFixed*(v: float64, prec: int, showPoint = false): string =
  if v != v:
    return "nan"
  if (cast[uint64](v) shr 63) != 0:
    result.add '-'
  let a = abs(v)
  if a > 1.7976931348623157e308:
    result.add "inf"
    return
  var ds = ""
  var ip = 1
  if a == 0.0:
    ds = "0" & repeat('0', prec)
  else:
    var exp10 = 0
    let d = exactDigits(a, exp10)
    if exp10 > 0:
      ip = exp10
      ds = d
      while ds.len < ip:
        ds.add '0'
    else:
      ds = "0" & repeat('0', -exp10) & d
    if roundDigitsAt(ds, ip + prec):
      inc ip
  result.add ds[0 ..< ip]
  if prec > 0:
    result.add '.'
    result.add ds[ip ..< ip + prec]
  elif showPoint:
    result.add '.'

func formatExp*(v: float64, prec: int, upper = false, showPoint = false): string =
  if v != v:
    return "nan"
  if (cast[uint64](v) shr 63) != 0:
    result.add '-'
  let a = abs(v)
  if a > 1.7976931348623157e308:
    result.add "inf"
    return
  var ds = ""
  var x = 0
  if a == 0.0:
    ds = repeat('0', prec + 1)
  else:
    var exp10 = 0
    ds = exactDigits(a, exp10)
    x = exp10 - 1
    if roundDigitsAt(ds, prec + 1):
      ds.setLen(prec + 1)
      inc x
  result.add ds[0]
  if prec > 0:
    result.add '.'
    result.add ds[1 .. prec]
  elif showPoint:
    result.add '.'
  result.add (if upper: 'E' else: 'e')
  result.add (if x < 0: '-' else: '+')
  if abs(x) < 10:
    result.add '0'
  result.add $abs(x)

func streamFloat*(v: float32): string =
  formatG(float64(v), 6)

func bionicAtoi*(s: string): int32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  var acc = 0'i64
  while i < s.len and s[i] in {'0' .. '9'}:
    acc = acc * 10 + int64(ord(s[i]) - ord('0'))
    if acc > 2147483648'i64:
      acc = 2147483648'i64
    inc i
  if neg:
    acc = -acc
  if acc > 2147483647'i64:
    acc = 2147483647'i64
  int32(acc)

func strtodAsFloat*(text: string): float32 =
  var i = 0
  var neg = false
  if i < text.len and text[i] in {'+', '-'}:
    neg = text[i] == '-'
    inc i
  var intPart = ""
  var fracPart = ""
  while i < text.len and text[i] in {'0' .. '9'}:
    intPart.add text[i]
    inc i
  if i < text.len and text[i] == '.':
    inc i
    while i < text.len and text[i] in {'0' .. '9'}:
      fracPart.add text[i]
      inc i
  var e = 0
  if i < text.len and text[i] == 'e':
    inc i
    var eneg = false
    if i < text.len and text[i] in {'+', '-'}:
      eneg = text[i] == '-'
      inc i
    while i < text.len and text[i] in {'0' .. '9'}:
      e = min(e * 10 + (ord(text[i]) - ord('0')), 100000)
      inc i
    if eneg:
      e = -e
  var d = 0.0
  discard parseFloat((if intPart.len == 0: "0" else: intPart) & "." &
    (if fracPart.len == 0: "0" else: fracPart) & "e" & $e, d)
  float32(if neg: -d else: d)

func isCSpace(c: char): bool =
  c in {' ', '\t', '\n', '\v', '\f', '\r'}

func streamGetFloat*(text: string, pos: var int, eof: var bool, fail: var bool, v: var float32) =
  if eof or fail:
    fail = true
    return
  while pos < text.len and isCSpace(text[pos]):
    inc pos
  if pos >= text.len:
    eof = true
    fail = true
    return
  var xt = ""
  var atEnd = false
  var c = text[pos]
  if c in {'+', '-'}:
    xt.add c
    inc pos
    if pos < text.len:
      c = text[pos]
    else:
      atEnd = true
  var foundMantissa = false
  while not atEnd:
    if c == '.':
      break
    elif c == '0':
      if not foundMantissa:
        xt.add '0'
        foundMantissa = true
      inc pos
      if pos < text.len:
        c = text[pos]
      else:
        atEnd = true
    else:
      break
  var foundDec = false
  var foundSci = false
  while not atEnd:
    if c == '.':
      if not foundDec and not foundSci:
        xt.add '.'
        foundDec = true
      else:
        break
    elif c in {'0' .. '9'}:
      xt.add c
      foundMantissa = true
    elif (c == 'e' or c == 'E') and not foundSci and foundMantissa:
      xt.add 'e'
      foundSci = true
      inc pos
      if pos < text.len:
        c = text[pos]
        if c in {'+', '-'}:
          xt.add c
        else:
          continue
      else:
        atEnd = true
        break
    else:
      break
    inc pos
    if pos < text.len:
      c = text[pos]
    else:
      atEnd = true
  if atEnd:
    eof = true

  var ok = false
  var k = 0
  if k < xt.len and xt[k] in {'+', '-'}:
    inc k
  var mantDigits = 0
  while k < xt.len and xt[k] in {'0' .. '9', '.'}:
    if xt[k] != '.':
      inc mantDigits
    inc k
  if mantDigits > 0:
    if k == xt.len:
      ok = true
    elif xt[k] == 'e':
      inc k
      if k < xt.len and xt[k] in {'+', '-'}:
        inc k
      ok = k < xt.len
  if not ok:
    v = 0'f32
    fail = true
  else:
    v = strtodAsFloat(xt)
    if v == cast[float32](0x7f800000'u32):
      v = cast[float32](0x7f7fffff'u32)
      fail = true
    elif v == cast[float32](0xff800000'u32):
      v = cast[float32](0xff7fffff'u32)
      fail = true

func streamGetInt*(text: string, pos: var int, eof: var bool, fail: var bool, v: var int32) =
  if eof or fail:
    fail = true
    return
  while pos < text.len and isCSpace(text[pos]):
    inc pos
  if pos >= text.len:
    eof = true
    fail = true
    return
  var negative = false
  var atEnd = false
  var c = text[pos]
  if c in {'+', '-'}:
    negative = c == '-'
    inc pos
    if pos < text.len:
      c = text[pos]
    else:
      atEnd = true
  var found = false
  var overflow = false
  var acc = 0'u32
  let limit = if negative: 0x80000000'u32 else: 0x7fffffff'u32
  while not atEnd:
    if c notin {'0' .. '9'}:
      break
    found = true
    let digit = uint32(ord(c) - ord('0'))
    if acc > limit div 10 or acc * 10 > limit - digit:
      overflow = true
    else:
      acc = acc * 10 + digit
    inc pos
    if pos < text.len:
      c = text[pos]
    else:
      atEnd = true
  if not found:
    v = 0
    fail = true
  elif overflow:
    v = if negative: low(int32) else: high(int32)
    fail = true
  else:
    v = if negative: cast[int32](0'u32 - acc) else: int32(acc)
  if atEnd:
    eof = true

func removeAllOf*(s: var string, what: string) =
  if what.len == 0:
    return
  var pos = 0
  while true:
    pos = s.find(what, pos)
    if pos < 0:
      return
    s.delete(pos ..< pos + what.len)

type
  FormatWant* = enum
    fwInt
    fwFloat
    fwString
  FormatSlot* = object
    i*: int64
    f*: float64
    s*: string

func radixDigits*(v: uint64, base: uint64, upper: bool): string =
  if v == 0:
    return "0"
  var x = v
  while x != 0:
    let d = int(x mod base)
    result.add (if d < 10: chr(ord('0') + d) else: chr(ord(if upper: 'A' else: 'a') + d - 10))
    x = x div base
  for i in 0 ..< result.len div 2:
    swap(result[i], result[result.len - 1 - i])

func cutAtNul*(s: string): string =
  let z = s.find('\0')
  if z < 0: s else: s[0 ..< z]

proc formatBionic*[S](fmt: string, src: var S): string =
  mixin formatNext
  var cur = FormatSlot()
  template take(want: FormatWant) =
    cur = formatNext(src, want)
  var i = 0
  while i < fmt.len:
    if fmt[i] != '%':
      result.add fmt[i]
      inc i
      continue
    inc i
    var left = false
    var plus = false
    var space = false
    var alt = false
    var zero = false
    while i < fmt.len and fmt[i] in {'-', '+', ' ', '#', '0'}:
      case fmt[i]
      of '-': left = true
      of '+': plus = true
      of ' ': space = true
      of '#': alt = true
      else: zero = true
      inc i
    var width = 0
    if i < fmt.len and fmt[i] == '*':
      take(fwInt)
      width = int(cast[int32](cast[uint32](cast[uint64](cur.i) and 0xffffffff'u64)))
      if width < 0:
        left = true
        width = -width
      inc i
    else:
      while i < fmt.len and fmt[i] in {'0' .. '9'}:
        width = min(width * 10 + (ord(fmt[i]) - ord('0')), 1 shl 20)
        inc i
    var prec = -1
    if i < fmt.len and fmt[i] == '.':
      inc i
      prec = 0
      if i < fmt.len and fmt[i] == '*':
        take(fwInt)
        prec = int(cast[int32](cast[uint32](cast[uint64](cur.i) and 0xffffffff'u64)))
        if prec < 0:
          prec = -1
        inc i
      else:
        while i < fmt.len and fmt[i] in {'0' .. '9'}:
          prec = min(prec * 10 + (ord(fmt[i]) - ord('0')), 1 shl 20)
          inc i
    var hCount = 0
    var lCount = 0
    var wide = false
    while i < fmt.len and fmt[i] in {'h', 'l', 'j', 'z', 't', 'L'}:
      case fmt[i]
      of 'h': inc hCount
      of 'l': inc lCount
      of 'j': wide = true
      else: discard
      inc i
    if i >= fmt.len:
      break
    let conv = fmt[i]
    inc i
    var prefix = ""
    var body = ""
    var zeroOk = false
    case conv
    of 'd', 'i':
      take(fwInt)
      var v = cur.i
      let raw = cast[uint64](v)
      if hCount >= 2: v = int64(cast[int8](cast[uint8](raw and 0xff'u64)))
      elif hCount == 1: v = int64(cast[int16](cast[uint16](raw and 0xffff'u64)))
      elif lCount >= 2 or wide: discard
      else: v = int64(cast[int32](cast[uint32](raw and 0xffffffff'u64)))
      let mag = if v < 0: 0'u64 - cast[uint64](v) else: cast[uint64](v)
      body = if prec == 0 and v == 0: "" else: $mag
      if prec > body.len:
        body = repeat('0', prec - body.len) & body
      prefix = if v < 0: "-" elif plus: "+" elif space: " " else: ""
      zeroOk = prec < 0
    of 'u', 'x', 'X', 'o':
      take(fwInt)
      var v = cast[uint64](cur.i)
      if hCount >= 2: v = v and 0xff'u64
      elif hCount == 1: v = v and 0xffff'u64
      elif lCount >= 2 or wide: discard
      else: v = v and 0xffffffff'u64
      let base = if conv == 'u': 10'u64 elif conv == 'o': 8'u64 else: 16'u64
      body = if prec == 0 and v == 0: "" else: radixDigits(v, base, conv == 'X')
      if prec > body.len:
        body = repeat('0', prec - body.len) & body
      if alt and conv == 'o' and (body.len == 0 or body[0] != '0'):
        body = "0" & body
      if alt and base == 16 and v != 0:
        prefix = if conv == 'X': "0X" else: "0x"
      zeroOk = prec < 0
    of 'c':
      take(fwInt)
      body = $char(byte(cur.i and 0xff))
    of 's':
      take(fwString)
      body = cutAtNul(cur.s)
      if prec >= 0 and prec < body.len:
        body.setLen(prec)
    of 'p':
      take(fwInt)
      prefix = "0x"
      body = radixDigits(cast[uint64](cur.i) and 0xffffffff'u64, 16'u64, false)
    of 'f', 'F', 'e', 'E', 'g', 'G':
      take(fwFloat)
      let p = if prec < 0: 6 else: prec
      var text = case conv
        of 'f', 'F': formatFixed(cur.f, p, alt)
        of 'e', 'E': formatExp(cur.f, p, conv == 'E', alt)
        else: formatG(cur.f, if p == 0: 1 else: p)
      if conv in {'F', 'E', 'G'}:
        text = text.toUpperAscii()
      if text[0] == '-':
        prefix = "-"
        text = text[1 .. ^1]
      elif plus:
        prefix = "+"
      elif space:
        prefix = " "
      body = text
      zeroOk = text[0] in {'0' .. '9'}
    of '%':
      body = "%"
    of 'n':
      take(fwInt)
    else:
      body = $conv
    let pad = max(width - prefix.len - body.len, 0)
    if left:
      result.add prefix
      result.add body
      result.add repeat(' ', pad)
    elif zero and zeroOk:
      result.add prefix
      result.add repeat('0', pad)
      result.add body
    else:
      result.add repeat(' ', pad)
      result.add prefix
      result.add body
