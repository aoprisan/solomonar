# numbers

Calls a public test service that spells out numbers. It is the first real server solomonar has talked to.

The service speaks TLS 1.2 only and Blood 1.3 only, so a TLS proxy such as
[Caddy](https://caddyserver.com) has to stand between them. The address is not in the repository.

```sh
SOAP_HOST=<host> caddy run --config examples/numbers/Caddyfile
blood run numbers.main -- http://127.0.0.1:18080/<path> 1.1 words 500
```

It prints `five hundred`. `1.2` picks the other SOAP version, `dollars 1234.56` the other operation.
