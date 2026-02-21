package UI::MenuUsuario;
use strict;
use warnings;
use lib '../../';
use UI::Utilidades;
use Controladores::ControladorUsuario;

sub new {
    my ($class, $usuario) = @_;
    my $self = {
        usuario     => $usuario,
        controlador => Controladores::ControladorUsuario->new($usuario)
    };
    bless $self, $class;
    return $self;
}

sub mostrar {
    my ($self) = @_;
    
    while (1) {
        UI::Utilidades::limpiar_pantalla();
        UI::Utilidades::mostrar_titulo("MENÚ USUARIO DEPARTAMENTAL");
        print "Departamento: " . $self->{usuario}->get_nombre() . "\n\n";
        
        print "1. Consultar Disponibilidad de Medicamentos\n";
        print "2. Solicitar Reabastecimiento\n";
        print "3. Visualizar Historial de Solicitudes\n";
        print "4. Cerrar Sesión\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            $self->{controlador}->consultar_disponibilidad();
        } elsif ($opcion == 2) {
            $self->{controlador}->solicitar_reabastecimiento();
        } elsif ($opcion == 3) {
            $self->{controlador}->visualizar_historial();
        } elsif ($opcion == 4) {
            last;
        } else {
            print "\n✗ Opción inválida\n";
            UI::Utilidades::pausar();
        }
    }
}

1;