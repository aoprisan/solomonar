# soapserver

A SOAP server for tests, with one made-up service, [service.wsdl](service.wsdl). It is not part of the
library, listens on loopback only, and has its password in its source.

```bash
blood run soapserver.main -- 8080
```

```bash
blood run soapserver.main -- 8443 certificate.pem key.pem
```

The second form speaks TLS 1.3, for `localhost`. The certificate must not be a certificate authority's own.

The path says how to log in and what happens then: `/token/ok`, `/open/cut`.

| Login | What is checked |
|---|---|
| `open` | nothing |
| `basic` | HTTP Basic |
| `token` | `wsse:Security` with a Timestamp of now and a UsernameToken, its password as text or as a digest. A nonce works once. The reply has a Timestamp too, marked `mustUnderstand` |
| `header` | the service's own `Login` header |

The user is `ana` and the password `r&d <și>`, picked for what needs escaping and for UTF-8.

| Behaviour | What comes back |
|---|---|
| `ok` | the reading |
| `fault` | a server fault |
| `html` | an error page under status 503 |
| `error-status` | the reading, under status 500 |
| `other-version` | the reading, in the other SOAP version |
| `unknown-header` | a header that has to be understood and is not known |
| `signed` | a Timestamp and a signature, which the client must not pass over |
| `malformed` | a missing end tag |
| `latin1` | a claim to be ISO-8859-1 |
| `slow` | the reading, after 1.5 seconds |
| `cut` | half of the reading, then the connection ends |
| `hang-up` | no answer at all |
| `big` | 3 MB |

It takes one `POST` with a `Content-Length` per connection, and one connection at a time. The tests make
their certificate with the `openssl` program, which has to be installed.

The login checks use nothing of the library's security code but the names of the namespaces, and replies and faults are written as text. The
XML reader is the library's.
