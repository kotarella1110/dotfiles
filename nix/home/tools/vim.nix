# Vim, for commit messages and quick edits; coding happens in VS Code and through agents. No plugins: the old vimrc
# downloaded them from the network at first start, unpinned and outside the flake.
{ pkgs, ... }:
{
  home.packages = [ pkgs.vim ];

  home.sessionVariables = {
    EDITOR = "vim";
    VISUAL = "vim";
  };

  home.file.".vimrc".text = ''
    set nocompatible
    syntax enable
    filetype plugin indent on
    set background=dark

    set encoding=utf-8 fileencodings=ucs-bom,utf-8,euc-jp,cp932 fileformats=unix,dos,mac
    set ambiwidth=double

    set number cursorline laststatus=2 showcmd ruler wildmenu showmatch
    set expandtab tabstop=2 softtabstop=2 shiftwidth=2 autoindent smartindent
    set incsearch hlsearch ignorecase smartcase
    set backspace=indent,eol,start whichwrap=b,s,h,l,<,>,[,],~
    set history=5000 mouse=a clipboard=unnamed

    nnoremap <silent> <Esc><Esc> :<C-u>nohlsearch<CR>
    nnoremap j gj
    nnoremap k gk
  '';
}
