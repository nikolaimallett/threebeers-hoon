> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/build-on-urbit/app-school-full-stack/9-final.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# 9. Summary

Summary and conclusion of the full-stack Urbit app tutorial with reference links for all covered topics including types, agents, JSON conversion, marks, Eyre, React frontend, and desk publishing.

That's it! We've built our agent and React front-end, put together a desk and published it. We hope this walkthrough has helped you see how all the pieces for together for building and distributing an app in Urbit.

The reference material for each section of this walkthrough is listed [below](#reference-material), the source code for our app is available [here](https://github.com/urbit/docs-examples/tree/main/journal-app), and it can be installed from `~pocwet/journal`.

In this guide we've built a separate React app for the front-end, but Hoon also has a native domain-specific language for composing HTML structures called Sail. Sail allows you to compose a front-end inside a Gall agent and serve it directly. See the [Sail guide](https://docs.urbit.org/hoon/sail.md) for details.

Along with `@urbit/http-api`, there's also the `@urbit/api` npm package, which contains a large number of helpful functions for dealing with Hoon data types and interacting with a number of agents - particularly those used by the Groups app. Its source code is [available here](https://github.com/urbit/js-http-api).

## Reference material <a href="#reference-material" id="reference-material"></a>

Here is the reference material for each section of this walkthrough.

### Types <a href="#types" id="types"></a>

* [App School `/sur` section](https://docs.urbit.org/build-on-urbit/app-school/7-sur-and-marks.md#sur) - This section of App School covers writing a `/sur` structure library for an agent.
* [Ordered map functions in `zuse.hoon`](https://github.com/urbit/urbit/blob/master/pkg/arvo/sys/zuse.hoon#L5284-L5688) - This section of `zuse.hoon` contains all the functions for working with `+mop`s, and is well commented.

### Agent <a href="#agent" id="agent"></a>

* [App School I](https://docs.urbit.org/build-on-urbit/app-school.md) - App School I covers all aspects of writing Gall agents in detail.
* [Ordered map functions in `zuse.hoon`](https://github.com/urbit/urbit/blob/master/pkg/arvo/sys/zuse.hoon#L5284-L5688) - This section of `zuse.hoon` contains all the functions for working with `+mop`s, and is well commented.
* [`/lib/agentio.hoon`](https://github.com/urbit/urbit/blob/master/pkg/base-dev/lib/agentio.hoon) - The agentio library in the `%base` desk contains a large number of useful functions which making writing Gall agents easier.

### JSON <a href="#json" id="json"></a>

* [The JSON Guide](https://docs.urbit.org/hoon/json-guide.md) - The stand-alone JSON guide covers JSON encoding/decoding in great detail.
* [The Zuse Reference](https://docs.urbit.org/hoon/zuse.md) - The `zuse.hoon` reference documents all JSON-related functions in detail.
* [`+enjs:format` reference](https://docs.urbit.org/hoon/zuse/2d_1-5.md#enjsformat) - This section of the `zuse.hoon` documentation covers all JSON encoding functions.
* [`+dejs:format` reference](https://docs.urbit.org/hoon/zuse/2d_6.md) - This section of the `zuse.hoon` documentation covers all JSON *decoding* functions.
* [Eyre Overview](https://docs.urbit.org/urbit-os/kernel/eyre.md) - This section of the Eyre vane documentation goes over the basic features of the Eyre vane.

### Marks <a href="#marks" id="marks"></a>

* [The Marks section of the Clay documentation](https://docs.urbit.org/urbit-os/kernel/clay/marks.md) - This section of the Clay vane documentation covers mark files comprehensively.
* [The mark file section of the Gall Guide](https://docs.urbit.org/build-on-urbit/app-school/7-sur-and-marks.md#mark-files) - This part of App School goes through the basics of mark files.
* [The JSON Guide](https://docs.urbit.org/hoon/json-guide.md) - This also covers writing mark files to convert to/from JSON.

### Eyre <a href="#eyre" id="eyre"></a>

* [The Eyre vane documentation](https://docs.urbit.org/urbit-os/kernel/eyre.md) - This section of the vane docs covers all aspects of Eyre.
* [Eyre External API Reference](https://docs.urbit.org/urbit-os/kernel/eyre/external-api-ref.md) - This section of the Eyre documentation contains reference material for Eyre's external API.
* [The Eyre Guide](https://docs.urbit.org/urbit-os/kernel/eyre/guide.md) - This section of the Eyre documentation walks through using Eyre's external API at a low level (using `curl`).

### React App Setup and Logic <a href="#react-app-setup-and-logic" id="react-app-setup-and-logic"></a>

* [HTTP API Guide](https://docs.urbit.org/build-on-urbit/tools/js-libs/http-api-guide.md) - Reference documentation for `@urbit/http-api`.
* [React app source code](https://github.com/urbit/docs-examples/tree/main/journal-app/ui) - The source code for the Journal app UI.
* [`@urbit/http-api` source code](https://github.com/urbit/js-http-api) - The source code for the `@urbit/http-api` NPM package.

### Desk and Glob <a href="#desk-and-glob" id="desk-and-glob"></a>

* [App publishing/distribution docs](https://docs.urbit.org/build-on-urbit/userspace/dist/software-distribution.md) - Documentation covering third party desk composition, publishing and distribution.
* [Glob documentation](https://docs.urbit.org/build-on-urbit/userspace/dist/glob.md) - Comprehensive documentation of handling front-end files.
* [Desk publishing guide](https://docs.urbit.org/build-on-urbit/userspace/dist/software-distribution.md) - A step-by-step guide to creating and publishing a desk.


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/build-on-urbit/app-school-full-stack/9-final.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
