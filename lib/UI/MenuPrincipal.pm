package UI::MenuPrincipal;
use strict;
use warnings;
use lib '../../';
use UI::Utilidades;
use UI::MenuAdmin;
use UI::MenuUsuario;
use Modelos::Usuario;

sub new {
    my ($class) = @_;
    my $self = {
        usuarios => $class->_cargar_usuarios()
    };
    bless $self, $class;
    return $self;
}

sub _cargar_usuarios {
    # En producción, cargar desde JSON
    return {
        'admin' => Modelos::Usuario->new(
            codigo_depto => 'admin',
            nombre_depto => 'Administración',
            password     => 'admin123',
            tipo         => 'admin'
        ),
        'CARDIO' => Modelos::Usuario->new(
            codigo_depto => 'CARDIO',
            nombre_depto => 'Cardiología',
            password     => 'cardio123',
            tipo         => 'departamental'
        ),
        'TRAUMA' => Modelos::Usuario->new(
            codigo_depto => 'TRAUMA',
            nombre_depto => 'Traumatología',
            password     => 'trauma123',
            tipo         => 'departamental'
        )
    };
}

sub mostrar {
    my ($self) = @_;
    
    while (1) {
        UI::Utilidades::limpiar_pantalla();
        UI::Utilidades::mostrar_titulo("EDD MEDTRACK - HOSPITAL GENERAL SAN CARLOS");
        
        print "1. Iniciar Sesión como Administrador\n";
        print "2. Iniciar Sesión como Usuario Departamental\n";
        print "3. Salir\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            $self->login_admin();
        } elsif ($opcion == 2) {
            $self->login_usuario();
        } elsif ($opcion == 3) {
            print "\n¡Gracias por usar EDD MedTrack!\n";
            last;
        } else {
            print "\n✗ Opción inválida\n";
            UI::Utilidades::pausar();
        }
    }
}

sub login_admin {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=== LOGIN ADMINISTRADOR ===\n\n";
    
    print "Usuario: ";
    my $usuario = UI::Utilidades::leer_linea();
    
    print "Contraseña: ";
    my $password = UI::Utilidades::leer_linea();
    
    if (exists $self->{usuarios}{$usuario} && 
        $self->{usuarios}{$usuario}->get_tipo() eq 'admin' &&
        $self->{usuarios}{$usuario}->autenticar($usuario, $password)) {
        
        my $menu = UI::MenuAdmin->new($self->{usuarios}{$usuario});
        $menu->mostrar();
    } else {
        print "\n✗ Credenciales inválidas\n";
        UI::Utilidades::pausar();
    }
}

sub login_usuario {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=== LOGIN USUARIO DEPARTAMENTAL ===\n\n";
    
    print "Código de departamento: ";
    my $codigo = UI::Utilidades::leer_linea();
    
    print "Contraseña: ";
    my $password = UI::Utilidades::leer_linea();
    
    if (exists $self->{usuarios}{$codigo} && 
        $self->{usuarios}{$codigo}->get_tipo() eq 'departamental' &&
        $self->{usuarios}{$codigo}->autenticar($codigo, $password)) {
        
        my $menu = UI::MenuUsuario->new($self->{usuarios}{$codigo});
        $menu->mostrar();
    } else {
        print "\n✗ Credenciales inválidas\n";
        UI::Utilidades::pausar();
    }
}

1;