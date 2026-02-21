package Controladores::ControladorUsuario;
use strict;
use warnings;
use lib '../../';
use Modelos::Solicitud;
use Servicios::ServicioInventario;
use Servicios::ServicioSolicitudes;
use UI::Utilidades;

sub new {
    my ($class, $usuario) = @_;
    my $self = {
        usuario         => $usuario,
        srv_inventario  => Servicios::ServicioInventario->new(),
        srv_solicitudes => Servicios::ServicioSolicitudes->new()
    };
    bless $self, $class;
    return $self;
}

sub consultar_disponibilidad {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=== CONSULTAR DISPONIBILIDAD ===\n\n";
    
    print "Buscar por:\n";
    print "1. Código\n";
    print "2. Nombre\n";
    print "Opción: ";
    
    my $opcion = UI::Utilidades::leer_numero();
    
    if ($opcion == 1) {
        print "\nCódigo del medicamento: ";
        my $codigo = UI::Utilidades::leer_linea();
        
        my $med = $self->{srv_inventario}->buscar_medicamento($codigo);
        
        if (defined $med) {
            $self->_mostrar_info_medicamento($med);
        } else {
            print "\n✗ Medicamento no encontrado\n";
        }
        
    } elsif ($opcion == 2) {
        print "\nNombre del medicamento (parcial): ";
        my $busqueda = UI::Utilidades::leer_linea();
        
        my @encontrados;
        my $medicamentos = $self->{srv_inventario}->listar_todos();
        
        foreach my $med (@$medicamentos) {
            if ($med->{nombre} =~ /$busqueda/i) {
                push @encontrados, $med;
            }
        }
        
        if (@encontrados == 0) {
            print "\n✗ No se encontraron medicamentos\n";
        } else {
            print "\n" . "=" x 70 . "\n";
            print "RESULTADOS DE BÚSQUEDA:\n";
            print "=" x 70 . "\n";
            foreach my $med (@encontrados) {
                $self->_mostrar_info_medicamento($med);
                print "-" x 70 . "\n";
            }
        }
    }
    
    UI::Utilidades::pausar();
}

sub _mostrar_info_medicamento {
    my ($self, $med) = @_;
    
    print "\nCódigo: $med->{codigo}\n";
    print "Nombre: $med->{nombre}\n";
    print "Principio Activo: $med->{principio_activo}\n";
    print "Laboratorio: $med->{laboratorio}\n";
    print "Cantidad Disponible: $med->{cantidad}\n";
    
    if ($med->{cantidad} < $med->{nivel_minimo}) {
        print "Estado: ⚠️  STOCK BAJO - En proceso de reabastecimiento\n";
        print "Tiempo estimado: 3-5 días hábiles\n";
    } elsif ($med->{cantidad} == 0) {
        print "Estado: ❌ AGOTADO - Solicitar reabastecimiento urgente\n";
    } else {
        print "Estado: ✓ Disponible\n";
    }
}

sub solicitar_reabastecimiento {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=== SOLICITAR REABASTECIMIENTO ===\n\n";
    
    print "Código del medicamento: ";
    my $codigo = UI::Utilidades::leer_linea();
    
    my $med = $self->{srv_inventario}->buscar_medicamento($codigo);
    
    unless (defined $med) {
        print "\n✗ ERROR: Medicamento no encontrado\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "\nMedicamento: $med->{nombre}\n";
    print "Cantidad disponible actual: $med->{cantidad}\n\n";
    
    print "Cantidad requerida: ";
    my $cantidad = UI::Utilidades::leer_numero();
    
    print "\nPrioridad:\n";
    print "1. Urgente\n";
    print "2. Alta\n";
    print "3. Media\n";
    print "4. Baja\n";
    print "Seleccione: ";
    my $pri_num = UI::Utilidades::leer_numero();
    
    my %prioridades = (1 => 'urgente', 2 => 'alta', 3 => 'media', 4 => 'baja');
    my $prioridad = $prioridades{$pri_num} || 'media';
    
    print "\nJustificación de la solicitud: ";
    my $justificacion = UI::Utilidades::leer_linea();
    
    my $solicitud = Modelos::Solicitud->new(
        departamento  => $self->{usuario}->get_nombre(),
        codigo_med    => $codigo,
        nombre_med    => $med->{nombre},
        cantidad      => $cantidad,
        prioridad     => $prioridad,
        justificacion => $justificacion
    );
    
    $self->{srv_solicitudes}->crear_solicitud($solicitud);
    
    print "\n✓ Solicitud #" . $solicitud->get_numero() . " creada exitosamente\n";
    print "Estado: Pendiente de aprobación\n";
    UI::Utilidades::pausar();
    return 1;
}

sub visualizar_historial {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=== HISTORIAL DE SOLICITUDES ===\n";
    print "Departamento: " . $self->{usuario}->get_nombre() . "\n\n";
    
    my $historial = $self->{srv_solicitudes}->obtener_historial_departamento(
        $self->{usuario}->get_nombre()
    );
    
    if (@$historial == 0) {
        print "No hay solicitudes registradas\n";
    } else {
        foreach my $sol (@$historial) {
            print "=" x 70 . "\n";
            print "Solicitud #" . $sol->get_numero() . "\n";
            print "Medicamento: $sol->{nombre_med} ($sol->{codigo_med})\n";
            print "Cantidad: $sol->{cantidad}\n";
            print "Prioridad: $sol->{prioridad}\n";
            print "Estado: $sol->{estado}\n";
            print "Fecha: $sol->{fecha}\n";
            print "Justificación: $sol->{justificacion}\n";
        }
        print "=" x 70 . "\n";
    }
    
    UI::Utilidades::pausar();
}

1;