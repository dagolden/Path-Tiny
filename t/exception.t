use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

use Path::Tiny;

my $err;

$err = exception { path("aljfakdlfadks")->slurp };
like( $err, qr/at \Q$0\E/, "exception reported at caller's package" );

for my $m (qw/append iterator lines lines_raw lines_utf8 slurp spew/) {
    $err = exception { path("foo")->$m( { wibble => 1 } ) };
    like( $err, qr/Invalid option\(s\) for $m: wibble/, "$m bad args" );
}
$err = exception {
    path("foo")->visit( sub { 1 }, { wibble => 1 } );
};
like( $err, qr/Invalid option\(s\) for visit: wibble/, "visit bad args" );

# these set their own binmode, so they take no options at all
for my $m (qw/slurp_raw slurp_utf8 spew_raw spew_utf8/) {
    for my $opt (qw/chomp binmode/) {
        $err = exception { path("foo")->$m( { $opt => 1 } ) };
        like( $err, qr/Invalid option\(s\) for $m: $opt/, "$m rejects $opt" );
    }
}

# these edit methods also don't take options, but do require a callback
for my $m (qw/edit_raw edit_utf8 edit_lines_raw edit_lines_utf8/) {
    for my $opt (qw/chomp binmode/) {
        $err = exception {
            path("foo")->$m( sub { 1 }, { $opt => 1 } );
        };
        like( $err, qr/Invalid option\(s\) for $m: $opt/, "$m rejects $opt" );
    }
}

# exclude append/spew because they handle hash/not-hash themselves
my $scalar = [qw/array ref/];
for my $m (qw/iterator lines lines_raw lines_utf8 slurp slurp_raw slurp_utf8/) {
    $err = exception { path("foo")->$m($scalar) };
    like( $err, qr/Options for $m must be a hash reference/, "$m not hashref" );
}
$err = exception {
    path("foo")->visit( sub { 1 }, $scalar );
};
like( $err, qr/Options for visit must be a hash reference/, "visit not hashref" );
for my $m (qw/edit_raw edit_utf8 edit_lines_raw edit_lines_utf8/) {
    $err = exception {
        path("foo")->$m( sub { 1 }, $scalar );
    };
    like( $err, qr/Options for $m must be a hash reference/, "$m not hashref" );
}

# empty options are still accepted, including when the variable is reused
{
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("foo\n");
    for my $m (qw/spew_raw spew_utf8/) {
        $err = exception { $file->$m( { binmode => ":raw" }, "bar\n" ) };
        like(
            $err,
            qr/Invalid option\(s\) for $m: binmode/,
            "$m rejects options before data"
        );
        is( $file->slurp_raw, "foo\n", "$m with options leaves file alone" );
        $file->$m( {}, "foo\n" );
        is( $file->slurp_raw, "foo\n", "$m with empty hashref writes only data" );
    }
    for my $opts ( undef, {} ) {
        my $label = defined $opts ? "empty hashref" : "undef";
        for my $m (qw/slurp_raw slurp_utf8/) {
            for my $try ( 1, 2 ) {
                is( exception { $file->$m($opts) }, '', "$m with $label, call $try" );
            }
        }
        for my $m (qw/edit_raw edit_utf8 edit_lines_raw edit_lines_utf8/) {
            for my $try ( 1, 2 ) {
                is(
                    exception {
                        $file->$m( sub { 1 }, $opts )
                    },
                    '',
                    "$m with $label, call $try"
                );
            }
        }
    }
}

done_testing;
# COPYRIGHT
# vim: ts=4 sts=4 sw=4 et:
