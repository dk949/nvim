; Copy of nvim-treesitter (2d797b83) runtime/queries/c/injections.scm without the printf format string patterns.
; They take ~13 ms to compile and need the printf parser. Also used by C++ (inherits: c).

((preproc_arg) @injection.content
  (#set! injection.self))

((comment) @injection.content
  (#set! injection.language "comment"))

((comment) @injection.content
  (#match? @injection.content "/\\*!([a-zA-Z]+:)?re2c")
  (#set! injection.language "re2c"))

((comment) @injection.content
  (#lua-match? @injection.content "/[*/][!*/]<?[^a-zA-Z]")
  (#set! injection.language "doxygen"))
