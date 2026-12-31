# Fixtures

One folder per endpoint, named by alias, holding its WSDL, XSDs and sample request/response pairs.

Redact before committing: hostnames, credentials, tokens, certificates, names, addresses, account
and meter numbers. Keep the bytes otherwise as received (encoding, BOM, line ends, prefixes); those
are what the tests are for, and `.gitattributes` stops Git from normalizing them.
