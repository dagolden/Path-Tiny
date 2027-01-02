use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

# Tiny equivalent of Devel::Hide
use lib map {
    my ( $m, $c ) = ( $_, qq{die "Can't locate $_ (hidden)\n"} );
    sub { return unless $_[1] eq $m; open my $fh, "<", \$c; return $fh }
} qw{PerlIO/utf8_strict.pm};

note "Hiding PerlIO::utf8_strict";

do "./t/input_output.t" or die $@ || $!;

# COPYRIGHT
