## HOW TO CONTRIBUTE

Thank you for considering contributing to this distribution.  This file
contains instructions that will help you work with the source code.

The distribution is managed with Dist::Zilla.  This means that many of the
usual files you might expect are not in the repository, but are generated at
release time, as is much of the documentation.  Some generated files are
kept in the repository as a convenience (e.g. Makefile.PL or cpanfile).

Generally, **you do not need Dist::Zilla to work on the code**.  You do need
Dist::Zilla to create a tarball.  See below for guidance.

### What to contribute

**Please open an issue instead of a pull request.** I use AI tools in my own
work, and writing a fix with them is usually easier for me than reviewing
someone else's code.

The most useful issue describes a problem you actually hit and includes a
failing test or short script that reproduces it. If you have worked out a fix,
describe the approach. If you used AI to find it, include a prompt I can give
to my own tools.

Please don't report theoretical edge cases. If you didn't hit the problem in
real code, describe a realistic program that would. Every change risks breaking
existing users, so "this could theoretically fail" isn't enough.

Security issues are the exception: you needn't have hit one in practice, but
you do need a realistic attack scenario and a working reproducer. Report them
privately, following `SECURITY.md`, not in a public issue or pull request.

### Using AI

I don't mind if you use AI. The standards are the same however the work was
produced:

- **Understand what you submit.** Run the reproducer yourself, check that the
  problem is real, and be ready to answer questions in your own words.
- **Say that you used AI.** A sentence is enough, and it won't count against
  you.

I may close speculative or unverified submissions without a detailed reply.

### Getting dependencies

If you have App::cpanminus 1.6 or later installed, you can use `cpanm` to
satisfy dependencies like this:

    $ cpanm --installdeps .

Otherwise, look for either a `Makefile.PL` or `cpanfile` file for
a list of dependencies to satisfy.

### Running tests

You can run tests directly using the `prove` tool:

    $ prove -l -j8
    $ prove -lv t/some_test_file.t

The `-j8` option runs up to eight test files in parallel, which is much faster
than running them one at a time. Adjust the number to suit your machine.

For most of my distributions, `prove` is entirely sufficient for you to test any
patches you have. I use `prove` for 99% of my testing during development.

### Patching documentation

Much of the documentation Pod is generated at release time.  Some is
generated boilerplate; other documentation is built from pseudo-POD
directives in the source like C<=method> or C<=func>.

If you would like to submit a documentation edit, please limit yourself to
the documentation you see.

If you see typos or documentation issues in the generated docs, please
email or open a bug ticket instead of patching.

### Where to send issues and patches

Open a Github issue for bugs, documentation problems, and feature ideas. If you
already have a patch, link to it or attach it to the issue. Please send a
pull request only if I ask for one in the issue.

If you can't use Github, an email to the author(s) is acceptable.

## Installing and using Dist::Zilla

Dist::Zilla is not required for contributing, but if you'd like to learn
more, this section will get you up to speed.

Dist::Zilla is a very powerful authoring tool, optimized for maintaining a
large number of distributions with a high degree of automation, but it has a
large dependency chain, a bit of a learning curve and requires a number of
author-specific plugins.

To install it from CPAN, I recommend one of the following approaches for
the quickest installation:

    # using CPAN.pm, but bypassing non-functional pod tests
    $ cpan TAP::Harness::Restricted
    $ PERL_MM_USE_DEFAULT=1 HARNESS_CLASS=TAP::Harness::Restricted cpan Dist::Zilla

    # using cpanm, bypassing *all* tests
    $ cpanm -n Dist::Zilla

In either case, it's probably going to take about 10 minutes.  Go for a walk,
go get a cup of your favorite beverage, take a bathroom break, or whatever.
When you get back, Dist::Zilla should be ready for you.

Then you need to install any plugins specific to this distribution:

    $ cpan `dzil authordeps`
    $ dzil authordeps | cpanm

Once installed, here are some dzil commands you might try:

    $ dzil build
    $ dzil test
    $ dzil xtest

You can learn more about Dist::Zilla at http://dzil.org/

