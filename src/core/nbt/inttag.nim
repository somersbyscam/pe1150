import api

proc construct(self: IntTag, name: string) {.impl: "inttag_construct".} =
  construct(Tag(self), name)

proc construct(self: IntTag, name: string, data: int32) {.impl: "inttag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: IntTag, output: IDataOutput) {.impl: "inttag_write".} =
  output.writeInt(self.data)

proc load(self: IntTag, input: IDataInput) {.impl: "inttag_load".} =
  self.data = input.readInt()

proc getId(self: IntTag): TagType {.impl: "inttag_getId".} =
  tagInt

proc toString(self: IntTag): string {.impl: "inttag_toString".} =
  $self.data

proc copy(self: IntTag): Tag {.impl: "inttag_copy".} =
  newIntTag(self.getName(), self.data)

proc equals(self: IntTag, other: Tag): bool {.impl: "inttag_equals".} =
  Tag_equals(self, other) and self.data == IntTag(other).data

proc destruct(self: IntTag) {.impl: "inttag_destruct".} =
  discard
