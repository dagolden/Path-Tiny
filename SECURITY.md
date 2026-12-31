# Security Policy for Path-Tiny

This is the security policy for the Perl distribution Path-Tiny.

Report vulnerabilities privately through
[GitHub](https://github.com/dagolden/Path-Tiny/security/advisories/new).
If you can't use GitHub, email <dagolden@cpan.org> instead.

This policy was last updated on 2026-12-31. If your copy is more than two
years old, check for a newer one in the
[git repository](https://github.com/dagolden/Path-Tiny) or the
[latest CPAN release](https://metacpan.org/dist/Path-Tiny).

## How to report a vulnerability

Please **do not** report vulnerabilities in public GitHub issues, pull
requests, RT tickets, or forums.

Include enough detail to reproduce the problem: the Path-Tiny version, Perl
version, operating system, and a code sample or test case. Remove any
passwords, tokens, or personal information.

Reporters are normally credited when a vulnerability is disclosed. If you
don't want to be credited, say so in your report.

If you want help with triage, or if the vulnerability is being actively
exploited, also copy the CPAN Security Group (CPANSec) at
<cpan-security@security.metacpan.org>. See
[Report a Security Issue](https://security.metacpan.org/docs/report.html)
on the CPANSec website for more information.

## What to expect

Path-Tiny is maintained by one volunteer, who will acknowledge your report as
soon as possible but can't guarantee a rapid response. If you haven't heard
back within a week, send a reminder and copy CPANSec at the address above.

The first response will be an acknowledgement and perhaps a request for more
information, not necessarily a fix.

The maintainer may share your report with CPANSec, or with the security
contacts of other affected projects.

Please keep the vulnerability private, including any patches or mitigation
advice, until the agreed disclosure date or until the maintainer or CPANSec
has made it public.

## Scope

This policy covers vulnerabilities in Path-Tiny itself. It doesn't cover
vulnerabilities in Perl, prerequisite modules, or system libraries unless
they affect Path-Tiny or can be exploited through it. Report vulnerabilities
in software that uses Path-Tiny to the maintainers of that software.

## Supported versions

Security fixes are released only for the latest stable version of Path-Tiny.

---

This policy is based on the CPAN Security Group's
[Guidelines for Adding a Security Policy to Perl Distributions](https://security.metacpan.org/docs/guides/security-policy-for-authors.html)
(version 1.5.0).
