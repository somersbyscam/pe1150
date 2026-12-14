import api

proc construct(self: ShortTag, name: string) {.impl: "shorttag_construct".} =
  construct(Tag(self), name)

proc construct(self: ShortTag, name: string, data: int16) {.impl: "shorttag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: ShortTag, output: IDataOutput) {.impl: "shorttag_write".} =
  output.writeShort(self.data)

proc load(self: ShortTag, input: IDataInput) {.impl: "shorttag_load".} =
  self.data = input.readShort()

proc getId(self: ShortTag): TagType {.impl: "shorttag_getId".} =
  tagShort

proc toString(self: ShortTag): string {.impl: "shorttag_toString".} =
  $self.data

proc copy(self: ShortTag): Tag {.impl: "shorttag_copy".} =
  newShortTag(self.getName(), self.data)

proc equals(self: ShortTag, other: Tag): bool {.impl: "shorttag_equals".} =
  Tag_equals(self, other) and self.data == ShortTag(other).data

proc destruct(self: ShortTag) {.impl: "shorttag_destruct".} =
  discard
