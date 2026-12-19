import api
import tagdepth

proc destruct(self: ListTag) {.impl: "listtag_destruct".} =
  discard

proc construct(self: ListTag) {.impl: "listtag_construct".} =
  construct(Tag(self), "")
  self.list = @[]

proc construct(self: ListTag, name: string) {.impl: "listtag_constructV2".} =
  construct(Tag(self), name)
  self.list = @[]

proc write(self: ListTag, output: IDataOutput) {.impl: "listtag_write".} =
  var id = 1'i8
  if self.list.len != 0:
    id = int8(ord(self.list[0].getId()))
  output.writeByte(id)
  output.writeInt(int32(self.list.len))
  for tag in self.list:
    tag.write(output)

proc load(self: ListTag, input: IDataInput) {.impl: "listtag_load".} =
  let id = input.readByte()
  var count = input.readInt()
  self.list.setLen(0)
  if id < 0 or id > int8(ord(high(TagType))):

    self.elementType = tagEnd
    return
  self.elementType = TagType(id)
  # end tags take no bytes, every other element takes at least one
  if self.elementType == tagEnd or count > input.numBytesLeft(): count = 0
  if nesting >= maxNesting: return
  inc nesting
  defer: dec nesting
  var i = 0'i32
  while i < count:
    let tag = Tag.newTag(self.elementType, "")
    tag.load(input)
    self.list.add(tag)
    inc i

proc getId(self: ListTag): TagType {.impl: "listtag_getId".} =
  tagList

proc toString(self: ListTag): string {.impl: "listtag_toString".} =
  $self.list.len & " entries of type " & Tag.getTagName(self.elementType)

proc print(self: ListTag, prefix: string, stream: var PrintStream) {.impl: "listtag_print".} =
  Tag_print(self, prefix, stream)
  let inner = prefix & "   "
  for tag in self.list:
    tag.print(inner, stream)

proc add(self: ListTag, tag: Tag) {.impl: "listtag_add".} =
  self.elementType = tag.getId()
  self.list.add(tag)

proc get(self: ListTag, index: int32): Tag {.impl: "listtag_get".} =
  if index >= 0 and index < self.list.len:
    result = self.list[index]

proc size(self: ListTag): int32 {.impl: "listtag_size".} =
  int32(self.list.len)

proc getFloat(self: ListTag, index: int32): float32 {.impl: "listtag_getFloat".} =
  if index >= 0 and index < self.list.len:
    let tag = self.list[index]
    if tag != nil and tag.getId() == tagFloat:
      result = FloatTag(tag).data

proc getInt(self: ListTag, index: int32): int32 {.impl: "listtag_getInt".} =
  if index >= 0 and index < self.list.len:
    let tag = self.list[index]
    if tag != nil and tag.getId() == tagInt:
      result = IntTag(tag).data

proc getDouble(self: ListTag, index: int32): float64 {.impl: "listtag_getDouble".} =
  if index >= 0 and index < self.list.len:
    let tag = self.list[index]
    if tag != nil and tag.getId() == tagDouble:
      result = DoubleTag(tag).data

proc getString(self: ListTag, index: int32): string {.impl: "listtag_getString".} =
  if index >= 0 and index < self.list.len:
    let tag = self.list[index]
    if tag != nil and tag.getId() == tagString:
      result = StringTag(tag).data

proc copy(self: ListTag): Tag {.impl: "listtag_copy".} =
  let res = newListTag(self.getName())
  res.elementType = self.elementType
  for tag in self.list:
    res.list.add(tag.copy())
  res

proc equals(self: ListTag, other: Tag): bool {.impl: "listtag_equals".} =
  if not Tag_equals(self, other):
    return false
  let o = ListTag(other)
  if self.elementType != o.elementType or self.list.len != o.list.len:
    return false
  for i in 0 ..< self.list.len:
    if not self.list[i].equals(o.list[i]):
      return false
  true

proc getCompound(self: ListTag, index: uint32): CompoundTag {.impl: "listtag_getCompound".} =
  if index < uint32(self.list.len):
    let tag = self.list[int(index)]
    if tag.getId() == tagCompound:
      result = CompoundTag(tag)

proc deleteChildren(self: ListTag) {.impl: "listtag_deleteChildren".} =
  self.list.setLen(0)
