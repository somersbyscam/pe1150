import api

proc updateVisibilityMatrix(self: var ChunkVisibilityCacheElement, node: VisibilityNode) {.impl: "chunkvisibilitycacheelement_updateVisibilityMatrix".} =
  for face in 0'i8 .. 5'i8:
    self.matrix[face] = node.`from`(face).bits and 0x3f
