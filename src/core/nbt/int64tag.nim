import api

proc construct(self: Int64Tag, name: string) {.impl: "int64tag_construct".} =
  construct(Tag(self), name)

proc construct(self: Int64Tag, name: string, data: int64) {.impl: "int64tag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: Int64Tag, output: IDataOutput) {.impl: "int64tag_write".} =
  output.writeLongLong(self.data)

proc load(self: Int64Tag, input: IDataInput) {.impl: "int64tag_load".} =
  self.data = input.readLongLong()

proc getId(self: Int64Tag): TagType {.impl: "int64tag_getId".} =
  tagInt64

proc toString(self: Int64Tag): string {.impl: "int64tag_toString".} =
  $self.data

proc copy(self: Int64Tag): Tag {.impl: "int64tag_copy".} =
  newInt64Tag(self.getName(), self.data)

proc equals(self: Int64Tag, other: Tag): bool {.impl: "int64tag_equals".} =
  Tag_equals(self, other) and self.data == Int64Tag(other).data

proc destruct(self: Int64Tag) {.impl: "int64tag_destruct".} =
  discard
