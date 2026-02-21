package Servicios::ServicioProveedores;
use strict;
use warnings;
use lib '../';
use Estructuras::ListaCircular;
use Modelos::Proveedor;
use Modelos::Entrega;

my $instancia;

sub new {
    my ($class) = @_;
    return $instancia if defined $instancia;
    
    my $self = {
        proveedores => {}  # Hash: NIT -> Proveedor con lista de entregas
    };
    bless $self, $class;
    $instancia = $self;
    return $self;
}

sub registrar_proveedor {
    my ($self, $proveedor) = @_;
    
    my $nit = $proveedor->get_nit();
    return 0 if exists $self->{proveedores}{$nit};
    
    $self->{proveedores}{$nit} = {
        info => $proveedor,
        entregas => Estructuras::ListaCircular->new()
    };
    return 1;
}

sub registrar_entrega {
    my ($self, $entrega) = @_;
    
    my $nit = $entrega->{nit_proveedor};
    return 0 unless exists $self->{proveedores}{$nit};
    
    $self->{proveedores}{$nit}{entregas}->agregar($entrega);
    return 1;
}

sub buscar_proveedor {
    my ($self, $nit) = @_;
    return undef unless exists $self->{proveedores}{$nit};
    return $self->{proveedores}{$nit}{info};
}

sub listar_proveedores {
    my ($self) = @_;
    return [map { $self->{proveedores}{$_}{info} } keys %{$self->{proveedores}}];
}

sub obtener_entregas_proveedor {
    my ($self, $nit) = @_;
    return [] unless exists $self->{proveedores}{$nit};
    
    my @entregas;
    $self->{proveedores}{$nit}{entregas}->recorrer(sub {
        my ($entrega) = @_;
        push @entregas, $entrega;
    });
    return \@entregas;
}

sub get_proveedores_hash {
    return $_[0]->{proveedores};
}

1;