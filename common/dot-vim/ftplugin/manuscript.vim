setlocal textwidth=72
setlocal formatoptions=tqaw2
setlocal noautoindent nosmartindent
setlocal expandtab
setlocal nowrap
setlocal spell
setlocal complete+=kspell
if exists('+autocomplete')
    setlocal noautocomplete
endif
let b:asyncomplete_enable = 0

setlocal conceallevel=2
setlocal concealcursor=nvic

nnoremap <buffer><silent> <leader>c :center<cr>
nnoremap <buffer><silent> <leader>< :left<cr>
nnoremap <buffer><silent> <leader>> :right<cr>

inoremap <buffer><silent> <c-b> <c-v><c-b>
inoremap <buffer><silent> <c-y> <c-v><c-y>
inoremap <buffer><silent> <c-s> <c-v><c-s>
" inoremap <buffer><silent> <c-x> <c-v><c-x>

" these need vim-surround to function
if exists('g:loaded_surround')
    xmap <buffer><silent> <c-b> S<c-b>
    xmap <buffer><silent> <c-y> S<c-y>
    xmap <buffer><silent> <c-s> S<c-s>
    xmap <buffer><silent> <c-x> S<c-x>
endif

" break undo after punctuation
for ch in ['.', '!', '?', ',', ';', ':']
    execute 'inoremap <buffer> ' . ch . ' ' . ch . '<C-g>u'
endfor

command! -buffer -range Center <line1>,<line2>center

" yank without linebreaks to system clipboard/unnamed reg
function! s:YankJoined() abort
    let l:text = ''
    for l:line in v:event.regcontents
        let l:line = substitute(l:line, '[\x02\x13\x18\x19]', '', 'g')
        let l:text .= trim(l:line) . (l:line =~# ' $' ? ' ' : "\n")
    endfor
    let l:text = trim(l:text, " \n", 2)
    call setreg('"', l:text, 'v')
    call setreg('+', l:text, 'v')
endfunction

augroup yank_joined_buf
    autocmd! * <buffer>
    autocmd TextYankPost <buffer>
        \ if v:event.operator ==# 'y' && v:event.regname ==# '+'
        \ | call s:YankJoined()
        \ | endif
augroup END

function! ManuscriptRuler() abort
    return printf('%d words ', get(t:, 'manuscript_words', 0))
endfunction

function! s:UpdateRuler() abort
    if &ruler && &laststatus == 0
        let t:manuscript_words = wordcount().words
        redrawstatus!
    endif
endfunction

augroup manuscript_goyo
    autocmd!
    autocmd User GoyoEnter if &filetype ==# 'manuscript'
        \ | set ruler rulerformat=%20(%=%{ManuscriptRuler()}%)
        \ | call s:UpdateRuler()
        \ | endif
    autocmd User GoyoLeave set rulerformat&
augroup END

augroup manuscript_ruler
    autocmd! * <buffer>
    autocmd CursorMoved,CursorMovedI,TextChanged,TextChangedI <buffer>
        \ call s:UpdateRuler()
augroup END

" justify for vim 9+ like in wordstar
if !has('textprop') || !has('patch-9.0.0067')
    finish
endif

let s:prop = 'manuscript_pad'

if empty(prop_type_get(s:prop, {'bufnr': bufnr()}))
    call prop_type_add(s:prop, {'bufnr': bufnr()})
endif

function! s:ConcealedWidth(lnum, text) abort
    if &conceallevel == 0
        return 0
    endif
    let l:width = 0
    let l:col = 1
    for l:ch in split(a:text, '\zs')
        let l:info = synconcealed(a:lnum, l:col)
        if l:info[0]
            let l:shown = &conceallevel == 3 ? 0
                \ : &conceallevel == 1 || l:info[1] !=# '' ? 1 : 0
            let l:width += strdisplaywidth(l:ch) - l:shown
        endif
        let l:col += strlen(l:ch)
    endfor
    return l:width
endfunction

function! s:JustifyLine(lnum) abort
    let l:line = getline(a:lnum)
    if l:line !~# '\S\s* $'
        return
    endif
    let l:text = substitute(l:line, '\s\+$', '', '')
    let l:pad = &textwidth - strdisplaywidth(l:text)
        \ + s:ConcealedWidth(a:lnum, l:text)
    let l:cols = []
    let l:start = matchend(l:text, '^ *')
    while 1
        let l:end = matchend(l:text, '\S\zs \+\ze\S', l:start)
        if l:end < 0
            break
        endif
        call add(l:cols, l:end + 1)
        let l:start = l:end
    endwhile
    if empty(l:cols) || l:pad <= 0
        return
    endif
    let l:extra = repeat([0], len(l:cols))
    for l:i in range(l:pad)
        let l:extra[-1 - l:i % len(l:cols)] += 1
    endfor
    for l:i in filter(range(len(l:cols)), {_, i -> l:extra[i] > 0})
        call prop_add(a:lnum, l:cols[l:i],
            \ {'type': s:prop, 'text': repeat(' ', l:extra[l:i])})
    endfor
endfunction

function! s:Render(first, last) abort
    call prop_remove({'type': s:prop, 'all': 1}, a:first, a:last)
    for l:lnum in range(a:first, a:last)
        call s:JustifyLine(l:lnum)
    endfor
endfunction

function! s:Refresh() abort
    unlet! b:manuscript_pending
    let l:view = [line('w0'), line('w$'), b:changedtick, &textwidth]
    if get(w:, 'manuscript_view', []) ==# l:view
        return
    endif
    let w:manuscript_view = l:view
    call s:Render(l:view[0], l:view[1])
endfunction

function! s:FormatExpr() abort
    let l:last = v:lnum + max([v:count, 1]) - 1
    if !empty(prop_list(v:lnum,
        \ {'end_lnum': l:last, 'types': [s:prop]}))
        call prop_remove({'type': s:prop, 'all': 1}, v:lnum, l:last)
        unlet! w:manuscript_view
        let l:pending = get(b:, 'manuscript_pending', [v:lnum, l:last])
        let b:manuscript_pending =
            \ [min([l:pending[0], v:lnum]), max([l:pending[1], l:last])]
    endif
    return 1
endfunction

function! s:RenderPending() abort
    if !exists('b:manuscript_pending')
        return
    endif
    let [l:first, l:last] = b:manuscript_pending
    unlet b:manuscript_pending
    let l:last = min([l:last + 1, line('$')])
    call prop_remove({'type': s:prop, 'all': 1}, l:first, l:last)
    for l:lnum in range(l:first, l:last)
        if l:lnum != line('.')
            call s:JustifyLine(l:lnum)
        endif
    endfor
endfunction

setlocal formatexpr=s:FormatExpr()

augroup manuscript_justify
    autocmd! * <buffer>
    autocmd BufWinEnter,CursorMoved,TextChanged,InsertLeave <buffer>
        \ call s:Refresh()
    autocmd TextChangedI <buffer> call s:RenderPending()
augroup END

function! s:RefreshWindows() abort
    for l:winid in gettabinfo(tabpagenr())[0].windows
        if getbufvar(winbufnr(l:winid), '&filetype') ==# 'manuscript'
            call win_execute(l:winid,
                \ 'call ' . expand('<SID>') . 'Refresh()')
        endif
    endfor
endfunction

augroup manuscript_scroll
    autocmd!
    autocmd WinScrolled,WinResized * call s:RefreshWindows()
augroup END
