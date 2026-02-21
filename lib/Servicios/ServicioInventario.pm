package Servicios::ServicioInventario;
use strict;
use warnings;
use lib '../';
use Estructuras::ListaDoble;
use Modelos::Medicamento;

# Singleton
my $instancia;

sub new {
    my ($class) = @_;
    return $instancia if defined $instancia;
    
    my $self = {
        inventario => Estructuras::ListaDoble->new()
    };
    bless $self, $class;
    $instancia = $self;
    return $self;
}

sub agregar_medicamento {
    my ($self, $medicamento) = @_;
    return 0 unless $medicamento->validar();
    $self->{inventario}->insertar_ordenado($medicamento);
    return 1;
}

sub buscar_medicamento {
    my ($self, $codigo) = @_;
    return $self->{inventario}->buscar($codigo);
}

sub actualizar_cantidad {
    my ($self, $codigo, $cantidad) = @_;
    return $self->{inventario}->actualizar_cantidad($codigo, $cantidad);
}

sub listar_todos {
    my ($self) = @_;
    my @lista;
    $self->{inventario}->recorrer(sub {
        my ($med) = @_;
        push @lista, $med;
    });
    return \@lista;
}

sub verificar_disponibilidad {
    my ($self, $codigo, $cantidad_requerida) = @_;
    my $med = $self->buscar_medicamento($codigo);
    return 0 unless defined $med;
    return $med->{cantidad} >= $cantidad_requerida;
}

sub obtener_medicamentos_bajo_stock {
    my ($self) = @_;
    my @bajo_stock;
    $self->{inventario}->recorrer(sub {
        my ($med) = @_;
        push @bajo_stock, $med if $med->{cantidad} < $med->{nivel_minimo};
    });
    return \@bajo_stock;
}

sub get_inventario {
    return $_[0]->{inventario};
}

1;