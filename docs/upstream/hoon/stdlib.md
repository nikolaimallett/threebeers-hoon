> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/hoon/stdlib.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Standard Library

Reference documentation for the Hoon standard library, organized by layer from basic arithmetic to advanced compiler operations and text processing.

Comprehensive documentation for the Hoon standard library.

The Hoon standard library provides a complete suite of functions for working with the fundamental data types and operations in Hoon. These functions are organized into numbered sections based on their purpose and the types they operate on. The numbering corresponds to the layer structure in `/sys/hoon.hoon`.

## Layer 1: Basic Operations <a href="#layer-1-basic-operations" id="layer-1-basic-operations"></a>

* [1a: Basic Arithmetic](https://docs.urbit.org/hoon/stdlib/1a.md) - Unsigned arithmetic operations including addition, subtraction, multiplication, division, and comparison functions.
* [1b: Tree Addressing](https://docs.urbit.org/hoon/stdlib/1b.md) - Functions for addressing and navigating tree structures using Nock's tree addressing scheme.
* [1c: Containers](https://docs.urbit.org/hoon/stdlib/1c.md) - Fundamental container types and molds including `+pair`, `+list`, `+unit`, `+tree`, `+gate`, and other essential type definitions.

## Layer 2: Data Structures and Operations <a href="#layer-2-data-structures-and-operations" id="layer-2-data-structures-and-operations"></a>

### Unit and List Operations <a href="#unit-and-list-operations" id="unit-and-list-operations"></a>

* [2a: Unit Logic](https://docs.urbit.org/hoon/stdlib/2a.md) - Functions for working with units (optional values).
* [2b: List Logic](https://docs.urbit.org/hoon/stdlib/2b.md) - List manipulation functions.

### Bit and Logic Operations <a href="#bit-and-logic-operations" id="bit-and-logic-operations"></a>

* [2c: Bit Arithmetic](https://docs.urbit.org/hoon/stdlib/2c.md) - Functions for assembling, disassembling, and manipulating `$atom`s at the bit level.
* [2d: Bit Logic](https://docs.urbit.org/hoon/stdlib/2d.md) - Bitwise logical operations including binary AND, OR, XOR, and bit manipulation.
* [2e: Insecure Hashing](https://docs.urbit.org/hoon/stdlib/2e.md) - Non-cryptographic hash functions including MurmurHash and other fast hashing algorithms.
* [2f: Noun Ordering](https://docs.urbit.org/hoon/stdlib/2f.md) - Functions for ordering and comparing `$noun`s.
* [2g: Unsigned Powers](https://docs.urbit.org/hoon/stdlib/2g.md) - Exponentiation and power-related operations for unsigned integers.

### Container Data Structures <a href="#container-data-structures" id="container-data-structures"></a>

* [2h: Set Logic](https://docs.urbit.org/hoon/stdlib/2h.md) - Set data structure operations including union, intersection, difference, and membership testing.
* [2i: Map Logic](https://docs.urbit.org/hoon/stdlib/2i.md) - Functions for working with key-value maps, including insertion, deletion, lookup, and map transformations.
* [2j: Jar and Jug Logic](https://docs.urbit.org/hoon/stdlib/2j.md) - Operations for jar (map of lists) and jug (map of sets) data structures.
* [2k: Queue Logic](https://docs.urbit.org/hoon/stdlib/2k.md) - Queue data structure operations for first-in, first-out data handling.
* [2l: Container from Container](https://docs.urbit.org/hoon/stdlib/2l.md) - Functions for transforming one container type into another.
* [2m: Container from Noun](https://docs.urbit.org/hoon/stdlib/2m.md) - Functions for creating containers from raw `$noun` data.
* [2n: Functional Hacks](https://docs.urbit.org/hoon/stdlib/2n.md) - Utility functions and functional programming helpers.
* [2o: Normalizing Containers](https://docs.urbit.org/hoon/stdlib/2o.md) - Additional container types and operations.
* [2p: Serialization](https://docs.urbit.org/hoon/stdlib/2p.md) - Functions for serializing and deserializing data structures.
* [2q: Molds and Mold-builders](https://docs.urbit.org/hoon/stdlib/2q.md) - Type construction and validation functions for creating and working with Hoon types.

## Layer 3: Advanced Operations <a href="#layer-3-advanced-operations" id="layer-3-advanced-operations"></a>

* [3a: Signed and Modular Arithmetic](https://docs.urbit.org/hoon/stdlib/3a.md) - Signed integer arithmetic and modular arithmetic operations.
* [3b: Floating Point](https://docs.urbit.org/hoon/stdlib/3b.md) - Floating-point arithmetic operations.
* [3c: Urbit Time](https://docs.urbit.org/hoon/stdlib/3c.md) - Time and date manipulation functions specific to Urbit's `@da` datetime format.
* [3d: SHA Hash Family](https://docs.urbit.org/hoon/stdlib/3d.md) - Cryptographic hash functions from the SHA family.
* [3e: AES Encryption](https://docs.urbit.org/hoon/stdlib/3e.md) - Advanced Encryption Standard functions (removed from current stdlib).
* [3f: Scrambling](https://docs.urbit.org/hoon/stdlib/3f.md) - Functions for data scrambling, obfuscation, and pseudo-random transformations.
* [3g: Molds and Mold-builders](https://docs.urbit.org/hoon/stdlib/3g.md) - Advanced type system operations and mold construction utilities.

## Layer 4: Text Processing and I/O <a href="#layer-4-text-processing-and-io" id="layer-4-text-processing-and-io"></a>

* [4a: Exotic Bases](https://docs.urbit.org/hoon/stdlib/4a.md) - Functions for converting between different number bases and representations.
* [4b: Text Processing](https://docs.urbit.org/hoon/stdlib/4b.md) - String and text manipulation functions including parsing and formatting.
* [4c: Tank Printer](https://docs.urbit.org/hoon/stdlib/4c.md) - Pretty-printing functions for structured output and debugging.
* [4d: Parsing (Tracing)](https://docs.urbit.org/hoon/stdlib/4d.md) - Parsing utilities with tracing support for debugging parser errors.
* [4e: Parsing (Combinators)](https://docs.urbit.org/hoon/stdlib/4e.md) - Parser combinator functions for building complex parsers.
* [4f: Parsing (Rule Builders)](https://docs.urbit.org/hoon/stdlib/4f.md) - Functions for building parsing rules and grammar definitions.
* [4g: Parsing (Outside Caller)](https://docs.urbit.org/hoon/stdlib/4g.md) - Interface functions for calling parsers from external code.
* [4h: Parsing (ASCII Glyphs)](https://docs.urbit.org/hoon/stdlib/4h.md) - Parsers for ASCII characters and common text symbols.
* [4i: Parsing (Useful Idioms)](https://docs.urbit.org/hoon/stdlib/4i.md) - Common parsing patterns and idiomatic parser constructions.
* [4j: Parsing (Bases and Base Digits)](https://docs.urbit.org/hoon/stdlib/4j.md) - Parsers for numbers in various bases and digit representations.
* [4k: Atom Printing](https://docs.urbit.org/hoon/stdlib/4k.md) - Functions for converting `$atom`s to various textual representations.
* [4l: Atom Parsing](https://docs.urbit.org/hoon/stdlib/4l.md) - Functions for parsing text into `$atom`s with various auras.
* [4m: Formatting Functions](https://docs.urbit.org/hoon/stdlib/4m.md) - Text formatting and pretty-printing utilities.
* [4n: Virtualization](https://docs.urbit.org/hoon/stdlib/4n.md) - Virtualization and abstraction utilities for code execution.
* [4o: Molds and Mold-builders](https://docs.urbit.org/hoon/stdlib/4o.md) - Advanced mold operations and type system utilities for complex type manipulation.

## Layer 5: Compiler and System Operations <a href="#layer-5-compiler-and-system-operations" id="layer-5-compiler-and-system-operations"></a>

* [5a: Compiler Utilities](https://docs.urbit.org/hoon/stdlib/5a.md) - Utilities and helper functions used by the Hoon compiler.
* [5b: Macro Expansion](https://docs.urbit.org/hoon/stdlib/5b.md) - Functions for macro expansion and code transformation.
* [5c: Compiler Backend](https://docs.urbit.org/hoon/stdlib/5c.md) - Backend compilation functions and code generation utilities.
* [5d: Parser](https://docs.urbit.org/hoon/stdlib/5d.md) - Core parsing functions for the Hoon language syntax.
* [5e: Molds and Mold-builders](https://docs.urbit.org/hoon/stdlib/5e.md) - System-level type operations and mold construction.
* [5f: Profiling Support](https://docs.urbit.org/hoon/stdlib/5f.md) - Profiling tools and debugging utilities for performance analysis.


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/hoon/stdlib.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
