> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/build-on-urbit/tools/links.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Useful Links

Curated collection of external Urbit development resources including app repositories, Hoon libraries, JavaScript packages, documentation sites, and development tools.

A collection of links to external tools, libraries, app repos, and documentation.

## App Repos <a href="#app-repos" id="app-repos"></a>

[Autoprop](https://github.com/urbit/urbit/tree/develop/pkg/autoprop) - automatically build pills.

[Citadel](https://github.com/ryjm/citadel) - desk management on Urbit.

[Deskjam](https://github.com/tinnus-napbus/deskjam) - import and export desks.

[Docs](https://github.com/tinnus-napbus/docs-app) - include documentation with your app.

[Emissary](https://github.com/sigilante/emissary) - allow a star to designate a planet as its representative.

[Herd](https://github.com/midsum-salrux/herd) - desk dependency management.

[Paldev Suite](https://github.com/Fang-/suite) - apps and libraries by \~paldev including Pals and Rumors.

## External Docs <a href="#external-docs" id="external-docs"></a>

[GroundSeg Docs](https://manual.groundseg.app/) - documentation for GroundSeg by Native Planet.

## Hoon Libraries <a href="#hoon-libraries" id="hoon-libraries"></a>

[John](https://github.com/litlep-nibbyt/john) - automatic JSON reparsing.

[/lib/string](https://github.com/sigilante/string) - a string library for mortals.

[Manx Utils](https://github.com/tinnus-napbus/manx-utils) - tools for working with XML structures.

[Mast](https://github.com/R-JG/mast) - a library for building fully dynamic Sail front-ends.

[Paldev Suite](https://github.com/Fang-/suite) - apps and libraries by \~paldev including Rudder & Gossip.

[Regex](https://github.com/lynko/re.hoon) - an implementation of POSIX extended regular expressions.

[Saloon](https://github.com/sigilante/saloon) - transcendental and algebraic functions in Hoon (WIP).

[Yard](https://github.com/urbit/yard) - helpful utilities for app development.

## JS Libraries <a href="#js-libraries" id="js-libraries"></a>

[create-landscape-app](https://github.com/urbit/create-landscape-app) - get started building an Urbit app.

[HTTP API](https://github.com/urbit/js-http-api) - connect to an Urbit ship via a JS application.

[nockjs](https://github.com/urbit/nockjs) - A JS implementation of Nock, plus some useful functions.

[sigil-js](https://github.com/urbit/sigil-js) - A library for generating sigil profile pictures from `@p`s.

[urbit-ob](https://github.com/urbit/urbit-ob) - Utilities for Hoon-style atom printing and conversion.

## Other Languages <a href="#other-languages" id="other-languages"></a>

[go-urbit](https://github.com/stephenlacy/go-urbit/) - Golang Urbit interface over Ames.

[pynoun](https://github.com/urbit/tools) - jam and cue nouns into Python data types.

## Other Tools <a href="#other-tools" id="other-tools"></a>

[Bridge](https://github.com/urbit/bridge) - an application for interacting with Azimuth.

[Click](https://github.com/urbit/tools) - bash thin client that runs threads.

[GroundSeg](https://github.com/Native-Planet/GroundSeg) - a tool for managing Urbit instances.


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/build-on-urbit/tools/links.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
