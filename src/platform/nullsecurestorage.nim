import api

proc destruct(self: NullSecureStorage) {.impl: "nullsecurestorage_destruct".} =
  discard

proc add(self: NullSecureStorage, key: string, value: string): bool {.impl: "nullsecurestorage_add".} =
  false

proc addOrUpdate(self: NullSecureStorage, key: string, value: string): bool {.impl: "nullsecurestorage_addOrUpdate".} =
  false

proc remove(self: NullSecureStorage, key: string): bool {.impl: "nullsecurestorage_remove".} =
  false

proc get(self: NullSecureStorage, key: string, value: var string): bool {.impl: "nullsecurestorage_get".} =
  false
