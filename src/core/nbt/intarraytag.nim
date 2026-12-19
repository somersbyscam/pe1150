import api

proc construct(self: IntArrayTag, name: string) {.impl: "intarraytag_construct".} =
  construct(Tag(self), name)
  self.data = TagMemoryChunk(size: 0, data: "")

proc construct(self: IntArrayTag, name: string, data: TagMemoryChunk) {.impl: "intarraytag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc getId(self: IntArrayTag): TagType {.impl: "intarraytag_getId".} =
  tagIntArray

proc toString(self: IntArrayTag): string {.impl: "intarraytag_toString".} =
  "[" & $self.data.size & " ints]"

proc equals(self: IntArrayTag, other: Tag): bool {.impl: "intarraytag_equals".} =
  Tag_equals(self, other) and IntArrayTag(other).data.data == self.data.data

proc copy(self: IntArrayTag): Tag {.impl: "intarraytag_copy".} =
  newIntArrayTag(self.getName(), self.data)

proc write(self: IntArrayTag, output: IDataOutput) {.impl: "intarraytag_write".} =
  output.writeInt(self.data.size)
  var i = 0'u32
  while i < uint32(self.data.size):
    var v: int32
    copyMem(addr v, unsafeAddr self.data.data[int(i) * 4], 4)
    output.writeInt(v)
    inc i

proc load(self: IntArrayTag, input: IDataInput) {.impl: "intarraytag_load".} =
  self.data.size = input.readInt()
  # every element takes at least one byte
  if self.data.size < 0 or self.data.size > input.numBytesLeft(): self.data.size = 0
  self.data.data = newString(max(int(self.data.size), 0) * 4)
  var i = 0'u32
  while i < uint32(max(self.data.size, 0)):
    var v = input.readInt()
    copyMem(addr self.data.data[int(i) * 4], addr v, 4)
    inc i

proc destruct(self: IntArrayTag) {.impl: "intarraytag_destruct".} =
  discard
