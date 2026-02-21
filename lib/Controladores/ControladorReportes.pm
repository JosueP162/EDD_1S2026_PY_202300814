package Controladores::ControladorReportes;
use strict;
use warnings;
use lib '../../';
use Reportes::GeneradorGraphviz;
use UI::Utilidades;

sub new {
    my ($class, $controlador_admin) = @_;
    my $self = {
        controlador => $controlador_admin,
        generador   => Reportes::GeneradorGraphviz->new()
    };
    bless $self, $class;
    return $self;
}

sub menu_reportes {
    my ($self) = @_;
    
    while (1) {
        UI::Utilidades::limpiar_pantalla();
        UI::Utilidades::mostrar_titulo("GENERAR REPORTES GRAPHVIZ");
        
        print "1. Reporte Lista Doblemente Enlazada (Inventario)\n";
        print "2. Reporte Lista Circular Doblemente Enlazada (Solicitudes)\n";
        print "3. Reporte Lista Circular de Listas (Proveedores)\n";
        print "4. Reporte Matriz Dispersa (Precios)\n";
        print "5. Generar Todos los Reportes\n";
        print "6. Volver\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            $self->generar_reporte_inventario();
        } elsif ($opcion == 2) {
            $self->generar_reporte_solicitudes();
        } elsif ($opcion == 3) {
            $self->generar_reporte_proveedores();
        } elsif ($opcion == 4) {
            $self->generar_reporte_matriz();
        } elsif ($opcion == 5) {
            $self->generar_todos_reportes();
        } elsif ($opcion == 6) {
            last;
        }
    }
}

sub generar_reporte_inventario {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "Generando reporte de inventario...\n";
    
    my $inventario = $self->{controlador}{srv_inventario}->get_inventario();
    my $dot = $inventario->generar_dot();
    
    $self->{generador}->guardar_y_compilar(
        'reportes/inventario',
        $dot,
        'Lista Doblemente Enlazada - Inventario'
    );
    
    print "✓ Reporte generado: reportes/inventario.png\n";
    UI::Utilidades::pausar();
}

sub generar_reporte_solicitudes {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "Generando reporte de solicitudes...\n";
    
    my $solicitudes = $self->{controlador}{srv_solicitudes}->get_lista_solicitudes();
    my $dot = $solicitudes->generar_dot();
    
    $self->{generador}->guardar_y_compilar(
        'reportes/solicitudes',
        $dot,
        'Lista Circular Doblemente Enlazada - Solicitudes'
    );
    
    print "✓ Reporte generado: reportes/solicitudes.png\n";
    UI::Utilidades::pausar();
}

sub generar_reporte_proveedores {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "Generando reporte de proveedores...\n";
    
    my $proveedores_hash = $self->{controlador}{srv_proveedores}->get_proveedores_hash();
    my $dot = $self->_generar_dot_proveedores($proveedores_hash);
    
    $self->{generador}->guardar_y_compilar(
        'reportes/proveedores',
        $dot,
        'Lista Circular de Listas - Proveedores'
    );
    
    print "✓ Reporte generado: reportes/proveedores.png\n";
    UI::Utilidades::pausar();
}

sub _generar_dot_proveedores {
    my ($self, $proveedores_hash) = @_;
    
    my $dot = "digraph Proveedores {\n";
    $dot .= "    rankdir=TB;\n";
    $dot .= "    node [shape=box];\n\n";
    
    my @nits = sort keys %$proveedores_hash;
    
    # Lista circular de proveedores (horizontal)
    $dot .= "    // Lista circular de proveedores\n";
    $dot .= "    subgraph cluster_proveedores {\n";
    $dot .= "        label=\"Proveedores\";\n";
    $dot .= "        rankdir=LR;\n";
    
    for my $i (0 .. $#nits) {
        my $nit = $nits[$i];
        my $prov = $proveedores_hash->{$nit}{info};
        $dot .= "        prov_$i [label=\"" . $prov->get_nombre() . "\\nNIT: $nit\"];\n";
    }
    
    # Conexiones circulares
    for my $i (0 .. $#nits) {
        my $next = ($i + 1) % scalar(@nits);
        $dot .= "        prov_$i -> prov_$next;\n";
    }
    
    $dot .= "    }\n\n";
    
    # Listas de entregas
    for my $i (0 .. $#nits) {
        my $nit = $nits[$i];
        my $entregas_lista = $proveedores_hash->{$nit}{entregas};
        
        $dot .= "    // Entregas del proveedor $i\n";
        $dot .= "    subgraph cluster_entregas_$i {\n";
        $dot .= "        label=\"Entregas\";\n";
        $dot .= "        style=filled;\n";
        $dot .= "        color=lightgrey;\n";
        
        my @entregas;
        $entregas_lista->recorrer(sub {
            my ($entrega) = @_;
            push @entregas, $entrega;
        });
        
        if (@entregas > 0) {
            for my $j (0 .. $#entregas) {
                my $e = $entregas[$j];
                $dot .= "        ent_${i}_$j [label=\"Factura: $e->{num_factura}\\n";
                $dot .= "Med: $e->{codigo_med}\\nCant: $e->{cantidad}\" shape=note];\n";
            }
            
            # Conectar entregas
            for my $j (0 .. $#entregas - 1) {
                $dot .= "        ent_${i}_$j -> ent_${i}_" . ($j + 1) . ";\n";
            }
        } else {
            $dot .= "        ent_${i}_empty [label=\"Sin entregas\" shape=note style=dashed];\n";
        }
        
        $dot .= "    }\n\n";
        
        # Conectar proveedor con sus entregas
        if (@entregas > 0) {
            $dot .= "    prov_$i -> ent_${i}_0 [style=dashed];\n";
        } else {
            $dot .= "    prov_$i -> ent_${i}_empty [style=dashed];\n";
        }
    }
    
    $dot .= "}\n";
    return $dot;
}

sub generar_reporte_matriz {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "Generando reporte de matriz dispersa...\n";
    
    my $matriz = $self->{controlador}{matriz_precios};
    my $dot = $matriz->generar_dot();
    
    $self->{generador}->guardar_y_compilar(
        'reportes/matriz',
        $dot,
        'Matriz Dispersa - Comparación de Precios'
    );
    
    print "✓ Reporte generado: reportes/matriz.png\n";
    UI::Utilidades::pausar();
}

sub generar_todos_reportes {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "Generando todos los reportes...\n\n";
    
    print "1/4 - Inventario...\n";
    $self->generar_reporte_inventario();
    
    print "2/4 - Solicitudes...\n";
    $self->generar_reporte_solicitudes();
    
    print "3/4 - Proveedores...\n";
    $self->generar_reporte_proveedores();
    
    print "4/4 - Matriz...\n";
    $self->generar_reporte_matriz();
    
    print "\n✓ Todos los reportes generados exitosamente\n";
    UI::Utilidades::pausar();
}

1;