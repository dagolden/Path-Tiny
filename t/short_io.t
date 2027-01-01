use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

# Simulate a per-call transfer limit without allocating a multi-GB string.
our ( $limit, $stall );
my ( $read_limited, $write_limited );

BEGIN {
    *CORE::GLOBAL::read = sub {
        my $size = $_[2];
        if ( $limit && $size > $limit ) {
            $size         = $limit;
            $read_limited = 1;
        }
        return CORE::read( $_[0], $_[1], $size, $_[3] || 0 );
    };
    *CORE::GLOBAL::syswrite = sub {
        return 0 if $stall;
        my $size = $_[2];
        if ( $limit && $size > $limit ) {
            $size          = $limit;
            $write_limited = 1;
        }
        return CORE::syswrite( $_[0], $_[1], $size, $_[3] || 0 );
    };
}

use Path::Tiny;

my $file  = Path::Tiny->tempfile;
my $bytes = "abc\0def\xff";
$file->spew_raw($bytes);

{
    local $limit = 3;

    # short read test
    is( $file->slurp_raw, $bytes, "slurp_raw resumes short reads" );
    ok( $read_limited, "mock limited read size" );

    # short write test, including empty string
    $file->spew_raw( $bytes, [ "", "ghijkl" ] );
    ok( $write_limited, "mock limited write size" );
}

is( $file->slurp_raw, $bytes . "ghijkl", "spew_raw resumes each short write" );

{
    local $stall = 1;

    my $error = exception { $file->spew_raw("replacement") };
    like( $error, qr/syswrite/, "zero-byte write fails" );
}

is( $file->slurp_raw, $bytes . "ghijkl", "failed write preserves original" );

done_testing;
