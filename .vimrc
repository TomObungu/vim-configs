	syntax on

set number

set autoindent
set smartindent

set hlsearch
set incsearch

set undofile

nnoremap <F5> :w<CR>:term g++ -std=c++20 -Wall -Wextra -O2 % -o %:r <CR> 
