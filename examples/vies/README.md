# vies

Asks the test version of VIES, the European Commission's VAT number check. Its WSDL lists a number for
every answer it can give: `100` is valid, `200` is not, `201` and up are errors.

```sh
blood run vies.main -- <url> DE 100
blood run vies.main -- <url> DE 100 "John Doe"
```

The server speaks TLS 1.3, so no proxy is needed. The address is not in the repository.
