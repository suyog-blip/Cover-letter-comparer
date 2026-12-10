# Builds a self-contained, offline copy of Cover Letter Compare.
# Usage: perl build-offline.pl <page.html> <libs-dir> <out.html>
use strict; use warnings;
my ($src, $libs, $out) = @ARGV;
sub slurp { my $f = shift; open my $h, '<:raw', $f or die "$f: $!"; local $/; my $d = <$h>; close $h; $d }
my $page = slurp($src);

my %lib = (
  pdf    => slurp("$libs/pdf.min.js"),
  worker => slurp("$libs/pdf.worker.min.js"),
  xlsx   => slurp("$libs/xlsx.bundle.js"),
  mammoth=> slurp("$libs/mammoth.browser.min.js"),
);
for (values %lib) { die "library contains </script" if /<\/script/i }

my $cdnPdf    = '<script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js"></script>';
my $cdnWorker = '<script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js"></script>';
my $i = index($page, $cdnPdf);    die "pdf.js tag not found" if $i < 0;
substr($page, $i, length $cdnPdf) = "<script>/* pdf.js 3.11.174 */\n$lib{pdf}\n</script>";
$i = index($page, $cdnWorker);    die "worker tag not found" if $i < 0;
substr($page, $i, length $cdnWorker) = "<script>/* pdf.js worker 3.11.174 */\n$lib{worker}\n</script>\n"
  . "<script>/* xlsx-js-style 1.2.0 (SheetJS) */\n$lib{xlsx}\n</script>\n"
  . "<script>/* mammoth 1.8.0 */\n$lib{mammoth}\n</script>";

# The published artifact gets its document skeleton at publish time; a standalone file needs its own.
my $end = index($page, "</style>"); die "no </style>" if $end < 0;
$end += length "</style>";
my $head = substr($page, 0, $end);
my $body = substr($page, $end);
my $html = "<!doctype html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\">\n"
  . "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1,viewport-fit=cover\">\n"
  . "<!-- Cover Letter Compare: standalone offline build. Works from a file, a shared drive or any web server. No sign-in needed. -->\n"
  . "<style>:root{color-scheme:light}body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style>\n"
  . $head . "\n</head>\n<body>\n" . $body . "\n</body>\n</html>\n";
open my $o, '>:raw', $out or die "$out: $!"; print $o $html; close $o;
printf "wrote %s (%.1f MB)\n", $out, length($html) / 1048576;
