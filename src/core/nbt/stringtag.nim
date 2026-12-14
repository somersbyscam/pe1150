import api

proc construct(self: StringTag, name: string) {.impl: "stringtag_construct".} =
  construct(Tag(self), name)

proc construct(self: StringTag, name: string, data: string) {.impl: "stringtag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: StringTag, output: IDataOutput) {.impl: "stringtag_write".} =
  output.writeString(self.data)

proc load(self: StringTag, input: IDataInput) {.impl: "stringtag_load".} =
  self.data = input.readString()

proc getId(self: StringTag): TagType {.impl: "stringtag_getId".} =
  tagString

proc toString(self: StringTag): string {.impl: "stringtag_toString".} =
  self.data

proc copy(self: StringTag): Tag {.impl: "stringtag_copy".} =
  newStringTag(self.getName(), self.data)

proc equals(self: StringTag, other: Tag): bool {.impl: "stringtag_equals".} =
  Tag_equals(self, other) and self.data == StringTag(other).data

proc destruct(self: StringTag) {.impl: "stringtag_destruct".} =
  discard
