# AGENTS.md

Path::Tiny is a single-module CPAN distribution, built with Dist::Zilla. All
code and its documentation are in `lib/Path/Tiny.pm`.

## Commands

    prove -l -j8 t          # all tests, about 2 seconds
    prove -lv t/move.t      # one test file

Always give `prove` a path. A `.proverc` with `-r` makes a bare `prove` recurse
into old builds in `.build/`, where author tests fail for unrelated reasons.

To check POD, filter out the errors caused by Pod::Weaver syntax:

    podchecker lib/Path/Tiny.pm 2>&1 |
      grep -vE 'unresolved internal link|Unknown directive: =(method|construct)'

The remaining "Non-ASCII character", "Wide character" and error-count lines are
expected.

Before finishing a branch, but not on every edit, run the author tests. They
take about 25 seconds and check the generated POD (syntax, coverage, spelling),
metadata, perlcritic and minimum Perl version:

    dzil xtest

- For a correctly spelled word that fails `pod-spell.t`, add a `stopwords` line
  to `dist.ini`, in alphabetical order.
- The build rewrites `Makefile.PL`. Check `git diff Makefile.PL` afterward and
  tell the user about any change instead of committing it with other work.
- A failed run leaves its build in `.build/`. Run `dzil clean` when done with it.

All Perl files in `lib` and `t` are tidy; keep them that way. After editing and
before every commit, tidy the files you changed:

    tidyall -g              # skips untracked files; git add new ones first

If it reformats lines you didn't touch, the perltidy version has probably
changed. Tell the user instead of mixing that reformatting into your commit.

## Constraints

- **Perl 5.8.1:** code and tests must run on it, so no `//`, `say`, `s///r` or
  `package NAME {}`. CI tests Linux from 5.8 up. Nothing tests Windows before
  release, so say when a change is untested there.
- **Dependencies:** core modules only. `require` a module inside the function
  that needs it instead of adding a top-level `use`.
- **Scope:** "Tiny" is deliberate. Be skeptical of new features and options;
  documenting a limitation is often the right fix.

## UTF-8 code paths

UTF-8 reads and writes use Unicode::UTF8 if installed, else
PerlIO::utf8_strict, else Perl's `:encoding(UTF-8)` layer. (`edit_lines_utf8`
and the `open*_utf8` methods skip the first.) A change to one usually needs the
same change in the others. `t/input_output.t` covers what is
installed; `t/input_output_no_UU.t` and `t/input_output_no_PU_UU.t` hide the
optional modules to test the fallbacks.

## Generated files

Don't edit `Makefile.PL` or `$VERSION`; the release process updates them.
Dependencies come from the code and `dist.ini`.

## Changes and commits

- Add user-visible changes to `Changes` under `{{$NEXT}}`, in the existing
  sections. For behavior changes, say what happened previously. Cite the issue
  and credit the reporter: `(#325, with thanks to grr)`.
- Update the method's POD in the same commit when its behavior changes.
- Put `Closes #N` at the end of the commit message.
- Add tests to the existing file for that method if there is one. Skip cases
  that add no coverage.
