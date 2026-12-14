import api

proc construct(self: ByteTag, name: string) {.impl: "bytetag_construct".} =
  construct(Tag(self), name)

proc construct(self: ByteTag, name: string, data: uint8) {.impl: "bytetag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: ByteTag, output: IDataOutput) {.impl: "bytetag_write".} =
  output.writeByte(cast[int8](self.data))

proc load(self: ByteTag, input: IDataInput) {.impl: "bytetag_load".} =
  self.data = cast[uint8](input.readByte())

proc getId(self: ByteTag): TagType {.impl: "bytetag_getId".} =
  tagByte

proc toString(self: ByteTag): string {.impl: "bytetag_toString".} =
  result = newString(int(self.data))
  for i in 0 ..< result.len:
    result[i] = '\x01'

proc equals(self: ByteTag, other: Tag): bool {.impl: "bytetag_equals".} =
  Tag_equals(self, other) and self.data == ByteTag(other).data

proc copy(self: ByteTag): Tag {.impl: "bytetag_copy".} =
  newByteTag(self.getName(), self.data)

proc destruct(self: ByteTag) {.impl: "bytetag_destruct".} =
  discard
