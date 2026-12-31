# Fixtures

One folder per endpoint, named by alias, holding its WSDL, XSDs and sample request/response pairs.

**This repository is public.** Leave the files of a private service out of it altogether. For any other,
redact before committing: hostnames, credentials, tokens, certificates, names, addresses, account
and meter numbers. Keep the bytes otherwise as received (encoding, BOM, line ends, prefixes); those
are what the tests are for, and `.gitattributes` stops Git from normalizing them.

`synthetic/` is not an endpoint: its messages were written by hand from the SOAP 1.1 and 1.2
specifications. They pin what the specifications say, not how any real server behaves. `meters.wsdl`,
`valves.wsdl` and `valves/` are made up too, for `tools/wsdl2blood`.
