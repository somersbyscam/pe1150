import api

proc construct(self: var ChunkVisibilityCache) {.impl: "chunkvisibilitycache_construct".} =
  self.elements = @[]

proc resetViewAreaSide(self: var ChunkVisibilityCache, side: int32, height: int32) {.impl: "chunkvisibilitycache_resetViewAreaSide".} =
  var pow = 1'u32
  var shift = 0'u8
  var mask = 0'u32
  if 1 < side:
    while true:
      shift = shift + 1
      mask = mask or pow
      pow = pow * 2
      if not (cast[int32](pow) < side):
        break
  self.mask = mask
  self.shiftZ = shift
  self.shiftY = shift * 2
  let count = cast[uint32](height) * pow * pow
  self.elements.setLen(int(count))
  for e in self.elements.mitems:
    e = ChunkVisibilityCacheElement()

proc invalidateAllElements(self: var ChunkVisibilityCache) {.impl: "chunkvisibilitycache_invalidateAllElements".} =
  for e in self.elements.mitems:
    e = ChunkVisibilityCacheElement()

proc setElem(self: var ChunkVisibilityCache, pos: Pos, node: VisibilityNode, a2: bool, a3: bool) {.impl: "chunkvisibilitycache_setElem".} =
  let x = cast[uint32](pos.x)
  let z = cast[uint32](pos.z)
  let index = (pos.y shl (self.shiftY and 0x1f)) +% cast[int32]((self.mask and z) shl (self.shiftZ and 0x1f)) +%
    cast[int32](x and self.mask)
  let e = addr self.elements[index]
  e[].updateVisibilityMatrix(node)
  e.frameCounter = 0
  let flags = (uint8(ord(a3)) shl 6) or (uint8(ord(a2)) shl 5) or (uint8((z shr (self.shiftZ and 0x1f)) and 1) shl 3) or
    (uint8((x shr (self.shiftZ and 0x1f)) and 1) shl 2) or (e.flags and 0x80) or 1
  e.flags = flags xor 0x30

proc resetFrameCounters(self: var ChunkVisibilityCache) {.impl: "chunkvisibilitycache_resetFrameCounters".} =
  for e in self.elements.mitems:
    e.frameCounter = 0
