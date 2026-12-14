import api
import core/util/jsontext

proc verifyRead(T: typedesc[JSONReadVerifier], path: string, reader: var JsonReader, parsed: bool) {.impl: "jsonreadverifier_verifyRead".} =
  if not parsed:
    discard reader.getFormattedErrorMessages()
