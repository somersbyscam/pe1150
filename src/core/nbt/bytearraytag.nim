import api

proc construct(self: ByteArrayTag, name: string) {.impl: "bytearraytag_construct".} =
  construct(Tag(self), name)
  self.data = TagMemoryChunk(size: 0, data: "")

proc construct(self: ByteArrayTag, name: string, data: TagMemoryChunk) {.impl: "bytearraytag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc getId(self: ByteArrayTag): TagType {.impl: "bytearraytag_getId".} =
  tagByteArray

proc toString(self: ByteArrayTag): string {.impl: "bytearraytag_toString".} =
  "[" & $self.data.size & " bytes]"

proc equals(self: ByteArrayTag, other: Tag): bool {.impl: "bytearraytag_equals".} =
  Tag_equals(self, other) and ByteArrayTag(other).data.data == self.data.data

proc copy(self: ByteArrayTag): Tag {.impl: "bytearraytag_copy".} =
  newByteArrayTag(self.getName(), self.data)

proc write(self: ByteArrayTag, output: IDataOutput) {.impl: "bytearraytag_write".} =
  output.writeInt(self.data.size)
  if self.data.data.len > 0:
    output.writeBytes(unsafeAddr self.data.data[0], uint32(self.data.size))
  else:
    output.writeBytes(nil, uint32(self.data.size))

proc load(self: ByteArrayTag, input: IDataInput) {.impl: "bytearraytag_load".} =
  self.data.size = input.readInt()
  # a size outside the remaining bytes cannot be real
  if self.data.size < 0 or self.data.size > input.numBytesLeft(): self.data.size = 0
  self.data.data = newString(max(int(self.data.size), 0))
  if self.data.data.len > 0:
    discard input.readBytes(addr self.data.data[0], uint32(self.data.size))
  else:
    discard input.readBytes(nil, uint32(self.data.size))

proc destruct(self: ByteArrayTag) {.impl: "bytearraytag_destruct".} =
  discard
