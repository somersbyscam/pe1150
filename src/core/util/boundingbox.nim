import api

proc orientBox(T: typedesc[BoundingBox], x: int32, y: int32, z: int32, offX: int32, offY: int32, offZ: int32, width: int32, height: int32, depth: int32, direction: int32): BoundingBox {.impl: "boundingbox_orientBox".} =
  case direction
  of 1:
    BoundingBox(x0: (x + 1 + offZ) - depth, y0: offY + y, z0: offX + z,
      x1: offZ + x, y1: height - 1 + offY + y, z1: width - 1 + offX + z)
  of 2:
    BoundingBox(x0: offX + x, y0: offY + y, z0: (z + 1 + offZ) - depth,
      x1: width - 1 + offX + x, y1: height - 1 + offY + y, z1: offZ + z)
  of 3:
    BoundingBox(x0: offZ + x, y0: offY + y, z0: offX + z,
      x1: depth - 1 + offZ + x, y1: height - 1 + offY + y, z1: width - 1 + offX + z)
  else:
    BoundingBox(x0: offX + x, y0: offY + y, z0: offZ + z,
      x1: width - 1 + offX + x, y1: height - 1 + offY + y, z1: depth - 1 + offZ + z)

proc createTag(self: BoundingBox): IntArrayTag {.impl: "boundingbox_createTag".} =
  var chunk = TagMemoryChunk(size: 6, data: newString(24))
  let vals = [self.x0, self.y0, self.z0, self.x1, self.y1, self.z1]
  for i in 0 ..< 6:
    let v = cast[uint32](vals[i])
    for b in 0 ..< 4:
      chunk.data[i * 4 + b] = char((v shr (8 * b)) and 0xff)
  newIntArrayTag("", chunk)
