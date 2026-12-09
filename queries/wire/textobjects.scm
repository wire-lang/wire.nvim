; Modules, pipelines and functions
(module_item
  body: (block
    .
    "{"
    _+ @function.inner
    "}")) @function.outer

(pipeline_item
  body: (block
    .
    "{"
    _+ @function.inner
    "}")) @function.outer

(function_item
  body: (block
    .
    "{"
    _+ @function.inner
    "}")) @function.outer

(extern_module_item) @function.outer

; Structs, enums, interfaces and domains
(struct_item
  body: (field_declaration_list
    .
    "{"
    _+ @class.inner
    "}")) @class.outer

(enum_item
  body: (enum_variant_list
    .
    "{"
    _+ @class.inner
    "}")) @class.outer

(interface_item
  body: (port_block
    .
    "{"
    _+ @class.inner
    "}")) @class.outer

(domain_item
  body: (domain_body
    .
    "{"
    _+ @class.inner
    "}")) @class.outer

; Conditionals
(if_expression) @conditional.outer

(if_expression
  condition: (_) @conditional.inner)

(if_expression
  consequence: (block
    .
    "{"
    _+ @conditional.inner
    "}"))

(else_clause
  (block
    .
    "{"
    _+ @conditional.inner
    "}"))

(match_expression) @conditional.outer

(match_arm
  value: (_) @conditional.inner)

; Loops
(for_statement
  body: (block
    .
    "{"
    _+ @loop.inner
    "}")) @loop.outer

; Blocks
(block
  .
  "{"
  _+ @block.inner
  "}") @block.outer

(comb_block) @block.outer

; Calls and instantiations
(call_expression) @call.outer

(call_expression
  arguments: (arguments
    .
    "("
    _+ @call.inner
    ")"))

; Returns
(return_statement
  (_)? @return.inner) @return.outer

; Statements
(block
  [
    (let_declaration)
    (reg_declaration)
    (mem_declaration)
    (const_item)
    (assignment_statement)
    (connect_statement)
    (expression_statement)
    (assertion_statement)
    (return_statement)
    (stage_statement)
    (for_statement)
    (comb_block)
  ] @statement.outer)

; Assignments
(let_declaration
  pattern: (_) @assignment.lhs
  value: (_) @assignment.rhs @assignment.inner) @assignment.outer

(reg_declaration
  name: (_) @assignment.lhs
  value: (_) @assignment.rhs @assignment.inner) @assignment.outer

(const_item
  name: (_) @assignment.lhs
  value: (_) @assignment.rhs @assignment.inner) @assignment.outer

(assignment_statement
  left: (_) @assignment.lhs
  right: (_) @assignment.rhs @assignment.inner) @assignment.outer

(connect_statement
  left: (_) @assignment.lhs
  right: (_) @assignment.rhs @assignment.inner) @assignment.outer

; Comments
[
  (line_comment)
  (block_comment)
  (doc_comment)
] @comment.outer

; Parameters: the elements of comma-separated lists. The outer object takes
; the comma before the element, or the one after the first element.

(parameters
  "," @parameter.outer
  .
  (parameter) @parameter.inner @parameter.outer)

(parameters
  .
  (parameter) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(port_list
  "," @parameter.outer
  .
  (port) @parameter.inner @parameter.outer)

(port_list
  .
  (port) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(port_block
  "," @parameter.outer
  .
  (port) @parameter.inner @parameter.outer)

(port_block
  .
  (port) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(arguments
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(arguments
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(type_parameters
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(type_parameters
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(type_arguments
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(type_arguments
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(tuple_expression
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(tuple_expression
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(tuple_type
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(tuple_type
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(tuple_pattern
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(tuple_pattern
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(array_expression
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(array_expression
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(field_declaration_list
  "," @parameter.outer
  .
  (field_declaration) @parameter.inner @parameter.outer)

(field_declaration_list
  .
  (field_declaration) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(field_initializer_list
  "," @parameter.outer
  .
  (field_initializer) @parameter.inner @parameter.outer)

(field_initializer_list
  .
  (field_initializer) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(enum_variant_list
  "," @parameter.outer
  .
  (enum_variant) @parameter.inner @parameter.outer)

(enum_variant_list
  .
  (enum_variant) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(use_list
  "," @parameter.outer
  .
  (_) @parameter.inner @parameter.outer)

(use_list
  .
  (_) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)
