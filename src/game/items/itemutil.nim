import std/strutils
import api

proc uvAt*(p: ptr TextureUVCoordinateSet, i: int): ptr TextureUVCoordinateSet =
  cast[ptr TextureUVCoordinateSet](cast[uint](p) + uint(i * sizeof(TextureUVCoordinateSet)))

proc firstUv*(item: var TextureAtlasItem, index: int32): ptr TextureUVCoordinateSet =
  if item.uvs[index].len == 0:
    return nil
  addr item.uvs[index][0]

const

  formatDarkPurple* = "\xc2\xa75"
  formatGray* = "\xc2\xa77"
  formatDarkGray* = "\xc2\xa78"
  formatBlue* = "\xc2\xa79"
  formatGreen* = "\xc2\xa7a"
  formatAqua* = "\xc2\xa7b"
  formatRed* = "\xc2\xa7c"
  formatYellow* = "\xc2\xa7e"
  formatWhite* = "\xc2\xa7f"
  formatItalic* = "\xc2\xa7o"
  formatReset* = "\xc2\xa7r"

proc formatG6*(v: float64): string =
  if v != v:
    return "nan"
  if v == Inf:
    return "inf"
  if v == NegInf:
    return "-inf"
  if v == 0.0:

    return if 1.0 / v < 0.0: "-0" else: "0"
  let sci = formatFloat(abs(v), ffScientific, 5)
  let epos = sci.find('e')
  var exp = 0
  try:
    exp = parseInt(sci[epos + 1 .. ^1])
  except ValueError:
    exp = 0
  var digits = sci[0 .. 0] & sci[2 ..< epos]
  while digits.len > 1 and digits[^1] == '0':
    digits.setLen(digits.len - 1)
  if v < 0.0:
    result = "-"
  if exp < -4 or exp >= 6:
    result.add(digits[0])
    if digits.len > 1:
      result.add('.')
      result.add(digits[1 .. ^1])
    result.add(if exp < 0: "e-" else: "e+")
    let e = $abs(exp)
    if e.len < 2:
      result.add('0')
    result.add(e)
  elif exp >= 0:
    if digits.len <= exp + 1:
      result.add(digits)
      result.add(repeat('0', exp + 1 - digits.len))
    else:
      result.add(digits[0 .. exp])
      result.add('.')
      result.add(digits[exp + 1 .. ^1])
  else:
    result.add("0.")
    result.add(repeat('0', -exp - 1))
    result.add(digits)
