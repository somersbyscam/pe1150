import api
import gamemath

proc construct(self: var TextureUVCoordinateSet, u0: float32, v0: float32, u1: float32, v1: float32, texWidth: uint16, texHeight: uint16, sourceFile: ResourceLocation, weight: float32) {.impl: "textureuvcoordinateset_construct".} =
  self.weight = weight
  self.u0 = u0
  self.v0 = v0
  self.u1 = u1
  self.v1 = v1
  self.texWidth = texWidth
  self.texHeight = texHeight
  self.sourceFile = sourceFile

proc construct(self: var TextureUVCoordinateSet) {.impl: "textureuvcoordinateset_constructV2".} =
  self.weight = 1.0
  self.v0 = 0
  self.u0 = 0
  self.v1 = 0
  self.u1 = 0
  self.sourceFile = ResourceLocation()

proc offsetWidth(self: TextureUVCoordinateSet, t: float32, base: float32): float32 {.impl: "textureuvcoordinateset_offsetWidth".} =
  (if base != 0.0: base else: self.u0) + (self.u1 - self.u0) * t

proc offsetHeight(self: TextureUVCoordinateSet, t: float32, base: float32): float32 {.impl: "textureuvcoordinateset_offsetHeight".} =
  (if base != 0.0: base else: self.v0) + (self.v1 - self.v0) * t

proc offsetWidthPixel(self: TextureUVCoordinateSet, pixels: float32, base: float32): float32 {.impl: "textureuvcoordinateset_offsetWidthPixel".} =
  let w = float32(self.texWidth)
  var hi, lo: float32
  if not (self.u1 > self.u0):
    hi = round(w * self.u0)
    lo = round(w * self.u1)
  else:
    hi = round(w * self.u1)
    lo = round(w * self.u0)
  let span = float32((ftoi(hi) -% ftoi(lo)) and 0xffff)
  (if base != 0.0: base else: self.u0) + (self.u1 - self.u0) * (pixels / span)

proc offsetHeightPixel(self: TextureUVCoordinateSet, pixels: float32, base: float32): float32 {.impl: "textureuvcoordinateset_offsetHeightPixel".} =
  let h = float32(self.texHeight)
  var hi, lo: float32
  if not (self.v1 > self.v0):
    hi = round(h * self.v0)
    lo = round(h * self.v1)
  else:
    hi = round(h * self.v1)
    lo = round(h * self.v0)
  let span = float32((ftoi(hi) -% ftoi(lo)) and 0xffff)
  (if base != 0.0: base else: self.v0) + (self.v1 - self.v0) * (pixels / span)

proc inverseOffsetWidth(self: TextureUVCoordinateSet, t: float32, base: float32): float32 {.impl: "textureuvcoordinateset_inverseOffsetWidth".} =
  (if base != 0.0: base else: self.u1) + (self.u0 - self.u1) * t

proc inverseOffsetHeight(self: TextureUVCoordinateSet, t: float32, base: float32): float32 {.impl: "textureuvcoordinateset_inverseOffsetHeight".} =
  (if base != 0.0: base else: self.v1) + (self.v0 - self.v1) * t

proc offset(self: TextureUVCoordinateSet, t: float32): TextureUVCoordinateSet {.impl: "textureuvcoordinateset_offset".} =
  let du = (self.u1 - self.u0) * t
  let dv = (self.v1 - self.v0) * t
  result.weight = 1.0
  result.u0 = du + self.u0
  result.v0 = dv + self.v0
  result.u1 = du + self.u1
  result.v1 = dv + self.v1
  result.texWidth = self.texWidth
  result.texHeight = self.texHeight
  result.sourceFile = self.sourceFile

proc subTexture(self: TextureUVCoordinateSet, a0: float32, a1: float32, a2: int32, a3: int32): TextureUVCoordinateSet {.impl: "textureuvcoordinateset_subTexture".} =
  let stepU = 1'f32 / float32(self.texWidth)
  let stepV = 1'f32 / float32(self.texHeight)
  let u0 = a0 * stepU + self.u0
  let v0 = a1 * stepV + self.v0
  result.weight = 1'f32
  result.u0 = u0
  result.v0 = v0
  result.u1 = float32(a2) * stepU + u0
  result.v1 = float32(a3) * stepV + v0
  result.texWidth = self.texWidth
  result.texHeight = self.texHeight
  result.sourceFile = self.sourceFile

proc fromOldSystem(T: typedesc[TextureUVCoordinateSet], index: int32): TextureUVCoordinateSet {.impl: "textureuvcoordinateset_fromOldSystem".} =
  let y = (index div 16) * 16
  let x = (index mod 16) * 16
  result.weight = 1.0
  result.u0 = (float32(x) + 0.15'f32) * 0.00390625'f32
  result.v0 = (float32(y) + 0.15'f32) * 0.00390625'f32
  result.u1 = (float32(x + 16) - 0.15'f32) * 0.00390625'f32
  result.v1 = (float32(y + 16) - 0.15'f32) * 0.00390625'f32
  result.texWidth = 0x100
  result.texHeight = 0x100
  result.sourceFile = ResourceLocation()

proc getFlippedHorizontal(self: TextureUVCoordinateSet): TextureUVCoordinateSet {.impl: "textureuvcoordinateset_getFlippedHorizontal".} =
  construct(result, self.u1, self.v0, self.u0, self.v1, self.texWidth, self.texHeight, self.sourceFile, 1.0)

proc getFlippedVertically(self: TextureUVCoordinateSet): TextureUVCoordinateSet {.impl: "textureuvcoordinateset_getFlippedVertically".} =
  construct(result, self.u0, self.v1, self.u1, self.v0, self.texWidth, self.texHeight, self.sourceFile, 1.0)
