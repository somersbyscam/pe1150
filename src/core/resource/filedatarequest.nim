import api

proc construct(self: FileDataRequest, service: ContentCatalogService, url: string, callback: proc (a0: string) {.closure, raises: [].}) {.impl: "filedatarequest_construct".} = todo()

proc send(self: FileDataRequest) {.impl: "filedatarequest_send".} = todo()

proc onComplete(self: FileDataRequest) {.impl: "filedatarequest_onComplete".} = todo()

proc destruct(self: FileDataRequest) {.impl: "filedatarequest_destruct".} = todo()
