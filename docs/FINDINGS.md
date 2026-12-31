# Findings

Checked on 2026-12-31 against Blood 0.0.28 (`#de7e0ab5`, tag commit `c3b7430d145e`), Linux x86-64.
0.0.28 was still the newest tag.

"Test" means a test in this repository asserts it. "Run" means a throwaway program or test showed
it here. "Source" means read at the tag, not executed.

## The six facts

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 1 | `xml` is a token scanner plus a writer | holds, and the list of gaps is longer (below) | test: `xml_facts_tests.blood` |
| 2 | `Token.named` and `Token.attr` match the local name only | holds | test: `<evil:Envelope>` is `named("Envelope")` |
| 3 | TLS is 1.3 only, no client certificates, `tls.awslc` too | holds | run for `tls.Unaudited`; source for `tls.awslc` (`tls_shim.c` sets min and max to `TLS1_3_VERSION`) |
| 4 | `http.Client` refuses `http://` and private addresses by default | holds; a loopback proxy over `http://` needs both flags | run against local servers |
| 5 | `http.Client.Stub` exists | holds; it serves a 500 with its body and records requests | run |
| 6 | A package can declare its own derive | holds | run: a package-defined `@deriver` compiled and its derived function returned the field count |

### Fact 3, as observed

Local `openssl s_server`, private CA, `http.Client.Reactor` with both flags on:

| Server | Result |
|---|---|
| TLS 1.3 | 200 |
| TLS 1.2 only | `RequestError.Tls`, alert 70 (`protocol_version`) in `Phase.ServerHello` |
| TLS 1.3 requiring a client certificate | `RequestError.Tls`, alert 116 (`certificate_required`) in `Phase.Connected` |

## More the scanner leaves to us

Beyond the gaps the plan listed, it also:

- passes undefined entities and forbidden character references through, and `xml.decode` returns
  them verbatim. Unchecked, `&nope;` would turn into the text `&nope;`;
- accepts `a:b:c`, `:a`, `a:` and `p:1` as names, splitting at the last colon;
- reports a DOCTYPE as an ordinary `Declaration` token;
- ignores the declared encoding, so `encoding="ISO-8859-2"` is read as UTF-8;
- rejects a repeated attribute only when the qualified names are equal, not when two prefixes
  share a URI.

`ns.blood` handles all of these. The scanner itself does refuse bad UTF-8, `]]>` in text, `<` in
attribute values, and an XML declaration that is not at the start.

## What later milestones should know

- **"Was it sent?" has only a partial answer (M4).** `RequestError` `InvalidUrl`, `InvalidHeader`,
  `Insecure`, `PrivateAddress`, `Dns`, `Connect` and `Timeout { phase: .Connect }` mean nothing was
  sent. `Transport`, `BodyRead`, `Cancelled` and the other timeouts mean unknown. So does `Tls`: the missing client
  certificate above was reported after the handshake, when the request may already have gone out.
- **A TLS layer must be chosen (M4).** `http.Client.Reactor` and `.Live` need `tls.Tls`, which has
  no default. The choices are `tls.Unaudited` and `tls.awslc` (needs `allow_ffi`). Blood describes
  its own TLS as unaudited and not for production.
- **`http` widens the manifest (M4).** The dependency asks for `.Clock .Fs .Net .Process .Random
  .Scheduler` even though solomonar uses only the `http.Client` service, and it needs grants for
  `schedule`, `tls` and `tls.io`. `caps: []` holds only until then.
- **`ClientError.is_retryable` is not for us (M4, source).** It says yes to a 500 without looking
  at the method, and SOAP faults arrive as 500 on a POST.
- **`max_response_bytes` defaults to 8 MiB**, and `Limits.max_bytes` uses the same number. An
  oversized body fails `ResponseError.BodyTooLarge`, which carries the status.

## How the reader was checked

- Every document in the test corpus reads the same whole, cut in two at every byte, and fed one
  byte at a time; a property test does the same for random input.
- Compared with Python's expat on 1,000,000 generated documents (seeds 1-5; random fragments,
  well-formed trees and mutated trees): same events or both refuse. This
  found one bug, `&&amp;` being accepted, now fixed and tested. The harness is not in the repo.
- Five hostile 7-8 MB inputs (many small elements, 250 prefixes in scope, 250 attributes per tag,
  CRLF text, CDATA runs) each took under a second.

Deliberately stricter than XML 1.0: any DOCTYPE is refused, and only UTF-8 and US-ASCII are read.
An endpoint that answers in another encoding would need a decoder first.
