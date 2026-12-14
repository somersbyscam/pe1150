import api

proc deleteChildren(self: Tag) {.impl: "tag_deleteChildren".} =
  discard

proc destruct(self: Tag) {.impl: "tag_destruct".} =
  discard

proc construct(self: Tag, name: string) {.impl: "tag_construct".} =
  discard

proc equals(self: Tag, other: Tag): bool {.impl: "tag_equals".} =
  self.getId() == other.getId() and self.getName() == other.getName()

proc print(self: Tag, stream: var PrintStream) {.impl: "tag_print".} =
  self.print("", stream)

proc print(self: Tag, prefix: string, stream: var PrintStream) {.impl: "tag_printV2".} =
  discard self.getName()
  discard Tag.getTagName(self.getId())
  discard self.toString()

proc getTagName(T: typedesc[Tag], kind: TagType): string {.impl: "tag_getTagName".} =
  case kind
  of tagEnd: "TAG_End"
  of tagByte: "TAG_Byte"
  of tagShort: "TAG_Short"
  of tagInt: "TAG_Int"
  of tagInt64: "TAG_Long"
  of tagFloat: "TAG_Float"
  of tagDouble: "TAG_Double"
  of tagByteArray: "TAG_Byte_Array"
  of tagString: "TAG_String"
  of tagList: "TAG_List"
  of tagCompound: "TAG_Compound"
  of tagIntArray: "TAG_Int_Array"

proc setName(self: Tag, name: string) {.impl: "tag_setName".} =
  discard

proc getName(self: Tag): string {.impl: "tag_getName".} =
  ""

proc readNamedTag(T: typedesc[Tag], input: IDataInput, name: var string): Tag {.impl: "tag_readNamedTag".} =
  let id = input.readByte()
  if id == 0:
    return EndTag()
  name = input.readString()
  if id < 0 or id > int8(ord(high(TagType))):
    return nil
  result = Tag.newTag(TagType(id), name)
  result.load(input)

proc newTag(T: typedesc[Tag], kind: TagType, name: string): Tag {.impl: "tag_newTag".} =
  case kind
  of tagEnd: EndTag()
  of tagByte: newByteTag(name)
  of tagShort: newShortTag(name)
  of tagInt: newIntTag(name)
  of tagInt64: newInt64Tag(name)
  of tagFloat: newFloatTag(name)
  of tagDouble: newDoubleTag(name)
  of tagByteArray: newByteArrayTag(name)
  of tagString: newStringTag(name)
  of tagList: newListTag(name)
  of tagCompound: newCompoundTag(name)
  of tagIntArray: newIntArrayTag(name)

proc writeNamedTag(T: typedesc[Tag], name: string, tag: Tag, output: IDataOutput) {.impl: "tag_writeNamedTag".} =
  output.writeByte(int8(ord(tag.getId())))
  if tag.getId() != tagEnd:
    output.writeString(name)
    tag.write(output)
