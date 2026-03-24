package AdminController;
use strict;
use utf8;
use warnings;

# ============================================================
# AdminController.pm - Lógica de funciones del administrador
# ============================================================

my $ADMIN_USER = 'AdminHospital';
my $ADMIN_PASS = 'MedTrack2025';

sub new {
    my ($class, %args) = @_;
    return bless {
        avl_tree    => $args{avl_tree},
        bst_tree    => $args{bst_tree},
        btree       => $args{btree},
        med_list    => $args{med_list},
        prov_list   => $args{prov_list},
        matrix      => $args{matrix},
        json_loader => $args{json_loader},
        reports_dir => $args{reports_dir} // './reports',
    }, $class;
}

# --- Autenticar administrador ---
sub authenticate {
    my ($self, $user, $pass) = @_;
    return ($user eq $ADMIN_USER && $pass eq $ADMIN_PASS);
}

# ============================================================
# GESTIÓN BST - Equipos Médicos
# ============================================================
sub bst_insert {
    my ($self, $codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min) = @_;
    return $self->{bst_tree}->insert($codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min);
}

sub bst_search {
    my ($self, $codigo) = @_;
    my $node = $self->{bst_tree}->search($codigo);
    return $node;
}

sub bst_delete {
    my ($self, $codigo) = @_;
    return $self->{bst_tree}->delete($codigo);
}

sub bst_inorder   { return $_[0]->{bst_tree}->inorder(); }
sub bst_preorder  { return $_[0]->{bst_tree}->preorder(); }
sub bst_postorder { return $_[0]->{bst_tree}->postorder(); }

# ============================================================
# GESTIÓN ÁRBOL B - Suministros Médicos
# ============================================================
sub btree_insert {
    my ($self, $codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min) = @_;
    return $self->{btree}->insert($codigo, $nombre, $fabricante, $precio, $cantidad, $fecha, $nivel_min);
}

sub btree_search {
    my ($self, $codigo) = @_;
    return $self->{btree}->search($codigo);
}

sub btree_delete {
    my ($self, $codigo) = @_;
    return $self->{btree}->delete($codigo);
}

sub btree_inorder { return $_[0]->{btree}->inorder(); }

# ============================================================
# GESTIÓN AVL - Personal Médico
# ============================================================
sub avl_insert {
    my ($self, $nc, $nombre, $tipo, $dep, $esp, $pass) = @_;
    return $self->{avl_tree}->insert($nc, $nombre, $tipo, $dep, $esp, $pass);
}

sub avl_search {
    my ($self, $nc) = @_;
    return $self->{avl_tree}->search($nc);
}

sub avl_delete {
    my ($self, $nc) = @_;
    return $self->{avl_tree}->delete($nc);
}

sub avl_inorder   { return $_[0]->{avl_tree}->inorder(); }
sub avl_preorder  { return $_[0]->{avl_tree}->preorder(); }
sub avl_postorder { return $_[0]->{avl_tree}->postorder(); }

# ============================================================
# GESTIÓN MATRIZ DISPERSA
# ============================================================
sub matrix_get_all_rows { return $_[0]->{matrix}->get_row_keys(); }
sub matrix_get_row      { return $_[0]->{matrix}->get_row($_[1]); }
sub matrix_get_col_keys { return $_[0]->{matrix}->get_col_keys(); }
sub matrix_get_cell     { return $_[0]->{matrix}->get_cell($_[1], $_[2]); }

# ============================================================
# CARGA MASIVA
# ============================================================
sub load_inventory_json {
    my ($self, $filepath) = @_;
    my $ok = $self->{json_loader}->load_inventory($filepath);
    my @log = $self->{json_loader}->get_log();
    return ($ok, \@log);
}

sub load_users_json {
    my ($self, $filepath) = @_;
    my $ok = $self->{json_loader}->load_users($filepath);
    my @log = $self->{json_loader}->get_log();
    return ($ok, \@log);
}

# ============================================================
# REPORTES GRAPHVIZ
# ============================================================
sub _run_graphviz {
    my ($self, $dot_file, $out_file) = @_;
    my $cmd = "dot -Tpng \"$dot_file\" -o \"$out_file\" 2>&1";
    my $result = `$cmd`;
    return ($? == 0, $result);
}

sub generate_report_avl {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/avl_report.dot";
    my $png = "$self->{reports_dir}/avl_report.png";
    $self->{avl_tree}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_report_bst {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/bst_report.dot";
    my $png = "$self->{reports_dir}/bst_report.png";
    $self->{bst_tree}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_report_btree {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/btree_report.dot";
    my $png = "$self->{reports_dir}/btree_report.png";
    $self->{btree}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_report_matrix {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/matrix_report.dot";
    my $png = "$self->{reports_dir}/matrix_report.png";
    $self->{matrix}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_report_medlist {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/medlist_report.dot";
    my $png = "$self->{reports_dir}/medlist_report.png";
    $self->{med_list}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_report_provlist {
    my ($self) = @_;
    my $dot = "$self->{reports_dir}/provlist_report.dot";
    my $png = "$self->{reports_dir}/provlist_report.png";
    $self->{prov_list}->generate_dot($dot);
    return $self->_run_graphviz($dot, $png);
}

sub generate_all_reports {
    my ($self) = @_;
    my @results;
    push @results, ['AVL',      $self->generate_report_avl()];
    push @results, ['BST',      $self->generate_report_bst()];
    push @results, ['BTree',    $self->generate_report_btree()];
    push @results, ['Matriz',   $self->generate_report_matrix()];
    push @results, ['MedList',  $self->generate_report_medlist()];
    push @results, ['ProvList', $self->generate_report_provlist()];
    return @results;
}

# Accesos para inventario en tabla
sub get_all_meds       { return $_[0]->{med_list}->get_all(); }
sub get_all_provs      { return $_[0]->{prov_list}->get_all(); }
sub get_reports_dir    { return $_[0]->{reports_dir}; }

1;