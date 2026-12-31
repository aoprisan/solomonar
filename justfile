# `blood` normally lives in ~/.blood/bin; the toolchain version is pinned in workspace.blood.
export PATH := env("HOME") / ".blood/bin" + ":" + env("PATH")

default: ci

# Type-check everything and show every diagnostic.
check:
    blood check --all-errors

test *ARGS:
    blood test {{ARGS}}

lint:
    blood lint

# The definition of done.
ci: check test lint
