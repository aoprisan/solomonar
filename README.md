# solomonar

A generic SOAP 1.1 and 1.2 client library in [Blood](https://blood-lang.org), meant to serve
unrelated endpoints from one small runtime.

In Romanian folklore the solomonar is a wandering scholar who carries a book of spells and rides
the balaur, a dragon. Here the balaur is SOAP.

**Status:** M5. `call` sends a typed request over SOAP 1.1 or 1.2, with HTTP Basic or a WS-Security
UsernameToken, and returns a typed reply or an error that says what went wrong and whether the server
may have acted. It has worked against one real server, a public test service without a login
([examples/numbers](examples/numbers/README.md)). The API will still change.

```blood
let endpoint = solomonar.Endpoint { url: "https://meters.example/soap", version: .V11 }
let reply = solomonar.call<GetMeter, GetMeterReply>(endpoint, "urn:GetMeter", request)?
```

The caller provides `http.Client`, and writes the codecs for its own types; `examples/numbers`
shows a small program.

## Working on it

Needs Blood 0.0.28 (pinned in `workspace.blood`), Clang 16+ and [just](https://just.systems).
`just ci` runs `check`, `test` and `lint`; a change is done when all three pass.

- [docs/FINDINGS.md](docs/FINDINGS.md): what the toolchain really does, and how it was checked
- [docs/ENDPOINTS.md](docs/ENDPOINTS.md): the endpoint inventory
- [fixtures/](fixtures/README.md): what to add, and what to redact first
