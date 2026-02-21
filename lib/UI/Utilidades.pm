package UI::Utilidades;
use strict;
use warnings;

sub limpiar_pantalla {
    system($^O eq 'MSWin32' ? 'cls' : 'clear');
}

sub pausar {
    print "\nPresione ENTER para continuar...";
    <STDIN>;
}

sub leer_linea {
    my $linea = <STDIN>;
    chomp $linea;
    return $linea;
}

sub leer_numero {
    my $linea = <STDIN>;
    chomp $linea;
    return $linea =~ /^-?\d+\.?\d*$/ ? $linea : 0;
}

sub mostrar_titulo {
    my ($titulo) = @_;
    my $largo = length($titulo) + 8;
    print "\n" . "=" x $largo . "\n";
    print "    $titulo\n";
    print "=" x $largo . "\n\n";
}

1;