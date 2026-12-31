# Endpoints

Phase 0 is still open: no WSDL, XSD or sample message of an endpoint this library is meant for has
arrived yet. `numbers` and `vies-test` are public test services, used by the programs in
`examples/`. Use an alias for each
endpoint, never its real URL.

| Endpoint | SOAP version | Style (doc/literal, rpc) | Auth | TLS versions | mTLS | WS-Addressing | Signed or encrypted | MTOM | XSD features used |
|---|---|---|---|---|---|---|---|---|---|
| `numbers` | 1.1 and 1.2 | doc/literal, wrapped | none | 1.2 only | no | no | no | no | sequence, unsignedLong, decimal, string |
| `vies-test` | 1.1 | doc/literal, wrapped | none | 1.2 and 1.3 | no | no | no | no | sequence, optional and nillable, date, boolean, enumeration, pattern |

`numbers` needs a local TLS proxy, because Blood speaks TLS 1.3 only; everything else about it is in
scope.

A WSDL and its XSDs answer the version, style, WS-Addressing and XSD columns, and signing or MTOM
when it carries WS-Policy. Sample messages confirm them. TLS versions and mTLS are not in a WSDL:
they need the operator's documentation or a probe, for example
`openssl s_client -connect HOST:443 -tls1_3`.

## How an endpoint is sorted

| Finding | v0.1 |
|---|---|
| SOAP 1.1 or 1.2, doc/literal, TLS 1.3, HTTP Basic or UsernameToken | served directly |
| TLS 1.2 or older only, or a client certificate | needs a local TLS proxy |
| rpc/encoded, MTOM, signature, encryption, required WS-Addressing | out of scope |
