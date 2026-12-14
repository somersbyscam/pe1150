import gamemath
import api

proc fromHSB(T: typedesc[Color], hue: float32, saturation: float32, brightness: float32): Color {.impl: "color_fromHSB".} =
  if zfEq(saturation, 0'f32):
    return Color(r: brightness, g: brightness, b: brightness, a: 1'f32)
  let h = (hue - floor(hue)) * 6'f32
  let f = floor(h)
  let sector = if h >= -2147483648'f32 and h < 2147483648'f32: ftoi(h) else: int32.low
  if cast[uint32](sector) > 5'u32:
    return Color.`NIL`
  let p = (1'f32 - saturation) * brightness
  let q = (1'f32 - (h - f) * saturation) * brightness
  let t = (((h - f) - 1'f32) * saturation + 1'f32) * brightness
  case sector
  of 0: Color(r: brightness, g: t, b: p, a: 1'f32)
  of 1: Color(r: q, g: brightness, b: p, a: 1'f32)
  of 2: Color(r: p, g: brightness, b: t, a: 1'f32)
  of 3: Color(r: p, g: q, b: brightness, a: 1'f32)
  of 4: Color(r: t, g: p, b: brightness, a: 1'f32)
  else: Color(r: brightness, g: p, b: q, a: 1'f32)

proc toARGB(self: Color): int32 {.impl: "color_toARGB".} =
  ftoi(self.g * 255'f32) *% 0x100 +% ftoi(self.r * 255'f32) *% 0x10000 +%
    ftoi(self.b * 255'f32) +% ftoi(255'f32 * self.a) *% 0x1000000

proc toABGR(self: Color): int32 {.impl: "color_toABGR".} =
  ftoi(self.g * 255'f32) *% 0x100 +% ftoi(self.r * 255'f32) +%
    ftoi(self.b * 255'f32) *% 0x10000 +% ftoi(255'f32 * self.a) *% 0x1000000
