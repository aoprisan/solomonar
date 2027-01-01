# soapserver

A SOAP server for tests, as a library. A program gives it a `Service`: which operations there are, how a
caller has to log in, and what is answered. solomonar itself does not use it.

- [meters](../meters/main.blood): a made-up service written by hand, which the client is tested against.
- [valves](../valves/main.blood): one written by [wsdl2blood](../wsdl2blood/README.md) and left as it was.

```bash
blood run meters.main -- 8080
```

```bash
blood run meters.main -- 8443 certificate.pem key.pem
```

The second form speaks TLS 1.3, for `localhost`. The certificate must not be a certificate authority's own.
The server listens on loopback only.

**Finding the operation:** the element in the Body, the SOAP version and the action all have to fit. Where two
operations share these, their headers decide.

**Logins:** none, HTTP Basic, or a `wsse:Security` header with a Timestamp of now and a UsernameToken, its
password as text or as a digest. A nonce works once. After a UsernameToken the reply has a Timestamp too, marked
`mustUnderstand`. A header of the service's own has to be there, and its content is up to the service.

**Bad behaviour:** the last step of the path asks for it, as in `/any/path/cut`.

| Behaviour | What comes back |
|---|---|
| `ok` | the reply |
| `fault` | a server fault, with the first declared one in its detail if the service says how |
| `html` | an error page under status 503 |
| `error-status` | the reply, under status 500 |
| `other-version` | the reply, in the other SOAP version |
| `unknown-header` | a header that has to be understood and is not known |
| `signed` | a Timestamp and a signature, which the client must not pass over |
| `malformed` | a missing end tag |
| `latin1` | the reply in ISO-8859-1 |
| `wrong-charset` | the reply in UTF-8, with a claim to be in ISO-8859-1 |
| `slow` | the reply, after 1.5 seconds |
| `cut` | half of the reply, then the connection ends |
| `hang-up` | no answer at all |
| `big` | 3 MB |

It takes one `POST` with a `Content-Length` per connection, and one connection at a time. The tests of `meters`
make their certificate with the `openssl` program, which has to be installed.

The login checks use nothing of the library's security code but the names of the namespaces, and faults and
envelopes are written as text. The XML reader is the library's.
