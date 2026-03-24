package JSONLoader;
use strict;
use utf8;
use warnings;
use JSON;

# ============================================================
# JSONLoader.pm - Carga masiva desde archivos JSON
# Maneja: inventario (MED, EQU, SUM) y usuarios departamentales
# ============================================================

sub new {
    my ($class, %args) = @_;
    return bless {
        avl_tree    => $args{avl_tree},
        bst_tree    => $args{bst_tree},
        btree       => $args{btree},
        med_list    => $args{med_list},
        prov_list   => $args{prov_list},
        matrix      => $args{matrix},
        log         => [],
    }, $class;
}

sub _log {
    my ($self, $type, $msg) = @_;
    push @{$self->{log}}, { type => $type, msg => $msg };
}

sub get_log { return @{$_[0]->{log}}; }
sub clear_log { $_[0]->{log} = []; }

# ============================================================
# Carga masiva de INVENTARIO
# ============================================================
sub load_inventory {
    my ($self, $filepath) = @_;
    $self->clear_log();

    unless (-f $filepath) {
        $self->_log("ERROR", "Archivo no encontrado: $filepath");
        return 0;
    }

    open(my $fh, '<:raw', $filepath) or do {
        $self->_log("ERROR", "No se pudo abrir: $filepath");
        return 0;
    };
    my $content = do { local $/; <$fh> };
    close($fh);

    my $data;
    eval { $data = decode_json($content); };
    if ($@) {
        $self->_log("ERROR", "JSON invalido: $@");
        return 0;
    }

    my $proveedores = $data->{proveedor} // [];
    my $total_ok = 0;
    my $total_err = 0;

    foreach my $prov (@$proveedores) {
        # Validar campos del proveedor
        unless ($prov->{nit} && $prov->{nombre}) {
            $self->_log("WARN", "Proveedor sin NIT o nombre, omitido.");
            next;
        }

        my $entrega_info = {
            fecha_entrega   => $prov->{fecha_entrega}   // 'N/A',
            numero_factura  => $prov->{numero_factura}  // 'N/A',
        };

        # Registrar proveedor en lista circular
        $self->{prov_list}->insert_or_update(
            $prov->{nit}, $prov->{nombre},
            $prov->{telefono} // '', $prov->{direccion} // '',
            $entrega_info
        );

        my $entregas = $prov->{entrega} // [];
        foreach my $item (@$entregas) {
            my ($ok, $err) = $self->_process_item($item, $prov->{nit}, $prov->{nombre});
            if ($ok) { $total_ok++; }
            else     { $total_err++; $self->_log("WARN", $err); }
        }
    }

    $self->_log("INFO", "Carga completada: $total_ok ítems insertados, $total_err omitidos.");
    return 1;
}

sub _process_item {
    my ($self, $item, $nit, $prov_nombre) = @_;

    # Validaciones comunes
    return (0, "Ítem sin tipo definido.") unless $item->{tipo};
    return (0, "Ítem sin código: tipo=$item->{tipo}") unless $item->{codigo};
    return (0, "Cantidad inválida para $item->{codigo}") unless defined $item->{cantidad} && $item->{cantidad} > 0;
    return (0, "Precio inválido para $item->{codigo}") unless defined $item->{precio_unitario} && $item->{precio_unitario} >= 0;

    my $tipo = uc($item->{tipo});

    if ($tipo eq 'MEDICAMENTO') {
        return (0, "MEDICAMENTO sin nombre: $item->{codigo}") unless $item->{nombre};
        # Registrar en matriz dispersa
        $self->{matrix}->add($nit, $prov_nombre, $item->{fabricante} // 'Desconocido', $item->{cantidad});
        my ($ok, $msg) = $self->{med_list}->insert(
            $item->{codigo}, $item->{nombre},
            $item->{principio_activo} // 'N/A',
            $item->{fabricante} // 'N/A',
            $item->{precio_unitario}, $item->{cantidad},
            $item->{fecha_vencimiento} // 'N/A',
            $item->{nivel_minimo} // 0
        );
        return ($ok, $msg);

    } elsif ($tipo eq 'EQUIPO') {
        return (0, "EQUIPO sin nombre: $item->{codigo}") unless $item->{nombre};
        $self->{matrix}->add($nit, $prov_nombre, $item->{fabricante} // 'Desconocido', $item->{cantidad});
        my ($ok, $msg) = $self->{bst_tree}->insert(
            $item->{codigo}, $item->{nombre},
            $item->{fabricante} // 'N/A',
            $item->{precio_unitario}, $item->{cantidad},
            $item->{fecha_ingreso} // 'N/A',
            $item->{nivel_minimo} // 0
        );
        return ($ok, $msg);

    } elsif ($tipo eq 'SUMINISTRO') {
        return (0, "SUMINISTRO sin nombre: $item->{codigo}") unless $item->{nombre};
        $self->{matrix}->add($nit, $prov_nombre, $item->{fabricante} // 'Desconocido', $item->{cantidad});
        my ($ok, $msg) = $self->{btree}->insert(
            $item->{codigo}, $item->{nombre},
            $item->{fabricante} // 'N/A',
            $item->{precio_unitario}, $item->{cantidad},
            $item->{fecha_vencimiento} // 'N/A',
            $item->{nivel_minimo} // 0
        );
        return ($ok, $msg);

    } else {
        return (0, "Tipo desconocido '$item->{tipo}' para código $item->{codigo}");
    }
}

# ============================================================
# Carga masiva de USUARIOS
# ============================================================
sub load_users {
    my ($self, $filepath) = @_;
    $self->clear_log();

    unless (-f $filepath) {
        $self->_log("ERROR", "Archivo no encontrado: $filepath");
        return 0;
    }

    open(my $fh, '<:raw', $filepath) or do {
        $self->_log("ERROR", "No se pudo abrir: $filepath");
        return 0;
    };
    my $content = do { local $/; <$fh> };
    close($fh);

    my $data;
    eval { $data = decode_json($content); };
    if ($@) {
        $self->_log("ERROR", "JSON invalido: $@");
        return 0;
    }

    my $usuarios = $data->{usuarios} // [];
    my $total_ok  = 0;
    my $total_err = 0;

    my %tipos_validos = map { $_ => 1 } qw(TIPO-01 TIPO-02 TIPO-03 TIPO-04 TIPO-05);
    my %deps_validos  = map { $_ => 1 } qw(DEP-ADM DEP-MED DEP-CIR DEP-LAB DEP-FAR);

    foreach my $u (@$usuarios) {
        # Validar campos obligatorios
        unless ($u->{numero_colegio} && $u->{nombre_completo} && $u->{tipo_usuario} && $u->{departamento} && $u->{contrasena}) {
            $self->_log("WARN", "Usuario incompleto omitido: " . ($u->{numero_colegio} // 'sin colegio'));
            $total_err++;
            next;
        }
        unless (exists $tipos_validos{$u->{tipo_usuario}}) {
            $self->_log("WARN", "Tipo inválido '$u->{tipo_usuario}' para $u->{numero_colegio}");
            $total_err++;
            next;
        }
        unless (exists $deps_validos{$u->{departamento}}) {
            $self->_log("WARN", "Departamento inválido '$u->{departamento}' para $u->{numero_colegio}");
            $total_err++;
            next;
        }

        my ($ok, $msg) = $self->{avl_tree}->insert(
            $u->{numero_colegio},
            $u->{nombre_completo},
            $u->{tipo_usuario},
            $u->{departamento},
            $u->{especialidad} // '',
            $u->{contrasena}
        );
        if ($ok) { $total_ok++; $self->_log("INFO", $msg); }
        else     { $total_err++; $self->_log("WARN", $msg); }
    }

    $self->_log("INFO", "Usuarios cargados: $total_ok exitosos, $total_err omitidos.");
    return 1;
}

1;