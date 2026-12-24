> For the complete documentation index, see [llms.txt](https://docs.urbit.org/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://docs.urbit.org/hoon/sets.md). Agents can also search and read this documentation through its [MCP server](https://docs.urbit.org/~gitbook/mcp).

# Sets

Guide to working with sets in Hoon. Set creation, membership testing, and set operations like union, intersection, and difference.

While the developer documentation on `$set`s and the `+in` core is comprehensive, it is organized alphabetically which can make it difficult to see what's going on with set relations. This article will describe [set identities and relations](https://en.wikipedia.org/wiki/List_of_set_identities_and_relations) through the Hoon standard library.

A `$set` is a tree with a particular internal order based on the hash of the value. This tends to balance the values and make lookup and access more efficient over large sets.

## Set Creation & Membership <a href="#set-creation-membership" id="set-creation-membership"></a>

### Define a Set <a href="#define-a-set" id="define-a-set"></a>

![](https://media.urbit.org/docs/hoon-syntax/set-identity.png)

[`+silt`](https://docs.urbit.org/hoon/stdlib/2l.md#silt) produces a `$set` from a `$list`.

```
> `(set @tas)`(silt `(list @tas)`~[%a %b %c %a])
{%b %a %c}
```

### Add Members <a href="#add-members" id="add-members"></a>

![](https://media.urbit.org/docs/hoon-syntax/set-addition.png)

[`+put:in`](https://docs.urbit.org/hoon/stdlib/2h.md#putin) adds an element *x* to a set *A*.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  `(set @tas)`(~(put in a) %d)
{%b %d %a %c}
```

[`+gas:in`](https://docs.urbit.org/hoon/stdlib/2h.md#gasin) adds each element *x*, *y*, *z* of a list to a set *A*.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  =/  b  `(list @tas)`~[%d %e %f]
  `(set @tas)`(~(gas in a) b)
{%e %b %d %f %a %c}
```

### Remove Members <a href="#remove-members" id="remove-members"></a>

![](https://media.urbit.org/docs/hoon-syntax/set-deletion.png)

[`+del:in`](https://docs.urbit.org/hoon/stdlib/2h.md#delin) removes an element *x* from a set *A*.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c %d])
  `(set @tas)`(~(del in a) %d)
{%b %a %c}
```

### Membership <a href="#membership" id="membership"></a>

![](https://media.urbit.org/docs/hoon-syntax/set-membership.png)

[`+has:in`](https://docs.urbit.org/hoon/stdlib/2h.md#hasin) checks if an element *x* is in a set *A*.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  (~(has in a) %a)
%.y

> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  (~(has in a) %d)
%.n
```

### Size <a href="#size" id="size"></a>

[`+wyt:in`](https://docs.urbit.org/hoon/stdlib/2h.md#wytin) produces the number of elements in *A* as an atom (width).

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  ~(wyt in a)
3
```

### Export as List <a href="#export-as-list" id="export-as-list"></a>

[`+tap:in`](https://docs.urbit.org/hoon/stdlib/2h.md#tapin) produces the elements of set *A* as a `$list`. The order is the same as a depth-first search of the `$set`'s representation as a `$tree`, reversed.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  ~(tap in a)
~[%c %a %b]

> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
    =/  b  `(list @tas)`~[%d %e %f]
    ~(tap in `(set @tas)`(~(gas in a) b))
~[%c %a %f %d %b %e]
```

## Set Relations <a href="#set-relations" id="set-relations"></a>

First we consider the elementary operations between two sets.

### Union (*A* ∪ *B*) <a href="#union-a-b" id="union-a-b"></a>

$$
A \cup B \equiv { x : x \in A \text{ or } x \in B }
$$

![](https://media.urbit.org/docs/hoon-syntax/set-union.png)

[`+uni:in`](https://docs.urbit.org/hoon/stdlib/2h.md#uniin) produces a set containing all values from *A* or *B*. The types of *A* and *B* must match.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  =/  b  `(set @tas)`(silt `(list @tas)`~[%c %d %e])
  `(set @tas)`(~(uni in a) b)
{%e %b %d %a %c}
```

### Intersection (*A* ∩ *B*) <a href="#intersection-a-b" id="intersection-a-b"></a>

$$
A \cap B \equiv { x : x \in A \text{ and } x \in B }
$$

![](https://media.urbit.org/docs/hoon-syntax/set-intersection.png)

[`+int:in`](https://docs.urbit.org/hoon/stdlib/2h.md#intin) produces a set containing all values from *A* and *B*. The types of *A* and *B* must match.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  =/  b  `(set @tas)`(silt `(list @tas)`~[%c %d %e])
  `(set @tas)`(~(int in a) b)
{%c}
```

If two sets are disjoint, then their intersection is ∅.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  =/  b  `(set @tas)`(silt `(list @tas)`~[%d %e %f])
  `(set @tas)`(~(int in a) b)
{}
```

### Complement (*Aꟲ*) <a href="#complement-a" id="complement-a"></a>

$$
A^{\textrm{C}} = X \backslash A \equiv {x \in X; x \notin A}
$$

![](https://media.urbit.org/docs/hoon-syntax/set-complement.png)

The complement of a set *A*, *Aꟲ*, may be found using [`+dif`](https://docs.urbit.org/hoon/stdlib/2h.md#difin) (difference).

For instance, if *X* = {*a*, *b*, *c*, *d*} and A = {*c*, *d*}, then *Aꟲ* = {*a*, *b*}.

```
> =/  x  `(set @tas)`(silt `(list @tas)`~[%a %b %c %d])
  =/  a  `(set @tas)`(silt `(list @tas)`~[%c %d])
  `(set @tas)`(~(dif in x) a)
{%b %a}
```

### Symmetric Difference (*A* Δ *B*) <a href="#symmetric-difference-a-b" id="symmetric-difference-a-b"></a>

$$
A \bigtriangleup B \equiv {x : x \text{ belongs to exactly one of } A \text{ and } B}
$$

![](https://media.urbit.org/docs/hoon-syntax/set-symmetric-difference.png)

The symmetric difference of two sets *A* and *B* consists of those elements in exactly one of the sets. Use `+uni:in` with `+dif:in` to identify this set.

For instance, if *A* = {*a*, *b*, *c*} and *B* = {*c*, *d*, *e*}, then *A* Δ *B* = {*a*, *b*, *d*, *e*}.

```hoon
=/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
=/  b  `(set @tas)`(silt `(list @tas)`~[%c %d %e])
=/  lhs  (~(dif in a) b)
=/  rhs  (~(dif in b) a)
`(set @tas)`(~(uni in lhs) rhs)
```

## Set Operations <a href="#set-operations" id="set-operations"></a>

### Logical `AND` (∧) <a href="#logical-and" id="logical-and"></a>

[`+all:in`](https://docs.urbit.org/hoon/stdlib/2h.md#allin) computes the logical `AND` on every element in set *A* against a logical function *f*, producing a flag.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  (~(all in a) (curr gth 32))
%.y
```

### Logical `OR` (∨) <a href="#logical-or" id="logical-or"></a>

[`+any:in`](https://docs.urbit.org/hoon/stdlib/2h.md#anyin) computes the logical `OR` on every element in set *A* against a logical function *f*, producing a flag.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  (~(any in a) (curr gth 32))
%.y
```

### Operate with Function <a href="#operate-with-function" id="operate-with-function"></a>

[`+run:in`](https://docs.urbit.org/hoon/stdlib/2h.md#runin) applies a function *f* to every member of set *A*.

```
> =/  a  `(set @tas)`(silt `(list @tas)`~[%a %b %c])
  (~(run in a) @ud)
{98 97 99}
```

### Accumulate with Function <a href="#accumulate-with-function" id="accumulate-with-function"></a>

[`+rep:in`](https://docs.urbit.org/hoon/stdlib/2h.md#repin) applies a binary function *f* to every member of set *A* and accumulates the result.

```
=/  a  `(set @ud)`(silt `(list @ud)`~[1 2 3 4 5])
    (~(rep in a) mul)
b=120
```

While there are a few other set functions in `+in`, they are largely concerned with internal operations such as consistency checking.


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://docs.urbit.org/hoon/sets.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
