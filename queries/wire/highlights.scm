; Where patterns capture the same node, the later one wins, so the general
; captures come first and the specific ones after.

(identifier) @variable

(field_identifier) @variable.member

; -------- Comments

(line_comment) @comment @spell

(block_comment) @comment @spell

(doc_comment) @comment.documentation @spell

; -------- Literals

(integer_literal) @number

(bit_pattern) @number

(boolean_literal) @boolean

(string_literal) @string

(escape_sequence) @string.escape

(dontcare) @constant.builtin

(wildcard_pattern) @character.special

(inferred_argument) @character.special

; -------- Types

(type_identifier) @type

((type_identifier) @type.builtin
  (#any-of? @type.builtin "bool" "u" "s" "Index" "clock" "reset" "int" "uint" "str"))

(type_item
  name: (type_identifier) @type.definition)

; -------- Identifiers by shape

; WIDTH, DEPTH
((identifier) @constant
  (#match? @constant "^[A-Z][A-Z0-9_]*$"))

; Op in Op::Add, Counter in Counter::<8>(..), Stream in `use std::stream::Stream`.
((scoped_identifier
  path: (identifier) @type)
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

((scoped_type_identifier
  path: (identifier) @type)
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

((generic_function
  function: (identifier) @type)
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

((call_expression
  function: (identifier) @type)
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

((use_list
  (identifier) @type)
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

; WIDTH in u<WIDTH>. A single capital, as in Pair<T>, stays a type.
((type_identifier) @constant
  (#match? @constant "^[A-Z][A-Z0-9_]+$"))

; Op::Add, Instr::Imm(..), Instr::Alu { .. }: enum variants.
(struct_expression
  name: (scoped_type_identifier
    path: (identifier) @_enum
    name: (type_identifier) @constructor)
  (#match? @_enum "^[A-Z]"))

((scoped_identifier
  path: (_)
  name: (identifier) @constructor)
  (#match? @constructor "^[A-Z]")
  (#not-match? @constructor "^[A-Z][A-Z0-9_]*$"))

((enum_variant
  name: (identifier) @constructor)
  (#not-match? @constructor "^[A-Z][A-Z0-9_]*$"))

; Stream in `use std::stream::Stream` is an item, not a variant.
((use_declaration
  argument: (scoped_identifier
    name: (identifier) @type))
  (#match? @type "^[A-Z]")
  (#not-match? @type "^[A-Z][A-Z0-9_]*$"))

; std::stream: lowercase path segments are modules.
((scoped_identifier
  path: (identifier) @module)
  (#match? @module "^[a-z_]"))

((scoped_type_identifier
  path: (identifier) @module)
  (#match? @module "^[a-z_]"))

((scoped_use_list
  path: (identifier) @module)
  (#match? @module "^[a-z_]"))

((use_wildcard
  (identifier) @module)
  (#match? @module "^[a-z_]"))

((scoped_identifier
  path: (scoped_identifier
    name: (identifier) @module))
  (#match? @module "^[a-z_]"))

((scoped_type_identifier
  path: (scoped_identifier
    name: (identifier) @module))
  (#match? @module "^[a-z_]"))

((scoped_use_list
  path: (scoped_identifier
    name: (identifier) @module))
  (#match? @module "^[a-z_]"))

((use_wildcard
  (scoped_identifier
    name: (identifier) @module))
  (#match? @module "^[a-z_]"))

; -------- Functions

((function_item
  name: (identifier) @function)
  (#match? @function "^[a-z_]"))

((pipeline_item
  name: (identifier) @function)
  (#match? @function "^[a-z_]"))

((call_expression
  function: (identifier) @function.call)
  (#match? @function.call "^[a-z_]"))

((call_expression
  function: (scoped_identifier
    name: (identifier) @function.call))
  (#match? @function.call "^[a-z_]"))

((generic_function
  function: (identifier) @function.call)
  (#match? @function.call "^[a-z_]"))

((generic_function
  function: (scoped_identifier
    name: (identifier) @function.call))
  (#match? @function.call "^[a-z_]"))

(call_expression
  function: (field_expression
    field: (field_identifier) @function.method.call))

(generic_function
  function: (field_expression
    field: (field_identifier) @function.method.call))

; -------- Parameters, ports and fields

((parameter
  name: (identifier) @variable.parameter)
  (#match? @variable.parameter "^[a-z_]"))

((port
  name: (identifier) @variable.parameter)
  (#match? @variable.parameter "^[a-z_]"))

((named_argument
  name: (identifier) @variable.parameter)
  (#match? @variable.parameter "^[a-z_]"))

(domain_property
  name: (field_identifier) @property)

; -------- Attributes

(attribute
  name: (identifier) @attribute)

(attribute
  name: (scoped_identifier
    name: (identifier) @attribute))

; -------- Keywords

[
  "let"
  "reg"
  "mem"
  "comb"
  "stage"
  "latency"
  "clock"
  "reset"
  "sync"
  "async"
  "high"
  "low"
  "none"
] @keyword

[
  "fn"
  "module"
  "pipeline"
] @keyword.function

[
  "type"
  "domain"
  "struct"
  "enum"
  "interface"
] @keyword.type

[
  "const"
  "extern"
  "flip"
  "in"
  "out"
  "inout"
] @keyword.modifier

(visibility) @keyword.modifier

"as" @keyword.operator

"use" @keyword.import

"return" @keyword.return

"for" @keyword.repeat

(for_statement
  "in" @keyword.repeat)

[
  "if"
  "else"
  "match"
] @keyword.conditional

[
  "assert"
  "assume"
  "cover"
] @keyword.debug

; -------- Operators

[
  "="
  "=="
  "!="
  "<="
  ">="
  "||"
  "&&"
  "|"
  "^"
  "&"
  "<<"
  ">>"
  "++"
  "+"
  "-"
  "+%"
  "-%"
  "*"
  "*%"
  "/"
  "%"
  "!"
  "<>"
  ".."
  "..="
  "=>"
  "->"
] @operator

(binary_expression
  operator: [
    "<"
    ">"
  ] @operator)

; -------- Punctuation

[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

(type_arguments
  [
    "<"
    ">"
  ] @punctuation.bracket)

(type_parameters
  [
    "<"
    ">"
  ] @punctuation.bracket)

[
  ","
  ";"
  ":"
  "::"
  "."
] @punctuation.delimiter

[
  "#"
  "@"
] @punctuation.special
