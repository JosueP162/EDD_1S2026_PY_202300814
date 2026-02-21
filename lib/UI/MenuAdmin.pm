package UI::MenuAdmin;
use strict;
use warnings;
use lib '../../';
use UI::Utilidades;
use Controladores::ControladorAdmin;
use Controladores::ControladorReportes;
use Estructuras::MatrizDispersa;

sub new {
    my ($class, $usuario) = @_;
    
    my $matriz = Estructuras::MatrizDispersa->new();
    my $controlador = Controladores::ControladorAdmin->new();
    $controlador->set_matriz_precios($matriz);
    
    my $self = {
        usuario             => $usuario,
        controlador         => $controlador,
        controlador_reportes => Controladores::ControladorReportes->new($controlador)
    };
    bless $self, $class;
    return $self;
}

sub mostrar {
    my ($self) = @_;
    
    while (1) {
        UI::Utilidades::limpiar_pantalla();
        UI::Utilidades::mostrar_titulo("MENÚ ADMINISTRADOR");
        print "Usuario: " . $self->{usuario}->get_nombre() . "\n\n";
        
        print "1. Registrar Medicamento\n";
        print "2. Carga Masiva de Medicamentos (CSV)\n";
        print "3. Gestionar Proveedores\n";
        print "4. Registrar Entrega de Proveedor\n";
        print "5. Procesar Solicitudes de Reabastecimiento\n";
        print "6. Visualizar Inventario Completo\n";
        print "7. Consultar Inventario por Medicamento\n";
        print "8. Generar Reportes\n";
        print "9. Cerrar Sesión\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            $self->{controlador}->registrar_medicamento();
        } elsif ($opcion == 2) {
            $self->{controlador}->carga_masiva_medicamentos();
        } elsif ($opcion == 3) {
            $self->{controlador}->gestionar_proveedores();
        } elsif ($opcion == 4) {
            $self->{controlador}->registrar_entrega();
        } elsif ($opcion == 5) {
            $self->{controlador}->procesar_solicitudes();
        } elsif ($opcion == 6) {
            $self->{controlador}->visualizar_inventario();
        } elsif ($opcion == 7) {
            $self->{controlador}->consultar_por_medicamento();
        } elsif ($opcion == 8) {
            $self->{controlador_reportes}->menu_reportes();
        } elsif ($opcion == 9) {
            last;
        } else {
            print "\n✗ Opción inválida\n";
            UI::Utilidades::pausar();
        }
    }
}

1;