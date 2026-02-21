package Modelos::Medicamento;
use strict;
use warnings;

sub new {
    my ($class, %args) = @_;
    
    my $self = {
        codigo            => $args{codigo},
        nombre            => $args{nombre},
        principio_activo  => $args{principio_activo},
        laboratorio       => $args{laboratorio},
        cantidad          => $args{cantidad} || 0,
        fecha_vencimiento => $args{fecha_vencimiento},
        precio            => $args{precio},
        nivel_minimo      => $args{nivel_minimo} || 0
    };
    
    bless $self, $class;
    return $self;
}

# Validación completa
sub validar {
    my ($self) = @_;
    
    # Validar código
    return 0 unless defined $self->{codigo} && $self->{codigo} ne '';
    return 0 if $self->{codigo} =~ /\s/;  # No espacios en blanco
    
    # Validar nombre
    return 0 unless defined $self->{nombre} && $self->{nombre} ne '';
    
    # Validar principio activo
    return 0 unless defined $self->{principio_activo} && $self->{principio_activo} ne '';
    
    # Validar laboratorio
    return 0 unless defined $self->{laboratorio} && $self->{laboratorio} ne '';
    
    # Validar cantidad (debe ser número >= 0)
    return 0 unless defined $self->{cantidad} && $self->{cantidad} =~ /^\d+$/;
    return 0 if $self->{cantidad} < 0;
    
    # Validar precio (debe ser número > 0)
    return 0 unless defined $self->{precio} && $self->{precio} =~ /^\d+\.?\d*$/;
    return 0 if $self->{precio} <= 0;
    
    # Validar fecha vencimiento (formato YYYY-MM-DD)
    return 0 unless defined $self->{fecha_vencimiento};
    return 0 unless $self->{fecha_vencimiento} =~ /^\d{4}-\d{2}-\d{2}$/;
    
    # Validar nivel mínimo
    return 0 unless defined $self->{nivel_minimo} && $self->{nivel_minimo} =~ /^\d+$/;
    return 0 if $self->{nivel_minimo} < 0;
    
    return 1;
}

# Getters
sub get_codigo { $_[0]->{codigo} }
sub get_nombre { $_[0]->{nombre} }
sub get_principio_activo { $_[0]->{principio_activo} }
sub get_laboratorio { $_[0]->{laboratorio} }
sub get_cantidad { $_[0]->{cantidad} }
sub get_precio { $_[0]->{precio} }
sub get_fecha_vencimiento { $_[0]->{fecha_vencimiento} }
sub get_nivel_minimo { $_[0]->{nivel_minimo} }

# Setters
sub set_cantidad { $_[0]->{cantidad} = $_[1]; }
sub set_precio { $_[0]->{precio} = $_[1]; }

# Verificar si está bajo stock
sub esta_bajo_stock {
    my ($self) = @_;
    return $self->{cantidad} < $self->{nivel_minimo};
}

# Verificar si está agotado
sub esta_agotado {
    my ($self) = @_;
    return $self->{cantidad} == 0;
}

# Verificar si está próximo a vencer (30 días)
sub proximo_vencer {
    my ($self) = @_;
    
    # Obtener fecha actual
    my ($year, $mon, $day) = (localtime)[5,4,3];
    $year += 1900;
    $mon += 1;
    my $fecha_actual = sprintf("%04d-%02d-%02d", $year, $mon, $day);
    
    # Comparación simple (en producción usar Date::Calc)
    my ($y_ven, $m_ven, $d_ven) = split('-', $self->{fecha_vencimiento});
    my ($y_act, $m_act, $d_act) = split('-', $fecha_actual);
    
    # Calcular diferencia aproximada en días
    my $diff_anios = ($y_ven - $y_act) * 365;
    my $diff_meses = ($m_ven - $m_act) * 30;
    my $diff_dias = $d_ven - $d_act;
    
    my $total_dias = $diff_anios + $diff_meses + $diff_dias;
    
    return $total_dias > 0 && $total_dias <= 30;
}

# Verificar si ya venció
sub esta_vencido {
    my ($self) = @_;
    
    my ($year, $mon, $day) = (localtime)[5,4,3];
    $year += 1900;
    $mon += 1;
    my $fecha_actual = sprintf("%04d-%02d-%02d", $year, $mon, $day);
    
    return $self->{fecha_vencimiento} lt $fecha_actual;
}

# Convertir a hash
sub to_hash {
    my ($self) = @_;
    return { %$self };
}

# Convertir a string
sub to_string {
    my ($self) = @_;
    
    my $str = "=" x 70 . "\n";
    $str .= sprintf "Código: %-20s | Nombre: %s\n", $self->{codigo}, $self->{nombre};
    $str .= sprintf "Principio Activo: %s\n", $self->{principio_activo};
    $str .= sprintf "Laboratorio: %-25s | Precio: Q%.2f\n", $self->{laboratorio}, $self->{precio};
    $str .= sprintf "Cantidad: %-15d | Nivel Mínimo: %d\n", $self->{cantidad}, $self->{nivel_minimo};
    $str .= sprintf "Fecha Vencimiento: %s\n", $self->{fecha_vencimiento};
    
    # Alertas
    if ($self->esta_vencido()) {
        $str .= "⚠️  ALERTA: Medicamento VENCIDO\n";
    } elsif ($self->proximo_vencer()) {
        $str .= "⚠️  ALERTA: Próximo a vencer (< 30 días)\n";
    }
    
    if ($self->esta_agotado()) {
        $str .= "❌ ALERTA: AGOTADO\n";
    } elsif ($self->esta_bajo_stock()) {
        $str .= "⚠️  ALERTA: Stock bajo el nivel mínimo\n";
    }
    
    $str .= "=" x 70 . "\n";
    
    return $str;
}

1;