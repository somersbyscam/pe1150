import api

proc destruct(self: EndTag) {.impl: "endtag_destruct".} =
  discard

proc write(self: EndTag, output: IDataOutput) {.impl: "endtag_write".} =
  discard

proc load(self: EndTag, input: IDataInput) {.impl: "endtag_load".} =
  discard

proc toString(self: EndTag): string {.impl: "endtag_toString".} =
  "END"

proc getId(self: EndTag): TagType {.impl: "endtag_getId".} =
  tagEnd

proc equals(self: EndTag, other: Tag): bool {.impl: "endtag_equals".} =
  Tag_equals(self, other)

proc copy(self: EndTag): Tag {.impl: "endtag_copy".} =
  EndTag()
