import api

proc construct(self: var TessellatorProxy, tessellator: Tessellator) {.impl: "tessellatorproxy_construct".} =
  self.tessellator = tessellator

proc destruct(self: var TessellatorProxy) {.impl: "tessellatorproxy_destruct".} =
  discard

proc getPrimitiveMode(self: TessellatorProxy): McePrimitiveMode {.impl: "tessellatorproxy_getPrimitiveMode".} =
  McePrimitiveMode(self.tessellator.primitiveMode)

proc getVertexFormat(self: TessellatorProxy): MceVertexFormat {.impl: "tessellatorproxy_getVertexFormat".} =
  self.tessellator.vertexFormat

proc getVertexCount(self: TessellatorProxy): int32 {.impl: "tessellatorproxy_getVertexCount".} =
  self.tessellator.vertexCount

proc getIndexCount(self: TessellatorProxy): int32 {.impl: "tessellatorproxy_getIndexCount".} =
  self.tessellator.indexCount

proc getIndexSize(self: TessellatorProxy): int32 {.impl: "tessellatorproxy_getIndexSize".} =
  self.tessellator.indexSize

proc getRawDataPtr(self: TessellatorProxy): ptr uint8 {.impl: "tessellatorproxy_getRawDataPtr".} =
  if self.tessellator.indices.len == 0: nil
  else: addr self.tessellator.indices[0]

proc getVertexArrayRef(self: TessellatorProxy): lent seq[uint8] {.impl: "tessellatorproxy_getVertexArrayRef".} =
  self.tessellator.indices
