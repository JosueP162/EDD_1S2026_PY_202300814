package Controladores::ControladorAdmin;
use strict;
use warnings;
use lib '../../';
use Modelos::Medicamento;
use Modelos::Proveedor;
use Modelos::Entrega;
use Servicios::ServicioInventario;
use Servicios::ServicioProveedores;
use Servicios::ServicioSolicitudes;
use Servicios::ServicioArchivos;
use UI::Utilidades;

sub new {
    my ($class) = @_;
    my $self = {
        srv_inventario  => Servicios::ServicioInventario->new(),
        srv_proveedores => Servicios::ServicioProveedores->new(),
        srv_solicitudes => Servicios::ServicioSolicitudes->new(),
        srv_archivos    => Servicios::ServicioArchivos->new(),
        matriz_precios  => undef
    };
    bless $self, $class;
    return $self;
}

sub set_matriz_precios {
    my ($self, $matriz) = @_;
    $self->{matriz_precios} = $matriz;
}

# ========================================
# MÉTODO 1: REGISTRAR MEDICAMENTO
# ========================================
sub registrar_medicamento {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    REGISTRAR MEDICAMENTO\n";
    print "=" x 70 . "\n\n";
    
    print "Código del medicamento: ";
    my $codigo = UI::Utilidades::leer_linea();
    
    # Verificar si ya existe
    if (defined $self->{srv_inventario}->buscar_medicamento($codigo)) {
        print "\n✗ ERROR: Ya existe un medicamento con código '$codigo'\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "Nombre comercial: ";
    my $nombre = UI::Utilidades::leer_linea();
    
    print "Principio activo: ";
    my $principio = UI::Utilidades::leer_linea();
    
    print "Laboratorio fabricante: ";
    my $laboratorio = UI::Utilidades::leer_linea();
    
    print "Cantidad en stock: ";
    my $cantidad = UI::Utilidades::leer_numero();
    
    print "Fecha de vencimiento (YYYY-MM-DD): ";
    my $fecha = UI::Utilidades::leer_linea();
    
    print "Precio unitario (Q): ";
    my $precio = UI::Utilidades::leer_numero();
    
    print "Nivel mínimo de reorden: ";
    my $nivel = UI::Utilidades::leer_numero();
    
    # Crear medicamento
    my $medicamento = Modelos::Medicamento->new(
        codigo            => $codigo,
        nombre            => $nombre,
        principio_activo  => $principio,
        laboratorio       => $laboratorio,
        cantidad          => $cantidad,
        fecha_vencimiento => $fecha,
        precio            => $precio,
        nivel_minimo      => $nivel
    );
    
    # Validar
    if ($medicamento->validar()) {
        $self->{srv_inventario}->agregar_medicamento($medicamento);
        
        # Agregar a matriz dispersa
        if (defined $self->{matriz_precios}) {
            $self->{matriz_precios}->insertar($laboratorio, $nombre, {
                codigo   => $codigo,
                precio   => $precio,
                cantidad => $cantidad
            });
        }
        
        print "\n" . "=" x 70 . "\n";
        print "✓ Medicamento registrado exitosamente\n";
        print "=" x 70 . "\n";
        UI::Utilidades::pausar();
        return 1;
    } else {
        print "\n" . "=" x 70 . "\n";
        print "✗ ERROR: Los datos ingresados son inválidos\n";
        print "=" x 70 . "\n";
        UI::Utilidades::pausar();
        return 0;
    }
}

# ========================================
# MÉTODO 2: CARGA MASIVA DE MEDICAMENTOS
# ========================================
sub carga_masiva_medicamentos {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    CARGA MASIVA DE MEDICAMENTOS (CSV)\n";
    print "=" x 70 . "\n\n";
    
    print "Ruta del archivo CSV: ";
    my $archivo = UI::Utilidades::leer_linea();
    
    # Verificar que el archivo existe
    unless (-e $archivo) {
        print "\n✗ ERROR: El archivo '$archivo' no existe\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    my $contador = 0;
    my $errores = 0;
    
    print "\nProcesando archivo...\n\n";
    
    eval {
        $contador = $self->{srv_archivos}->cargar_csv_medicamentos($archivo, sub {
            my ($datos) = @_;
            
            my $med = Modelos::Medicamento->new(%$datos);
            
            if ($med->validar()) {
                # Verificar si ya existe
                if (defined $self->{srv_inventario}->buscar_medicamento($datos->{codigo})) {
                    print "⚠  Código $datos->{codigo} ya existe, omitiendo...\n";
                    $errores++;
                } else {
                    $self->{srv_inventario}->agregar_medicamento($med);
                    
                    # Agregar a matriz
                    if (defined $self->{matriz_precios}) {
                        $self->{matriz_precios}->insertar(
                            $datos->{laboratorio},
                            $datos->{nombre},
                            {
                                codigo   => $datos->{codigo},
                                precio   => $datos->{precio},
                                cantidad => $datos->{cantidad}
                            }
                        );
                    }
                    print "✓ Cargado: $datos->{codigo} - $datos->{nombre}\n";
                }
            } else {
                print "✗ Error en código $datos->{codigo}: datos inválidos\n";
                $errores++;
            }
        });
    };
    
    if ($@) {
        print "\n✗ ERROR al procesar archivo: $@\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "\n" . "=" x 70 . "\n";
    print "✓ Carga masiva completada\n";
    print "  - Medicamentos cargados: $contador\n";
    print "  - Errores/Omitidos: $errores\n";
    print "=" x 70 . "\n";
    UI::Utilidades::pausar();
    return 1;
}

# ========================================
# MÉTODO 3: GESTIONAR PROVEEDORES (SUBMENÚ)
# ========================================
sub gestionar_proveedores {
    my ($self) = @_;
    
    while (1) {
        UI::Utilidades::limpiar_pantalla();
        print "=" x 70 . "\n";
        print "    GESTIONAR PROVEEDORES\n";
        print "=" x 70 . "\n\n";
        print "1. Registrar nuevo proveedor\n";
        print "2. Listar todos los proveedores\n";
        print "3. Ver entregas de un proveedor\n";
        print "4. Volver al menú anterior\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            $self->registrar_proveedor();
        } elsif ($opcion == 2) {
            $self->listar_proveedores();
        } elsif ($opcion == 3) {
            $self->ver_entregas_proveedor();
        } elsif ($opcion == 4) {
            last;
        } else {
            print "\n✗ Opción inválida\n";
            UI::Utilidades::pausar();
        }
    }
}

# ========================================
# MÉTODO 3.1: REGISTRAR PROVEEDOR
# ========================================
sub registrar_proveedor {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    REGISTRAR PROVEEDOR\n";
    print "=" x 70 . "\n\n";
    
    print "NIT del proveedor: ";
    my $nit = UI::Utilidades::leer_linea();
    
    # Verificar si ya existe
    if (defined $self->{srv_proveedores}->buscar_proveedor($nit)) {
        print "\n✗ ERROR: Ya existe un proveedor con NIT '$nit'\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "Nombre de la empresa: ";
    my $nombre = UI::Utilidades::leer_linea();
    
    print "Contacto principal: ";
    my $contacto = UI::Utilidades::leer_linea();
    
    print "Teléfono: ";
    my $telefono = UI::Utilidades::leer_linea();
    
    print "Dirección: ";
    my $direccion = UI::Utilidades::leer_linea();
    
    my $proveedor = Modelos::Proveedor->new(
        nit       => $nit,
        nombre    => $nombre,
        contacto  => $contacto,
        telefono  => $telefono,
        direccion => $direccion
    );
    
    $self->{srv_proveedores}->registrar_proveedor($proveedor);
    
    print "\n" . "=" x 70 . "\n";
    print "✓ Proveedor registrado exitosamente\n";
    print "=" x 70 . "\n";
    UI::Utilidades::pausar();
    return 1;
}

# ========================================
# MÉTODO 3.2: LISTAR PROVEEDORES
# ========================================
sub listar_proveedores {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    PROVEEDORES REGISTRADOS\n";
    print "=" x 70 . "\n\n";
    
    my $proveedores = $self->{srv_proveedores}->listar_proveedores();
    
    if (@$proveedores == 0) {
        print "No hay proveedores registrados en el sistema\n";
    } else {
        my $num = 1;
        foreach my $prov (@$proveedores) {
            print "Proveedor #$num\n";
            print "-" x 70 . "\n";
            print $prov->to_string();
            print "\n";
            $num++;
        }
        print "=" x 70 . "\n";
        print "Total de proveedores: " . scalar(@$proveedores) . "\n";
    }
    
    UI::Utilidades::pausar();
}

# ========================================
# MÉTODO 3.3: VER ENTREGAS DE PROVEEDOR
# ========================================
sub ver_entregas_proveedor {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    VER ENTREGAS DE PROVEEDOR\n";
    print "=" x 70 . "\n\n";
    
    print "NIT del proveedor: ";
    my $nit = UI::Utilidades::leer_linea();
    
    my $proveedor = $self->{srv_proveedores}->buscar_proveedor($nit);
    
    unless (defined $proveedor) {
        print "\n✗ ERROR: Proveedor con NIT '$nit' no encontrado\n";
        UI::Utilidades::pausar();
        return;
    }
    
    print "\n" . "=" x 70 . "\n";
    print "Proveedor: " . $proveedor->get_nombre() . "\n";
    print "=" x 70 . "\n\n";
    
    my $entregas = $self->{srv_proveedores}->obtener_entregas_proveedor($nit);
    
    if (@$entregas == 0) {
        print "No hay entregas registradas para este proveedor\n";
    } else {
        my $num = 1;
        foreach my $entrega (@$entregas) {
            print "Entrega #$num\n";
            print "-" x 70 . "\n";
            print $entrega->to_string() . "\n\n";
            $num++;
        }
        print "=" x 70 . "\n";
        print "Total de entregas: " . scalar(@$entregas) . "\n";
    }
    
    UI::Utilidades::pausar();
}

# ========================================
# MÉTODO 4: REGISTRAR ENTREGA DE PROVEEDOR
# ========================================
sub registrar_entrega {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    REGISTRAR ENTREGA DE PROVEEDOR\n";
    print "=" x 70 . "\n\n";
    
    print "NIT del proveedor: ";
    my $nit = UI::Utilidades::leer_linea();
    
    # Verificar que el proveedor existe
    unless (defined $self->{srv_proveedores}->buscar_proveedor($nit)) {
        print "\n✗ ERROR: Proveedor con NIT '$nit' no encontrado\n";
        print "   Debe registrar el proveedor primero (opción 3)\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "Fecha de entrega (YYYY-MM-DD): ";
    my $fecha = UI::Utilidades::leer_linea();
    
    print "Número de factura: ";
    my $num_factura = UI::Utilidades::leer_linea();
    
    print "Código del medicamento: ";
    my $codigo_med = UI::Utilidades::leer_linea();
    
    # Verificar que el medicamento existe
    my $medicamento = $self->{srv_inventario}->buscar_medicamento($codigo_med);
    unless (defined $medicamento) {
        print "\n✗ ERROR: Medicamento con código '$codigo_med' no encontrado\n";
        print "   Debe registrar el medicamento primero (opción 1 o 2)\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    print "Cantidad entregada: ";
    my $cantidad = UI::Utilidades::leer_numero();
    
    if ($cantidad <= 0) {
        print "\n✗ ERROR: La cantidad debe ser mayor a 0\n";
        UI::Utilidades::pausar();
        return 0;
    }
    
    # Crear entrega
    my $entrega = Modelos::Entrega->new(
        nit_proveedor => $nit,
        fecha         => $fecha,
        num_factura   => $num_factura,
        codigo_med    => $codigo_med,
        cantidad      => $cantidad
    );
    
    # Registrar entrega
    $self->{srv_proveedores}->registrar_entrega($entrega);
    
    # Actualizar inventario
    $self->{srv_inventario}->actualizar_cantidad($codigo_med, $cantidad);
    
    print "\n" . "=" x 70 . "\n";
    print "✓ Entrega registrada exitosamente\n";
    print "✓ Inventario actualizado:\n";
    print "  - Medicamento: $medicamento->{nombre}\n";
    print "  - Cantidad anterior: " . ($medicamento->{cantidad} - $cantidad) . "\n";
    print "  - Cantidad agregada: $cantidad\n";
    print "  - Cantidad actual: $medicamento->{cantidad}\n";
    print "=" x 70 . "\n";
    UI::Utilidades::pausar();
    return 1;
}

# ========================================
# MÉTODO 5: PROCESAR SOLICITUDES
# ========================================
sub procesar_solicitudes {
    my ($self) = @_;
    
    my $pendientes = $self->{srv_solicitudes}->contar_pendientes();
    
    if ($pendientes == 0) {
        UI::Utilidades::limpiar_pantalla();
        print "=" x 70 . "\n";
        print "    PROCESAR SOLICITUDES DE REABASTECIMIENTO\n";
        print "=" x 70 . "\n\n";
        print "✓ No hay solicitudes pendientes en este momento\n";
        UI::Utilidades::pausar();
        return;
    }
    
    while ($self->{srv_solicitudes}->contar_pendientes() > 0) {
        UI::Utilidades::limpiar_pantalla();
        print "=" x 70 . "\n";
        print "    PROCESAR SOLICITUDES DE REABASTECIMIENTO\n";
        print "=" x 70 . "\n\n";
        
        my $solicitud = $self->{srv_solicitudes}->obtener_primera_pendiente();
        
        print $solicitud->to_string() . "\n";
        print "=" x 70 . "\n";
        print "Solicitudes pendientes: " . $self->{srv_solicitudes}->contar_pendientes() . "\n\n";
        
        # Verificar disponibilidad
        my $disponible = $self->{srv_inventario}->verificar_disponibilidad(
            $solicitud->get_codigo_med(),
            $solicitud->get_cantidad()
        );
        
        if ($disponible) {
            print "✓ Stock DISPONIBLE para esta solicitud\n\n";
        } else {
            print "⚠  Stock INSUFICIENTE para esta solicitud\n\n";
        }
        
        print "1. Aprobar solicitud\n";
        print "2. Rechazar solicitud\n";
        print "3. Ver siguiente (sin procesar esta)\n";
        print "4. Salir del procesamiento\n\n";
        print "Seleccione una opción: ";
        
        my $opcion = UI::Utilidades::leer_numero();
        
        if ($opcion == 1) {
            # Aprobar
            if ($disponible) {
                # Actualizar inventario
                $self->{srv_inventario}->actualizar_cantidad(
                    $solicitud->get_codigo_med(),
                    -$solicitud->get_cantidad()
                );
                
                $self->{srv_solicitudes}->procesar_primera_solicitud(1);
                
                print "\n✓ Solicitud APROBADA\n";
                print "✓ Inventario actualizado\n";
            } else {
                print "\n✗ No se puede aprobar: stock insuficiente\n";
                print "¿Desea rechazar esta solicitud? (s/n): ";
                my $resp = UI::Utilidades::leer_linea();
                if (lc($resp) eq 's') {
                    $self->{srv_solicitudes}->procesar_primera_solicitud(0);
                    print "✓ Solicitud RECHAZADA\n";
                }
            }
            UI::Utilidades::pausar();
            
        } elsif ($opcion == 2) {
            # Rechazar
            $self->{srv_solicitudes}->procesar_primera_solicitud(0);
            print "\n✓ Solicitud RECHAZADA\n";
            UI::Utilidades::pausar();
            
        } elsif ($opcion == 3) {
            # Ver siguiente (no hacer nada)
            next;
            
        } elsif ($opcion == 4) {
            # Salir
            last;
        }
    }
    
    if ($self->{srv_solicitudes}->contar_pendientes() == 0) {
        UI::Utilidades::limpiar_pantalla();
        print "=" x 70 . "\n";
        print "✓ Todas las solicitudes han sido procesadas\n";
        print "=" x 70 . "\n";
        UI::Utilidades::pausar();
    }
}

# ========================================
# MÉTODO 6: VISUALIZAR INVENTARIO COMPLETO
# ========================================
sub visualizar_inventario {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    INVENTARIO COMPLETO DE MEDICAMENTOS\n";
    print "=" x 70 . "\n\n";
    
    my $medicamentos = $self->{srv_inventario}->listar_todos();
    
    if (@$medicamentos == 0) {
        print "No hay medicamentos registrados en el inventario\n";
    } else {
        foreach my $med (@$medicamentos) {
            print $med->to_string();
            print "\n";
        }
        
        print "\n" . "=" x 70 . "\n";
        print "Total de medicamentos: " . scalar(@$medicamentos) . "\n";
        
        # Estadísticas
        my $bajo_stock = $self->{srv_inventario}->obtener_medicamentos_bajo_stock();
        if (@$bajo_stock > 0) {
            print "⚠  Medicamentos con stock bajo: " . scalar(@$bajo_stock) . "\n";
        }
        print "=" x 70 . "\n";
    }
    
    UI::Utilidades::pausar();
}

# ========================================
# MÉTODO 7: CONSULTAR INVENTARIO POR MEDICAMENTO
# ========================================
sub consultar_por_medicamento {
    my ($self) = @_;
    
    UI::Utilidades::limpiar_pantalla();
    print "=" x 70 . "\n";
    print "    CONSULTAR PRECIOS POR MEDICAMENTO\n";
    print "=" x 70 . "\n\n";
    
    print "Nombre del medicamento: ";
    my $nombre = UI::Utilidades::leer_linea();
    
    unless (defined $self->{matriz_precios}) {
        print "\n✗ ERROR: Sistema de precios no inicializado\n";
        UI::Utilidades::pausar();
        return;
    }
    
    my $resultados = $self->{matriz_precios}->consultar_medicamento($nombre);
    
    if (@$resultados == 0) {
        print "\n✗ No se encontraron resultados para '$nombre'\n";
        print "   Verifique el nombre exacto del medicamento\n";
    } else {
        print "\n" . "=" x 70 . "\n";
        print "MEDICAMENTO: $nombre\n";
        print "=" x 70 . "\n\n";
        
        # Ordenar por precio
        my @ordenados = sort { $a->{precio} <=> $b->{precio} } @$resultados;
        
        my $num = 1;
        foreach my $res (@ordenados) {
            printf "%d. Laboratorio: %-30s\n", $num, $res->{laboratorio};
            printf "   Precio Unitario: Q%-10.2f\n", $res->{precio};
            printf "   Cantidad Disponible: %-10d\n", $res->{cantidad};
            printf "   Código: %s\n", $res->{codigo};
            print "-" x 70 . "\n";
            $num++;
        }
        
        print "\n" . "=" x 70 . "\n";
        printf "Precio más bajo: Q%.2f (%s)\n", $ordenados[0]->{precio}, $ordenados[0]->{laboratorio};
        printf "Precio más alto: Q%.2f (%s)\n", $ordenados[-1]->{precio}, $ordenados[-1]->{laboratorio};
        print "=" x 70 . "\n";
    }
    
    UI::Utilidades::pausar();
}

# Getters para acceso desde ControladorReportes
sub get_srv_inventario { return $_[0]->{srv_inventario}; }
sub get_srv_proveedores { return $_[0]->{srv_proveedores}; }
sub get_srv_solicitudes { return $_[0]->{srv_solicitudes}; }
sub get_matriz_precios { return $_[0]->{matriz_precios}; }

1;