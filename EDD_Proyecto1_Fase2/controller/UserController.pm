package UserController;
use strict;
use utf8;
use warnings;

# ============================================================
# UserController.pm - Lógica para usuarios médicos
# Control de permisos por departamento
# ============================================================

# Tabla de permisos: departamento => tipos de usuario permitidos + acceso a inventario
my %PERMISSIONS = (
    'DEP-ADM' => { tipos => ['TIPO-05'], acceso => ['MEDICAMENTOS','EQUIPO','SUMINISTROS'] },
    'DEP-MED' => { tipos => ['TIPO-01','TIPO-03'], acceso => ['MEDICAMENTOS','SUMINISTROS'] },
    'DEP-CIR' => { tipos => ['TIPO-02','TIPO-03'], acceso => ['EQUIPO','SUMINISTROS'] },
    'DEP-LAB' => { tipos => ['TIPO-04'], acceso => ['EQUIPO'] },
    'DEP-FAR' => { tipos => ['TIPO-03'], acceso => ['MEDICAMENTOS'] },
);

my %DEP_NAMES = (
    'DEP-ADM' => 'Administración General',
    'DEP-MED' => 'Medicina General y Consulta Externa',
    'DEP-CIR' => 'Cirugía y Quirófanos',
    'DEP-LAB' => 'Laboratorio Clínico',
    'DEP-FAR' => 'Farmacia Hospitalaria',
);

my %TIPO_NAMES = (
    'TIPO-01' => 'Médico General',
    'TIPO-02' => 'Médico Especialista / Cirujano',
    'TIPO-03' => 'Enfermero/a',
    'TIPO-04' => 'Técnico de Laboratorio',
    'TIPO-05' => 'Personal Administrativo',
);

sub new {
    my ($class, %args) = @_;
    return bless {
        avl_tree  => $args{avl_tree},
        bst_tree  => $args{bst_tree},
        btree     => $args{btree},
        med_list  => $args{med_list},
    }, $class;
}

# --- Autenticar usuario médico (busca en AVL) ---
sub authenticate {
    my ($self, $numero_colegio, $contrasena) = @_;
    my $node = $self->{avl_tree}->search($numero_colegio);
    return (0, "Credenciales incorrectas.", undef) unless defined $node;
    return (0, "Credenciales incorrectas.", undef) unless $node->{contrasena} eq $contrasena;
    return (1, "Bienvenido, $node->{nombre_completo}.", $node);
}

# --- Obtener nombre del departamento ---
sub get_dep_name {
    my ($self, $dep_code) = @_;
    return $DEP_NAMES{$dep_code} // $dep_code;
}

# --- Obtener nombre del tipo de usuario ---
sub get_tipo_name {
    my ($self, $tipo_code) = @_;
    return $TIPO_NAMES{$tipo_code} // $tipo_code;
}

# --- Verificar si usuario puede acceder a tipo de inventario ---
sub can_access {
    my ($self, $user_node, $inventory_type) = @_;
    my $dep = $user_node->{departamento};
    return 0 unless exists $PERMISSIONS{$dep};
    my @accesos = @{$PERMISSIONS{$dep}{acceso}};
    return grep { $_ eq uc($inventory_type) } @accesos;
}

# --- Obtener accesos del usuario ---
sub get_user_access {
    my ($self, $user_node) = @_;
    my $dep = $user_node->{departamento};
    return () unless exists $PERMISSIONS{$dep};
    return @{$PERMISSIONS{$dep}{acceso}};
}

# --- Consultar medicamento (Lista Doble) ---
sub search_medication {
    my ($self, $user_node, $codigo) = @_;
    unless ($self->can_access($user_node, 'MEDICAMENTOS')) {
        return (0, "Acceso denegado: su departamento no tiene permiso para consultar medicamentos.", undef);
    }
    my $node = $self->{med_list}->search($codigo);
    return (0, "Medicamento '$codigo' no encontrado.", undef) unless defined $node;
    my $alert = ($node->{cantidad} <= $node->{nivel_minimo}) ? " ⚠ STOCK BAJO" : "";
    return (1, "Medicamento encontrado$alert.", $node);
}

# --- Consultar equipo (BST) ---
sub search_equipment {
    my ($self, $user_node, $codigo) = @_;
    unless ($self->can_access($user_node, 'EQUIPO')) {
        return (0, "Acceso denegado: su departamento no tiene permiso para consultar equipos.", undef);
    }
    my $node = $self->{bst_tree}->search($codigo);
    return (0, "Equipo '$codigo' no encontrado.", undef) unless defined $node;
    my $alert = ($node->{cantidad} <= $node->{nivel_minimo}) ? " ⚠ STOCK BAJO" : "";
    return (1, "Equipo encontrado$alert.", $node);
}

# --- Consultar suministro (BTree) ---
sub search_supply {
    my ($self, $user_node, $codigo) = @_;
    unless ($self->can_access($user_node, 'SUMINISTROS')) {
        return (0, "Acceso denegado: su departamento no tiene permiso para consultar suministros.", undef);
    }
    my $node = $self->{btree}->search($codigo);
    return (0, "Suministro '$codigo' no encontrado.", undef) unless defined $node;
    my $alert = ($node->{cantidad} <= $node->{nivel_minimo}) ? " ⚠ STOCK BAJO" : "";
    return (1, "Suministro encontrado$alert.", $node);
}

# --- Obtener inventario completo (para vista general según permisos) ---
sub get_visible_inventory {
    my ($self, $user_node) = @_;
    my %result;
    if ($self->can_access($user_node, 'MEDICAMENTOS')) {
        $result{medicamentos} = [$self->{med_list}->get_all()];
    }
    if ($self->can_access($user_node, 'EQUIPO')) {
        $result{equipos} = [$self->{bst_tree}->inorder()];
    }
    if ($self->can_access($user_node, 'SUMINISTROS')) {
        $result{suministros} = [$self->{btree}->inorder()];
    }
    return %result;
}

# --- Actualizar perfil (nombre y contraseña) ---
sub update_profile {
    my ($self, $user_node, $nuevo_nombre, $nueva_contrasena) = @_;
    return $self->{avl_tree}->update_user(
        $user_node->{numero_colegio},
        $nuevo_nombre,
        $nueva_contrasena
    );
}

# --- Getters de constantes para la vista ---
sub get_all_dep_names  { return %DEP_NAMES; }
sub get_all_tipo_names { return %TIPO_NAMES; }

1;