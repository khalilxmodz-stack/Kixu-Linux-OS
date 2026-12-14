if exists("b:current_syntax")
  finish
endif

" HolyC syntax for Kixu Vim.
syn keyword holycType U0 I8 U8 I16 U16 I32 U32 I64 U64 F32 F64 Bool
syn keyword holycStatement if else for while do switch case default break continue return goto
syn keyword holycStorage extern static const volatile public
syn keyword holycFunction Main Print StrCmp MStrPrint
syn match holycNumber "\<\d\+\(\.\d\+\)\?\([eE][+-]\?\d\+\)\?\>"
syn region holycString start=+"+ skip=+\\.+ end=+"+
syn region holycChar start=+'+ skip=+\\.+ end=+'+
syn match holycComment "//.*$"
syn region holycComment start="/\*" end="\*/"
syn keyword holycTodo TODO FIXME XXX contained

hi def link holycType Type
hi def link holycStatement Statement
hi def link holycStorage StorageClass
hi def link holycFunction Function
hi def link holycNumber Number
hi def link holycString String
hi def link holycChar Character
hi def link holycComment Comment
hi def link holycTodo Todo

let b:current_syntax = "holyc"
