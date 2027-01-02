use 5.008001;
use strict;
use warnings;
use Test::More 0.96;

use lib 't/lib';
use TestUtils qw/exception/;

use Path::Tiny;

my $tmp = Path::Tiny->tempdir;

sub _lines {
    return ( "Line1\r\n", "Line2\n" );
}

sub _utf8_lines {
    my $line3 = "\302\261\n";
    utf8::decode($line3);
    return ( _lines(), $line3 );
}

sub _no_end_of_newline_lines {
    return ( _lines(), "No end of newline" );
}

sub _utf8_no_end_of_newline_lines {
    return ( _utf8_lines(), "No end of newline" );
}

subtest "spew -> slurp" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "spew -> slurp (empty)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew, "spew" );
    is( $file->slurp, '', "slurp" );
};

subtest "spew -> slurp (arrayref)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew( [_lines] ), "spew" );
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "spew -> slurp (binmode)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew( { binmode => ":utf8" }, _utf8_lines ), "spew" );
    is( $file->slurp( { binmode => ":utf8" } ), join( '', _utf8_lines ), "slurp" );
};

subtest "spew -> slurp (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ":utf8";
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_utf8_lines), "spew" );
    my $got = $file->slurp();
    is( $got, join( '', _utf8_lines ), "slurp" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "spew -> slurp (UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_lines), "spew" );
    my $got = $file->slurp_utf8();
    is( $got, join( '', _utf8_lines ), "slurp" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "spew -> slurp (UTF-8, arrayref)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8( [_utf8_lines] ), "spew" );
    my $got = $file->slurp_utf8();
    is( $got, join( '', _utf8_lines ), "slurp" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "spew -> slurp (raw)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_raw(_lines), "spew" );
    is( $file->slurp_raw, join( '', _lines ), "slurp" );
};

subtest "spew on a directory" => sub {
    for my $method (qw/spew spew_raw spew_utf8/) {
        my $parent = Path::Tiny->tempdir;
        my $dir    = $parent->child("dir");
        $dir->mkdir;
        like( exception { $dir->$method("data") }, qr/is a directory/, "$method: throws" );
        is_deeply( [ $dir->children ],    [],     "$method: directory still empty" );
        is_deeply( [ $parent->children ], [$dir], "$method: no temp file left behind" );
    }
};

subtest "spew -> lines" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    is( join( '', $file->lines ), join( '', _lines ),  "lines" );
    is( scalar $file->lines,      my $cnt =()= _lines, "lines (scalar)" );
};

subtest 'lines ignores the input record separator' => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew("a\nb\n");

    local $/;
    is( scalar $file->lines, 2, "line count in slurp mode" );
    is_deeply( [ $file->lines ], [ "a\n", "b\n" ], "list in slurp mode" );
    is( $/, undef, "slurp mode preserved" );

    $/ = "|";
    is_deeply( [ $file->lines( { chomp =>  1 } ) ], [ "a", "b" ], "chomp" );
    is_deeply( [ $file->lines( { count =>  1 } ) ], ["a\n"],      "first line" );
    is_deeply( [ $file->lines( { count => -1 } ) ], ["b\n"],      "last line" );
    is( $/, "|", "custom separator preserved" );
};

subtest "spew -> lines (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ":utf8";
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_utf8_lines), "spew" );
    my $got = join( '', $file->lines() );
    is( $got, join( '', _utf8_lines ), "slurp" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "spew -> lines (UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_lines), "spew" );
    my $got = join( '', $file->lines_utf8() );
    is( $got, join( '', _utf8_lines ), "slurp" );
    ok( utf8::is_utf8($got), "is UTF8" );
    is( scalar $file->lines, my $cnt =()= _utf8_lines, "lines (scalar)" );
};

subtest "spew -> lines (raw)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_raw(_lines), "spew" );
    is( join( '', $file->lines_raw ), join( '', _lines ), "lines" );
};

subtest "spew -> lines (count)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    my @exp = _lines;
    is( join( '', $file->lines( { count => 2 } ) ), join( '', @exp[ 0 .. 1 ] ),
        "lines" );
    is( join( '', $file->lines( { count => -2 } ) ),
        join( '', @exp[ 0 .. 1 ] ), "lines" );
};

subtest "spew -> lines (count, less than)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    my @exp = _lines;
    is( join( '', $file->lines( { count =>  1 } ) ), $exp[0], "lines" );
    is( join( '', $file->lines( { count => -1 } ) ), $exp[1], "lines" );
};

subtest "spew -> lines (count, more than)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    my @exp = _lines;
    is( join( '|', $file->lines( { count =>  3 } ) ), join( "|", @exp ), "lines" );
    is( join( '|', $file->lines( { count => -3 } ) ), join( "|", @exp ), "lines" );
};

subtest "spew -> lines (count, chomp)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_lines), "spew" );
    my @exp = map { s/[\r\n]+//; $_ } _lines;
    is( join( '', $file->lines( { chomp => 1, count => 2 } ) ),
        join( '', @exp[ 0 .. 1 ] ), "lines" );
    is( join( '', $file->lines( { chomp => 1, count => -2 } ) ),
        join( '', @exp[ 0 .. 1 ] ), "lines" );
};

subtest "spew -> lines (count, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_no_end_of_newline_lines), "spew" );
    my @exp = _no_end_of_newline_lines;
    is( join( '', $file->lines( { count => 3 } ) ), join( '', @exp[ 0 .. 2 ] ),
        "lines" );
    is( join( '', $file->lines( { count => -3 } ) ),
        join( '', @exp[ 0 .. 2 ] ), "lines" );
};

subtest "spew -> lines (count, less than, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_no_end_of_newline_lines), "spew" );
    my @exp = _no_end_of_newline_lines;
    is( join( '', $file->lines( { count =>  1 } ) ), $exp[0], "lines" );
    is( join( '', $file->lines( { count => -1 } ) ), $exp[2], "lines" );
};

subtest "spew -> lines (count, more than, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_no_end_of_newline_lines), "spew" );
    my @exp = _no_end_of_newline_lines;
    is( join( '|', $file->lines( { count =>  4 } ) ), join( "|", @exp ), "lines" );
    is( join( '|', $file->lines( { count => -4 } ) ), join( "|", @exp ), "lines" );
};

subtest "spew -> lines (count, chomp, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew(_no_end_of_newline_lines), "spew" );
    my @exp = map { s/[\r\n]+//; $_ } _no_end_of_newline_lines;
    is( join( '', $file->lines( { chomp => 1, count => 3 } ) ),
        join( '', @exp[ 0 .. 2 ] ), "lines" );
    is( join( '', $file->lines( { chomp => 1, count => -3 } ) ),
        join( '', @exp[ 0 .. 2 ] ), "lines" );
};

subtest "spew -> lines (count, UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_lines), "spew" );
    my @exp = _utf8_lines;
    is( join( '', $file->lines_utf8( { count =>  3 } ) ), join( '', @exp ), "lines" );
    is( join( '', $file->lines_utf8( { count => -3 } ) ), join( '', @exp ), "lines" );
};

subtest "spew -> lines (count, chomp, UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_lines), "spew" );
    my @exp = map { s/[\r\n]+//; $_ } _utf8_lines;
    is( join( '', $file->lines_utf8( { chomp => 1, count => 2 } ) ),
        join( '', @exp[ 0 .. 1 ] ), "lines" );
    is( join( '', $file->lines_utf8( { chomp => 1, count => -2 } ) ),
        join( '', @exp[ 1 .. 2 ] ), "lines" );
};

subtest "spew -> lines (chomp, only newlines)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew( "\n" x 5 ), "spew" );
    my @exp = ('') x 5;
    is( join( '|', $file->lines_utf8( { chomp => 1 } ) ), join( '|', @exp ), "lines" );
};

subtest "spew -> lines (chomp, UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_lines), "spew" );
    my @exp = map { s/[\r\n]+//; $_ } _utf8_lines;
    is( join( '', $file->lines_utf8( { chomp => 1 } ) ), join( '', @exp ), "lines" );
};

subtest "spew -> lines (count, UTF-8, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_no_end_of_newline_lines), "spew" );
    my @exp = _utf8_no_end_of_newline_lines;
    is( join( '', $file->lines_utf8( { count =>  4 } ) ), join( '', @exp ), "lines" );
    is( join( '', $file->lines_utf8( { count => -4 } ) ), join( '', @exp ), "lines" );
};

subtest "spew -> lines (count, chomp, UTF-8, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_utf8(_utf8_no_end_of_newline_lines), "spew" );
    my @exp = map { s/[\r\n]+//; $_ } _utf8_no_end_of_newline_lines;
    is( join( '', $file->lines_utf8( { chomp => 1, count => 2 } ) ),
        join( '', @exp[ 0 .. 1 ] ), "lines" );
    is( join( '', $file->lines_utf8( { chomp => 1, count => -2 } ) ),
        join( '', @exp[ 2 .. 3 ] ), "lines" );
};

subtest "spew -> lines (count, raw)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_raw(_lines), "spew" );
    my @exp = _lines;
    is( join( '', $file->lines_raw( { count =>  2 } ) ), join( '', @exp ), "lines" );
    is( join( '', $file->lines_raw( { count => -2 } ) ), join( '', @exp ), "lines" );
};

subtest "spew -> lines (count, raw, no end of newline)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->spew_raw(_no_end_of_newline_lines), "spew" );
    my @exp = _no_end_of_newline_lines;
    is( join( '', $file->lines_raw( { count =>  3 } ) ), join( '', @exp ), "lines" );
    is( join( '', $file->lines_raw( { count => -3 } ) ), join( '', @exp ), "lines" );
};

subtest "append -> slurp" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append(_lines), "append" );
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "append -> slurp (empty)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append, "append" );
    is( $file->slurp, "", "slurp" );
};

subtest "append -> slurp (arrayref)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append( [_lines] ), "append" );
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "append -> slurp (piecemeal)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append($_), "piecemeal append" ) for _lines;
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "append -> slurp (binmode)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append( { binmode => ":utf8" }, _utf8_lines ), "append" );
    is( $file->slurp( { binmode => ":utf8" } ), join( '', _utf8_lines ), "slurp" );
};

subtest "append -> slurp (truncate)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append(_lines), "append" );
    is( $file->slurp, join( '', _lines ), "slurp" );
    ok( $file->append( { truncate => 1 }, _lines ), "append with truncate" );
    is( $file->slurp, join( '', _lines ), "slurp" );
};

subtest "append -> slurp (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ':utf8';
    my $file = Path::Tiny->tempfile;
    ok( $file->append(_utf8_lines), "append" );
    is( $file->slurp, join( '', _utf8_lines ), "slurp" );
};

subtest "append -> slurp (UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append_utf8(_utf8_lines), "append" );
    is( $file->slurp_utf8, join( '', _utf8_lines ), "slurp" );
};

subtest "append -> slurp (UTF-8, arrayref)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append_utf8( [_utf8_lines] ), "append" );
    is( $file->slurp_utf8, join( '', _utf8_lines ), "slurp" );
};

subtest "append -> slurp (truncate, UTF8)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append_utf8(_utf8_lines), "append" );
    is( $file->slurp_utf8, join( '', _utf8_lines ), "slurp" );
    ok( $file->append_utf8( { truncate => 1 }, _utf8_lines ), "append with truncate" );
    is( $file->slurp_utf8, join( '', _utf8_lines ), "slurp" );
};

subtest "append -> slurp (raw)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append_raw(_lines), "append" );
    is( $file->slurp_raw, join( '', _lines ), "slurp" );
};

subtest "append -> slurp (truncate, raw)" => sub {
    my $file = Path::Tiny->tempfile;
    ok( $file->append_raw(_lines), "append" );
    is( $file->slurp_raw, join( '', _lines ), "slurp" );
    ok( $file->append_raw( { truncate => 1 }, _lines ), "append with truncate" );
    is( $file->slurp_raw, join( '', _lines ), "slurp" );
};

subtest "openw -> openr" => sub {
    my $file = Path::Tiny->tempfile;
    {
        my $fh = $file->openw;
        ok( ( print {$fh} _lines ), "openw & print" );
    }
    {
        my $fh  = $file->openr;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _lines ), "openr & read" );
    }
};

subtest "openw -> openr (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ':utf8';
    my $file = Path::Tiny->tempfile;
    {
        my $fh = $file->openw;
        ok( ( print {$fh} _utf8_lines ), "openw & print" );
    }
    {
        my $fh  = $file->openr;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _utf8_lines ), "openr & read" );
        ok( utf8::is_utf8($got), "is UTF8" );
    }
};

subtest "openw -> openr (UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    {
        my $fh = $file->openw_utf8;
        ok( ( print {$fh} _utf8_lines ), "openw & print" );
    }
    {
        my $fh  = $file->openr_utf8;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _utf8_lines ), "openr & read" );
        ok( utf8::is_utf8($got), "is UTF8" );
    }
};

subtest "openw -> openr (raw)" => sub {
    my $file = Path::Tiny->tempfile;
    {
        my $fh = $file->openw_raw;
        ok( ( print {$fh} _lines ), "openw & print" );
    }
    {
        my $fh  = $file->openr_raw;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _lines ), "openr & read" );
    }
};

subtest "opena -> openr" => sub {
    my $file  = Path::Tiny->tempfile;
    my @lines = _lines;
    {
        my $fh = $file->openw;
        ok( ( print {$fh} shift @lines ), "openw & print one line" );
    }
    {
        my $fh = $file->opena;
        ok( ( print {$fh} @lines ), "opena & print rest of lines" );
    }
    {
        my $fh  = $file->openr;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _lines ), "openr & read" );
    }
};

subtest "opena -> openr (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ':utf8';
    my $file  = Path::Tiny->tempfile;
    my @lines = _utf8_lines;
    {
        my $fh = $file->openw;
        ok( ( print {$fh} shift @lines ), "openw & print one line" );
    }
    {
        my $fh = $file->opena;
        ok( ( print {$fh} @lines ), "opena & print rest of lines" );
    }
    {
        my $fh  = $file->openr;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _utf8_lines ), "openr & read" );
        ok( utf8::is_utf8($got), "is UTF8" );
    }
};

subtest "opena -> openr (UTF-8)" => sub {
    my $file  = Path::Tiny->tempfile;
    my @lines = _utf8_lines;
    {
        my $fh = $file->openw_utf8;
        ok( ( print {$fh} shift @lines ), "openw & print one line" );
    }
    {
        my $fh = $file->opena_utf8;
        ok( ( print {$fh} @lines ), "opena & print rest of lines" );
    }
    {
        my $fh  = $file->openr_utf8;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _utf8_lines ), "openr & read" );
        ok( utf8::is_utf8($got), "is UTF8" );
    }
};

subtest "opena -> openr (raw)" => sub {
    my $file  = Path::Tiny->tempfile;
    my @lines = _lines;
    {
        my $fh = $file->openw_raw;
        ok( ( print {$fh} shift @lines ), "openw & print one line" );
    }
    {
        my $fh = $file->opena_raw;
        ok( ( print {$fh} @lines ), "opena & print rest of lines" );
    }
    {
        my $fh  = $file->openr_raw;
        my $got = do { local $/, <$fh> };
        is( $got, join( '', _lines ), "openr & read" );
    }
};

subtest "openrw" => sub {
    my $file = Path::Tiny->tempfile;
    my $fh   = $file->openrw;
    ok( ( print {$fh} _lines ), "openrw & print" );
    ok( seek( $fh, 0, 0 ),      "seek back to start" );
    my $got = do { local $/, <$fh> };
    is( $got, join( '', _lines ), "openr & read" );
};

subtest "openrw (open hint)" => sub {
    plan skip_all => "Needs 5.10" unless $] >= 5.010;
    use open IO => ':utf8';
    my $file = Path::Tiny->tempfile;
    my $fh   = $file->openrw;
    ok( ( print {$fh} _utf8_lines ), "openrw & print" );
    ok( seek( $fh, 0, 0 ),           "seek back to start" );
    my $got = do { local $/, <$fh> };
    is( $got, join( '', _utf8_lines ), "openr & read" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "openrw (UTF-8)" => sub {
    my $file = Path::Tiny->tempfile;
    my $fh   = $file->openrw_utf8;
    ok( ( print {$fh} _utf8_lines ), "openrw & print" );
    ok( seek( $fh, 0, 0 ),           "seek back to start" );
    my $got = do { local $/, <$fh> };
    is( $got, join( '', _utf8_lines ), "openr & read" );
    ok( utf8::is_utf8($got), "is UTF8" );
};

subtest "openrw (raw)" => sub {
    my $file = Path::Tiny->tempfile;
    my $fh   = $file->openrw_raw;
    ok( ( print {$fh} _lines ), "openrw & print" );
    ok( seek( $fh, 0, 0 ),      "seek back to start" );
    my $got = do { local $/, <$fh> };
    is( $got, join( '', _lines ), "openr & read" );
};

subtest "edit_utf8" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_utf8(_utf8_lines);
    $file->edit_utf8( sub { s/^Line/Row/gm; } );
    my $line3 = "\302\261\n";
    utf8::decode($line3);
    is( $file->slurp_utf8, ("Row1\r\nRow2\n$line3"), "edit_utf8", );
};

subtest "edit_raw" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("Foo Bar\nClam Bar\n");
    $file->edit_raw( sub { s/Bar/Mangle/; } );
    is( $file->slurp_raw, "Foo Mangle\nClam Bar\n", "edit_raw", );
};

subtest "edit" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("One line\nTwo lines\nThree lines\n");
    $file->edit( sub { s/line/row/; }, { binmode => ':raw' }, );
    is(
        $file->slurp_raw,
        "One row\nTwo lines\nThree lines\n",
        "edit() was successful.",
    );
};

subtest 'edit_lines ignores the input record separator' => sub {
    for my $separator ( undef, "|" ) {
        my $label = defined $separator ? "custom separator" : "slurp mode";
        my $file  = Path::Tiny->tempfile;
        $file->spew("a|b\nc\n");

        local $/ = $separator;
        my ( @lines, @callback_separators );
        $file->edit_lines(
            sub {
                push @lines,               $_;
                push @callback_separators, $/;
                s/\A/> /;
            }
        );
        is_deeply( \@lines, [ "a|b\n", "c\n" ], "$label: callback gets each line" );
        is_deeply(
            \@callback_separators,
            [ $separator, $separator ],
            "$label: callback sees the caller's separator"
        );
        is( $file->slurp, "> a|b\n> c\n", "$label: file is edited" );
        is( $/,           $separator,     "$label: separator preserved" );
    }
};

subtest "edit_lines_utf8" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_utf8("Foo\nBar\nBaz\nQuux\n");
    $file->edit_lines_utf8( sub { s/\A/prefix = /gm; } );
    is( $file->slurp_utf8, ("prefix = Foo\nprefix = Bar\nprefix = Baz\nprefix = Quux\n"),
        "edit_lines_utf8", );
};

subtest "edit_lines_raw" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("Foo\nBar\nBaz\nQuux\n");
    $file->edit_lines_raw( sub { s/\A/prefix = /gm; } );
    is( $file->slurp_raw, ("prefix = Foo\nprefix = Bar\nprefix = Baz\nprefix = Quux\n"),
        "edit_lines_utf8", );
};

subtest "edit_lines" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("Foo\nBar\nBaz\nQuux\n");
    $file->edit_lines( sub { s/a/[replacement]/; }, { binmode => ':raw' } );
    is( $file->slurp_raw, ("Foo\nB[replacement]r\nB[replacement]z\nQuux\n"),
        "edit_lines", );
};

{
    # malformed values are [<input>, <optional arrayref of methods to skip>]
    my %malformed = (
        "invalid byte"       => ["ok\nbad\x80\n"],
        "surrogate"          => ["ok\nbad\xED\xA0\x80\n"],
        "before last line"   => ["bad\x80\nok\n"],
        "truncated sequence" => [ "ok\nbad\xE2\x82", [qw/lines_utf8 edit_lines_utf8/] ],
    );

    # wording depends on which module does the decoding
    my $decode_error = qr/malformed UTF-8|ill-formed UTF-8|does not map to Unicode/;

    my %reader = (
        "slurp_utf8"         => sub { $_[0]->slurp_utf8 },
        "lines_utf8"         => sub { my @lines = $_[0]->lines_utf8 },
        "lines_utf8, scalar" => sub { my $count = $_[0]->lines_utf8 },
        "lines_utf8, chomp"  => sub { my @lines = $_[0]->lines_utf8( { chomp =>  1 } ) },
        "lines_utf8, count"  => sub { my @lines = $_[0]->lines_utf8( { count =>  2 } ) },
        "lines_utf8, tail"   => sub { my @lines = $_[0]->lines_utf8( { count => -1 } ) },
        "edit_utf8"          => sub {
            $_[0]->edit_utf8( sub { s/ok/OK/ } );
        },
        "edit_lines_utf8" => sub {
            $_[0]->edit_lines_utf8( sub { s/ok/OK/ } );
        },
    );

    for my $name ( sort keys %reader ) {
        my ($method) = split ',', $name;
        for my $case ( sort keys %malformed ) {
            subtest "malformed UTF-8: $name / $case" => sub {
                my ( $input, $method_guard ) = @{ $malformed{$case} };
                plan skip_all => "not supported"
                  if $method_guard && grep { $_ eq $method } @$method_guard;
                my $dir  = Path::Tiny->tempdir;
                my $file = $dir->child("malformed.txt");
                $file->spew_raw($input);
                my @warnings;
                local $SIG{__WARN__} = sub { push @warnings, @_ };
                like( exception { $reader{$name}->($file) }, $decode_error, "$case: throws" );
                is( "@warnings",      '',     "$case: no warnings" );
                is( $file->slurp_raw, $input, "$case: file unchanged" );
            }
        }
    }
}

subtest "malformed UTF-8: message doesn't depend on \$/" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_raw("bad\x80\n");
    for my $separator ( undef, "0" ) {
        local $/ = $separator;
        my $label = defined $separator ? $separator : 'undef';
        unlike( exception { $file->slurp_utf8 }, qr/\n./, "separator $label: one line" );
    }
};

subtest "edit_lines_utf8: unrelated warnings aren't fatal" => sub {
    my $file = Path::Tiny->tempfile;
    $file->spew_utf8("caf\x{e9}\n");
    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, @_ };
    my $undef;
    is(
        exception {
            $file->edit_lines_utf8( sub { chomp; $_ .= "$undef\x{263a}\n" } )
        },
        '',
        "doesn't throw"
    );
    is( scalar @warnings,  1,                     "callback's warning is passed on" );
    is( $file->slurp_utf8, "caf\x{e9}\x{263a}\n", "file edited" );
};

done_testing;

1;
# COPYRIGHT
