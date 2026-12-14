import api

proc destruct(self: SecureStorage) {.impl: "securestorage_destruct".} =
  discard
