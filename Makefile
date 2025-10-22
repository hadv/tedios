.PHONY: build test clean install uninstall example

build:
	dune build

test:
	dune test

clean:
	dune clean

install:
	dune install

uninstall:
	dune uninstall

example:
	dune exec examples/basic_usage.exe

watch:
	dune build --watch

doc:
	dune build @doc

fmt:
	dune build @fmt --auto-promote

all: build test

