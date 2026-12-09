[
  (block)
  (match_block)
  (port_list)
  (port_block)
  (parameters)
  (arguments)
  (type_parameters)
  (type_arguments)
  (field_declaration_list)
  (ordered_field_declaration_list)
  (enum_variant_list)
  (domain_body)
  (field_initializer_list)
  (array_expression)
  (tuple_expression)
  (tuple_type)
  (tuple_pattern)
  (struct_pattern)
  (use_list)
  (attribute_item)
] @indent.begin

; Continuation lines: an operand, or the message of an assertion, on a line of
; its own. Statements as a whole get no continuation indent, since it would add
; up with the blocks of an `else if` chain.
[
  (binary_expression)
  (assertion_statement)
] @indent.begin

(_
  "}" @indent.end)

(_
  ")" @indent.end)

(_
  "]" @indent.end)

(type_parameters
  ">" @indent.end)

(type_arguments
  ">" @indent.end)

[
  "}"
  ")"
  "]"
] @indent.branch

(type_parameters
  ">" @indent.branch)

(type_arguments
  ">" @indent.branch)

[
  (line_comment)
  (doc_comment)
  (string_literal)
] @indent.ignore

(block_comment) @indent.auto
