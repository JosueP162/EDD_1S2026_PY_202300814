package Modelos::Entrega;
use strict;
use warnings;

sub new {
    my ($class, %args) = @_;
    my $self = {
        nit_proveedor => $args{nit_proveedor},
        fecha         => $args{fecha},
        num_factura   => $args{num_factura},
        codigo_med    => $args{codigo_med},
        cantidad      => $args{cantidad}
    };
    bless $self, $class;
    return $self;
}

sub to_string {
    my ($self) = @_;
    return "Factura: $self->{num_factura} | Fecha: $self->{fecha} | " .
           "Medicamento: $self->{codigo_med} | Cantidad: $self->{cantidad}";
}

1;