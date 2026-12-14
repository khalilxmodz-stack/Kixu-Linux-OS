" Kixu Linux default Vim profile
set nocompatible
syntax on
filetype plugin indent on
set number
set relativenumber
set cursorline
set showmatch
set ruler
set laststatus=2
set wildmenu
set ignorecase
set smartcase
set incsearch
set hlsearch
set expandtab
set tabstop=4
set shiftwidth=4
set softtabstop=4
set autoindent
set background=dark
set mouse=
augroup kixu_holyc
    autocmd!
    autocmd BufRead,BufNewFile *.hc setfiletype holyc
augroup END
