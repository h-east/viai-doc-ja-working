" Make doc/tags-ja.  Exit with an error when :helptags fails, e.g. on a
" duplicate tag, or makes no doc/tags-ja, as a Vim without +multi_lang does.
call delete('doc/tags-ja')
try
  helptags doc
  if !filereadable('doc/tags-ja')
    throw 'doc/tags-ja was not made'
  endif
catch
  call writefile([v:exception], '/dev/stderr')
  cquit
endtry
qa!
