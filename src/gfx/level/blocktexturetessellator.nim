import gamemath
import api

proc generateUV(T: typedesc[BlockTextureTessellator], location: ResourceLocation, image: MceImageBuffer) {.impl: "blocktexturetessellator_generateUV".} =
  let width = cast[int32](image.getImageDescription().width)
  let height = cast[int32](image.getImageDescription().height)
  if int32(image.getImageDescription().format) == 0x1c:
    var mask = newSeq[uint8](int(cast[uint32](height *% width)))
    if width != 0 and height != 0:
      for x in 0 ..< int(width):
        for y in 0 ..< int(height):
          let pixels = cast[ptr UncheckedArray[uint8]](image.get(0))
          mask[x * int(height) + y] = uint8(10'u8 < pixels[3 + x * 4 + y * (int(width) * 4)])
    discard BlockTextureTessellator.mTessellatedTextures.mgetOrPut(location, @[])
    let rectangles = MinimumCoveringRectangles.getRectangles(mask, image.getImageDescription().width,
      image.getImageDescription().height)
    BlockTextureTessellator.mTessellatedTextures[location] = rectangles
  else:
    BlockTextureTessellator.mTessellatedTextures[location] =
      @[Rect2D(x: 0, y: 0, width: width, height: height, unk10: 0, unk14: 0)]
  discard BlockTextureTessellator.mTessellatedTextures.mgetOrPut(location, @[])

proc clearRegisteredUVs(T: typedesc[BlockTextureTessellator]) {.impl: "blocktexturetessellator_clearRegisteredUVs".} =
  BlockTextureTessellator.mTessellatedTextures.clear()

proc pixelSpan(a, b, size: float32): int32 =
  var hi, lo: float32
  if not (b > a):
    hi = round(size * a)
    lo = round(size * b)
  else:
    hi = round(size * b)
    lo = round(size * a)
  (ftoi(hi) -% ftoi(lo)) and 0xffff

proc render(T: typedesc[BlockTextureTessellator], tessellator: Tessellator, a1: Vec3, uv: TextureUVCoordinateSet, a3: bool, a4: int32, a5: float32, a6: Vec3, a7: bool, a8: bool, a9: float32, a10: bool) {.impl: "blocktexturetessellator_render".} =
  var x = a1.x
  var y = a1.y
  var z = a1.z
  let rectangles = addr BlockTextureTessellator.mTessellatedTextures.mgetOrPut(uv.sourceFile, @[])
  if rectangles[].len == 0:
    return
  let angle = a5 * 0.017453292'f32
  let c = cos(angle)
  let s = sin(angle)
  let ns = -s
  let length = sqrt(c * c + s * s)
  var normal: Vec3
  if 0.0001'f32 <= length:
    let inv = 1.0'f32 / length
    normal = Vec3(x: ns * inv, y: 0.0'f32, z: inv * c)
  else:
    normal = Vec3.ZERO
  let texW = float32(uv.texWidth)
  let texH = float32(uv.texHeight)
  let pixelsW = pixelSpan(uv.u0, uv.u1, texW)
  let pixelsH = pixelSpan(uv.v0, uv.v1, texH)
  let pixelsScale = pixelSpan(uv.u0, uv.u1, texW)
  z = z + 0.5'f32
  x = x + 0.5'f32
  let scale = 1.0'f32 / (if a9 != 0.0'f32: a9 else: float32(pixelsScale))
  let invW = 1.0'f32 / float32(pixelsW)
  let invH = 1.0'f32 / float32(pixelsH)
  y = y + 1.0'f32
  for r in rectangles[]:
    var a = a4 -% r.x
    var b = 0'i32 -% r.width
    if not a10:
      a = r.x
      b = r.width
    let bottom = float32(r.height +% r.y) * scale
    a = a -% (a4 div 2)
    let slantX = a6.x
    let slantZ = a6.z
    let bottomX = if fne(slantX, 0.0'f32): bottom * slantX else: 0.0'f32
    let bottomZ = if fne(slantZ, 0.0'f32): bottom * slantZ else: 0.0'f32
    var uA = uv.offsetWidth(float32(r.x) * invW, 0.0'f32)
    var vA = uv.offsetHeight(float32(r.y) * invH, 0.0'f32)
    var uB = uv.offsetWidth(float32(r.width +% r.x) * invW, 0.0'f32)
    var vB = uv.offsetHeight(float32(r.height +% r.y) * invH, 0.0'f32)
    let top = float32(r.y) * scale
    let near = float32(a) * scale
    let far = float32(b +% a) * scale
    let uAOffset = if uA < uB: 0.0001'f32 else: -0.0001'f32
    let uBOffset = if uB <= uA: 0.0001'f32 else: -0.0001'f32
    let vAOffset = if vA < vB: 0.0001'f32 else: -0.0001'f32
    let vBOffset = if vB <= vA: 0.0001'f32 else: -0.0001'f32
    if a8:
      tessellator.normal(normal)
    let yTop = y - top
    let yBottom = y - bottom
    let xNear = x - near * c
    let zNear = z - near * ns
    let xFar = x - far * c
    let zFar = z - far * ns
    let topX = if slantX == 0.0'f32: 0.0'f32 else: slantX * top
    let topZ = if slantZ == 0.0'f32: 0.0'f32 else: slantZ * top
    uA = uA + uAOffset
    uB = uB + uBOffset
    vA = vA + vAOffset
    vB = vB + vBOffset
    if a10:
      tessellator.vertexUV(xNear + topX, yTop, zNear + topZ, uA, vA)
      tessellator.vertexUV(xFar + topX, yTop, zFar + topZ, uB, vA)
      tessellator.vertexUV(xFar + bottomX, yBottom, zFar + bottomZ, uB, vB)
      tessellator.vertexUV(bottomX + xNear, yBottom, bottomZ + zNear, uA, vB)
    else:
      tessellator.vertexUV(bottomX + xNear, yBottom, bottomZ + zNear, uA, vB)
      tessellator.vertexUV(xFar + bottomX, yBottom, zFar + bottomZ, uB, vB)
      tessellator.vertexUV(xFar + topX, yTop, zFar + topZ, uB, vA)
      tessellator.vertexUV(topX + xNear, yTop, topZ + zNear, uA, vA)
    if a7:
      if a8:
        tessellator.normal(Vec3(x: -normal.x, y: -normal.y, z: -normal.z))
      tessellator.vertexUV(xFar + bottomX, yBottom, zFar + bottomZ, uB, vB)
      tessellator.vertexUV(bottomX + xNear, yBottom, bottomZ + zNear, uA, vB)
      tessellator.vertexUV(xNear + topX, yTop, zNear + topZ, uA, vA)
      tessellator.vertexUV(xFar + topX, yTop, zFar + topZ, uB, vA)

proc getTessellatedTexturesInfo(T: typedesc[BlockTextureTessellator], location: ResourceLocation): seq[Rect2D] {.impl: "blocktexturetessellator_getTessellatedTexturesInfo".} =
  BlockTextureTessellator.mTessellatedTextures.mgetOrPut(location, @[])
