# solomonar

A generic SOAP 1.1 and 1.2 client library in [Blood](https://blood-lang.org), meant to serve
unrelated endpoints from one small runtime.

In Romanian folklore the solomonar is a wandering scholar who carries a book of spells and rides
the balaur, a dragon. Here the balaur is SOAP.

**Status:** M1. Only the namespace-aware XML reader (`ns.blood`) exists; it cannot make a SOAP call
yet. Blood is pre-alpha and its TLS is unaudited.

## Working on it

Needs Blood 0.0.28 (pinned in `package.blood`), Clang 16+ and [just](https://just.systems).
`just ci` runs `check`, `test` and `lint`; a change is done when all three pass.

- [docs/FINDINGS.md](docs/FINDINGS.md): what the toolchain really does, and how it was checked
- [docs/ENDPOINTS.md](docs/ENDPOINTS.md): the endpoint inventory
- [fixtures/](fixtures/README.md): what to add, and what to redact first
