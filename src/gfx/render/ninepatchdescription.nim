import api

proc construct(self: var NinePatchDescription, u0: float32, v0: float32, u1: float32, u2: float32, u3: float32, v1: float32, v2: float32, v3: float32, a8: float32, a9: float32, a10: float32, a11: float32) {.impl: "ninepatchdescription_construct".} =
  self.u = [u0, u1 + u0, u2 + u0, u0 + u3]
  self.v = [v0, v1 + v0, v2 + v0, v0 + v3]
  self.unk20 = [a8, a9, a10, a11]
  self.imageWidth = -1
  self.imageHeight = -1

proc scaleUV(self: var NinePatchDescription, width: int32, height: int32) =
  var vScale: float32
  var uScale: float32
  if self.imageWidth < 0:
    self.imageHeight = 1
    self.imageWidth = 1
    vScale = 1'f32
    uScale = 1'f32
  else:
    vScale = float32(self.imageHeight)
    uScale = float32(self.imageWidth)
  uScale = uScale / float32(width)
  vScale = vScale / float32(height)
  for i in 0 .. 3:
    self.u[i] = uScale * self.u[i]
  for i in 0 .. 3:
    self.v[i] = vScale * self.v[i]
  self.imageWidth = width
  self.imageHeight = height

proc transformUVForImage(self: var NinePatchDescription, image: MceImageBuffer): var NinePatchDescription {.impl: "ninepatchdescription_transformUVForImage".} =
  let description = image.getImageDescription()
  self.scaleUV(int32(description.width), int32(image.getImageDescription().height))
  self

proc transformUVForImageSize(self: var NinePatchDescription, width: int32, height: int32) {.impl: "ninepatchdescription_transformUVForImageSize".} =
  self.scaleUV(width, height)

proc createSymmetrical(T: typedesc[NinePatchDescription], width: int32, height: int32, rect: IntRectangle, a3: int32, a4: int32): NinePatchDescription {.impl: "ninepatchdescription_createSymmetrical".} =
  let x = float32(rect.x)
  let y = float32(rect.y)
  let borderX = float32(a3)
  let borderY = float32(a4)
  let innerRight = float32(rect.width - a3) + x
  let right = float32(rect.width) + x
  let innerBottom = float32(rect.height - a4) + y
  let bottom = float32(rect.height) + y
  result.u = [x, x + borderX, innerRight, right]
  result.v = [y, y + borderY, innerBottom, bottom]
  result.unk20 = [borderX, borderX, borderY, borderY]
  result.imageWidth = -1
  result.imageHeight = -1
  if 0 < width:
    let sx = 1'f32 / float32(width)
    let sy = 1'f32 / float32(height)
    result.u = [sx * x, sx * (x + borderX), sx * innerRight, sx * right]
    result.v = [sy * y, sy * (y + borderY), sy * innerBottom, sy * bottom]
    result.imageWidth = width
    result.imageHeight = height
