#!/usr/bin/perl
use strict;
use warnings;
use lib 'lib';
use UI::MenuPrincipal;

# Punto de entrada del programa
my $menu_principal = UI::MenuPrincipal->new();
$menu_principal->mostrar();

exit 0;