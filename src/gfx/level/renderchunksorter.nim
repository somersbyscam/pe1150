import api

proc construct(self: RenderChunkSorter) {.impl: "renderchunksorter_construct".} =
  self.indices16 = @[]
  self.indices32 = @[]

proc destruct(self: RenderChunkSorter) {.impl: "renderchunksorter_destruct".} =
  self.indices32 = @[]
  self.indices16 = @[]

proc setupIndexRanges(self: RenderChunkSorter, dst: ptr RangeIndices, src: ptr RangeIndices) {.impl: "renderchunksorter_setupIndexRanges".} =
  let d = cast[ptr UncheckedArray[RangeIndices]](dst)
  let s = cast[ptr UncheckedArray[RangeIndices]](src)
  d[3] = s[0]
  d[7] = s[1]
  d[8] = s[2]
  d[0] = s[3]
  d[4].start = s[5].start
  d[4].count = s[6].count +% s[5].count
  d[1] = s[4]
  d[5] = s[9]
  d[10].start = s[1].start
  d[10].count = s[2].count +% s[1].count +% s[3].count +% s[5].count
  d[2] = s[7]
  d[6] = s[8]
  d[11] = s[7]
  d[12] = s[8]

proc sortFaces(self: RenderChunkSorter, chunk: RenderChunk) {.impl: "renderchunksorter_sortFaces".} =
  if chunk.isSortState(RenderChunkSortState(1)):
    chunk.sortFaces()
