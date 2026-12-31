# Endpoints

Phase 0 is blocked: `fixtures/` holds no WSDL, XSD or sample messages yet, so nothing below is
filled in. Use an alias for each endpoint, never its real URL.

| Endpoint | SOAP version | Style (doc/literal, rpc) | Auth | TLS versions | mTLS | WS-Addressing | Signed or encrypted | MTOM | XSD features used |
|---|---|---|---|---|---|---|---|---|---|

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
