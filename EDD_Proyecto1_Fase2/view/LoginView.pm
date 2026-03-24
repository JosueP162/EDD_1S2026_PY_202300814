package LoginView;
use strict;
use utf8;
use warnings;
use Gtk3 -init;
use Glib qw(TRUE FALSE);

# ============================================================
# LoginView.pm - Pantalla de inicio (tema claro)
# ============================================================

sub new {
    my ($class, %args) = @_;
    my $self = bless {
        admin_ctrl => $args{admin_ctrl},
        user_ctrl  => $args{user_ctrl},
        on_admin   => $args{on_admin},
        on_user    => $args{on_user},
    }, $class;
    $self->_build_ui();
    return $self;
}

sub _build_ui {
    my ($self) = @_;

    my $css_data = join('',
        "window { background-color: #f5f6fa; }\n",
        ".header-box { background-color: #2c3e50; padding: 16px; }\n",
        ".header-label { color: white; font-size: 20px; font-weight: bold; }\n",
        ".subtitle-label { color: #95a5a6; font-size: 11px; }\n",
        ".form-label { color: #2c3e50; font-size: 12px; font-weight: bold; }\n",
        ".form-entry { background-color: white; color: #2c3e50;\n",
        "    border: 1px solid #bdc3c7; border-radius: 4px; padding: 6px; font-size: 13px; }\n",
        ".form-entry:focus { border-color: #2980b9; }\n",
        ".btn-primary { background-color: #2980b9; color: white; border: none;\n",
        "    border-radius: 5px; padding: 8px 20px; font-size: 13px; font-weight: bold; }\n",
        ".btn-primary:hover { background-color: #1f6fa8; }\n",
        ".btn-secondary { background-color: #ecf0f1; color: #2c3e50;\n",
        "    border: 1px solid #bdc3c7; border-radius: 5px; padding: 6px 14px; }\n",
        ".error-label   { color: #c0392b; font-size: 11px; font-weight: bold; }\n",
        ".success-label { color: #27ae60; font-size: 11px; font-weight: bold; }\n",
        ".info-text { color: #2c3e50; font-size: 12px; }\n",
    );
    my $css = Gtk3::CssProvider->new();
    $css->load_from_data([unpack('C*', $css_data)]);
    my $screen = Gtk3::Gdk::Screen::get_default();
    Gtk3::StyleContext::add_provider_for_screen($screen, $css, 600);

    $self->{window} = Gtk3::Window->new('toplevel');
    $self->{window}->set_title('EDD MedTrack - Hospital General San Carlos');
    $self->{window}->set_default_size(480, 540);
    $self->{window}->set_position('center');
    $self->{window}->set_resizable(FALSE);
    $self->{window}->signal_connect(destroy => sub { Gtk3::main_quit(); });

    my $main_box = Gtk3::Box->new('vertical', 0);

    # Header
    my $header = Gtk3::Box->new('vertical', 4);
    $header->get_style_context()->add_class('header-box');
    my $title = Gtk3::Label->new('EDD MEDTRACK');
    $title->get_style_context()->add_class('header-label');
    $title->set_halign('center');
    my $subtitle = Gtk3::Label->new('Hospital General San Carlos - Sistema de Gestion Hospitalaria');
    $subtitle->get_style_context()->add_class('subtitle-label');
    $subtitle->set_halign('center');
    $header->pack_start($title,    FALSE, FALSE, 4);
    $header->pack_start($subtitle, FALSE, FALSE, 2);
    $main_box->pack_start($header, FALSE, FALSE, 0);

    # Notebook
    my $notebook = Gtk3::Notebook->new();
    $notebook->set_margin_start(20); $notebook->set_margin_end(20);
    $notebook->set_margin_top(15);   $notebook->set_margin_bottom(15);

    my $login_page = $self->_build_login_tab();
    $notebook->append_page($login_page, Gtk3::Label->new('  Iniciar Sesion  '));

    my $reg_page = $self->_build_register_tab();
    $notebook->append_page($reg_page, Gtk3::Label->new('  Registro  '));

    my $info_page = $self->_build_info_tab();
    $notebook->append_page($info_page, Gtk3::Label->new('  Informacion  '));

    $main_box->pack_start($notebook, TRUE, TRUE, 0);
    $self->{window}->add($main_box);
}

sub _build_login_tab {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(40); $box->set_margin_end(40);
    $box->set_margin_top(20);   $box->set_margin_bottom(20);

    my $icon = Gtk3::Label->new('');
    $icon->set_markup('<span font="36">🏥</span>');
    $icon->set_halign('center');
    $box->pack_start($icon, FALSE, FALSE, 0);

    my $welcome = Gtk3::Label->new('');
    $welcome->set_markup('<span foreground="#2c3e50" font="13">Bienvenido al Sistema MedTrack</span>');
    $welcome->set_halign('center');
    $box->pack_start($welcome, FALSE, FALSE, 6);

    my $user_lbl = Gtk3::Label->new('Usuario / Numero de Colegio');
    $user_lbl->get_style_context()->add_class('form-label');
    $user_lbl->set_halign('start');
    $box->pack_start($user_lbl, FALSE, FALSE, 0);

    $self->{login_user} = Gtk3::Entry->new();
    $self->{login_user}->set_placeholder_text('AdminHospital  o  COL-XXXXX');
    $self->{login_user}->get_style_context()->add_class('form-entry');
    $box->pack_start($self->{login_user}, FALSE, FALSE, 0);

    my $pass_lbl = Gtk3::Label->new('Contrasena');
    $pass_lbl->get_style_context()->add_class('form-label');
    $pass_lbl->set_halign('start');
    $box->pack_start($pass_lbl, FALSE, FALSE, 4);

    $self->{login_pass} = Gtk3::Entry->new();
    $self->{login_pass}->set_visibility(FALSE);
    $self->{login_pass}->set_placeholder_text('........');
    $self->{login_pass}->get_style_context()->add_class('form-entry');
    $box->pack_start($self->{login_pass}, FALSE, FALSE, 0);

    $self->{login_msg} = Gtk3::Label->new('');
    $self->{login_msg}->get_style_context()->add_class('error-label');
    $self->{login_msg}->set_halign('center');
    $box->pack_start($self->{login_msg}, FALSE, FALSE, 2);

    my $btn = Gtk3::Button->new_with_label('Iniciar Sesion');
    $btn->get_style_context()->add_class('btn-primary');
    $btn->signal_connect(clicked => sub { $self->_on_login(); });
    $self->{login_pass}->signal_connect(activate => sub { $self->_on_login(); });
    $box->pack_start($btn, FALSE, FALSE, 4);

    return $box;
}

sub _on_login {
    my ($self) = @_;
    my $user = $self->{login_user}->get_text();
    my $pass = $self->{login_pass}->get_text();
    $self->{login_msg}->set_text('');

    if (!$user || !$pass) {
        $self->{login_msg}->set_text('Complete todos los campos.');
        return;
    }
    if ($self->{admin_ctrl}->authenticate($user, $pass)) {
        $self->{window}->hide();
        $self->{on_admin}->();
        return;
    }
    my ($ok, $msg, $node) = $self->{user_ctrl}->authenticate($user, $pass);
    if ($ok) {
        $self->{window}->hide();
        $self->{on_user}->($node);
        return;
    }
    $self->{login_msg}->set_text($msg);
    $self->{login_pass}->set_text('');
}

sub _build_register_tab {
    my ($self) = @_;
    my $scroll = Gtk3::ScrolledWindow->new();
    $scroll->set_policy('never', 'automatic');

    my $box = Gtk3::Box->new('vertical', 8);
    $box->set_margin_start(25); $box->set_margin_end(25);
    $box->set_margin_top(12);   $box->set_margin_bottom(12);

    my $title = Gtk3::Label->new('');
    $title->set_markup('<span font="13" weight="bold">Registrar Usuario Departamental</span>');
    $title->set_halign('center');
    $box->pack_start($title, FALSE, FALSE, 6);

    my $grid = Gtk3::Grid->new();
    $grid->set_column_spacing(10); $grid->set_row_spacing(6);

    my @fields = (
        ['reg_colegio',      'No. de Colegio *',    FALSE, 'COL-XXXXX'],
        ['reg_nombre',       'Nombre Completo *',    FALSE, 'Nombre Apellido'],
        ['reg_esp',          'Especialidad',          FALSE, 'Opcional'],
        ['reg_pass',         'Contrasena *',          TRUE,  '........'],
        ['reg_pass_confirm', 'Confirmar Contrasena *',TRUE,  '........'],
    );
    my $row = 0;
    for my $f (@fields) {
        my ($key, $text, $is_pass, $hint) = @$f;
        my $lbl = Gtk3::Label->new($text);
        $lbl->get_style_context()->add_class('form-label');
        $lbl->set_halign('start');
        $grid->attach($lbl, 0, $row, 1, 1);
        my $entry = Gtk3::Entry->new();
        $entry->set_visibility(!$is_pass);
        $entry->set_placeholder_text($hint);
        $entry->get_style_context()->add_class('form-entry');
        $entry->set_hexpand(TRUE);
        $grid->attach($entry, 1, $row, 1, 1);
        $self->{$key} = $entry;
        $row++;
    }

    my $tipo_lbl = Gtk3::Label->new('Tipo de Usuario *');
    $tipo_lbl->get_style_context()->add_class('form-label');
    $tipo_lbl->set_halign('start');
    $grid->attach($tipo_lbl, 0, $row, 1, 1);
    $self->{reg_tipo} = Gtk3::ComboBoxText->new();
    $self->{reg_tipo}->append_text($_) for (
        'TIPO-01 - Medico General','TIPO-02 - Especialista/Cirujano',
        'TIPO-03 - Enfermero/a','TIPO-04 - Tecnico Lab','TIPO-05 - Administrativo');
    $self->{reg_tipo}->set_active(0);
    $grid->attach($self->{reg_tipo}, 1, $row, 1, 1);
    $row++;

    my $dep_lbl = Gtk3::Label->new('Departamento *');
    $dep_lbl->get_style_context()->add_class('form-label');
    $dep_lbl->set_halign('start');
    $grid->attach($dep_lbl, 0, $row, 1, 1);
    $self->{reg_dep} = Gtk3::ComboBoxText->new();
    $self->{reg_dep}->append_text($_) for (
        'DEP-ADM - Administracion','DEP-MED - Medicina General',
        'DEP-CIR - Cirugia','DEP-LAB - Laboratorio','DEP-FAR - Farmacia');
    $self->{reg_dep}->set_active(0);
    $grid->attach($self->{reg_dep}, 1, $row, 1, 1);

    $box->pack_start($grid, FALSE, FALSE, 0);

    $self->{reg_msg} = Gtk3::Label->new('');
    $self->{reg_msg}->set_halign('center');
    $box->pack_start($self->{reg_msg}, FALSE, FALSE, 4);

    my $btn = Gtk3::Button->new_with_label('Registrarse');
    $btn->get_style_context()->add_class('btn-primary');
    $btn->signal_connect(clicked => sub { $self->_on_register(); });
    $box->pack_start($btn, FALSE, FALSE, 4);

    $scroll->add($box);
    return $scroll;
}

sub _on_register {
    my ($self) = @_;
    my $nc    = $self->{reg_colegio}->get_text();
    my $nom   = $self->{reg_nombre}->get_text();
    my $esp   = $self->{reg_esp}->get_text();
    my $pass  = $self->{reg_pass}->get_text();
    my $pass2 = $self->{reg_pass_confirm}->get_text();

    my @tipo_codes = ('TIPO-01','TIPO-02','TIPO-03','TIPO-04','TIPO-05');
    my $tipo = $tipo_codes[$self->{reg_tipo}->get_active()];
    my @dep_codes  = ('DEP-ADM','DEP-MED','DEP-CIR','DEP-LAB','DEP-FAR');
    my $dep  = $dep_codes[$self->{reg_dep}->get_active()];

    unless ($nc && $nom && $pass) {
        $self->_set_reg_msg("Complete los campos obligatorios.", 'error'); return;
    }
    if ($pass ne $pass2) {
        $self->_set_reg_msg("Las contrasenas no coinciden.", 'error'); return;
    }
    if (length($pass) < 6) {
        $self->_set_reg_msg("La contrasena debe tener al menos 6 caracteres.", 'error'); return;
    }
    my ($ok, $msg) = $self->{admin_ctrl}->avl_insert($nc, $nom, $tipo, $dep, $esp, $pass);
    if ($ok) {
        $self->_set_reg_msg($msg, 'success');
        $self->{$_}->set_text('') for qw(reg_colegio reg_nombre reg_pass reg_pass_confirm reg_esp);
    } else {
        $self->_set_reg_msg($msg, 'error');
    }
}

sub _set_reg_msg {
    my ($self, $text, $type) = @_;
    $self->{reg_msg}->set_text($text);
    $self->{reg_msg}->get_style_context()->remove_class('error-label');
    $self->{reg_msg}->get_style_context()->remove_class('success-label');
    $self->{reg_msg}->get_style_context()->add_class($type eq 'error' ? 'error-label' : 'success-label');
}

sub _build_info_tab {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(25); $box->set_margin_end(25);
    $box->set_margin_top(15);   $box->set_margin_bottom(15);

    my @lines = (
        ['EDD MedTrack - Fase 2',                          14, TRUE],
        ['Sistema de Gestion Hospitalaria',                 11, FALSE],
        ['Universidad San Carlos de Guatemala',             11, FALSE],
        ['Facultad de Ingenieria - Escuela de Ciencias y Sistemas', 10, FALSE],
        ['', 4, FALSE],
        ['Estructuras de Datos - Seccion C  |  1S 2026',  11, TRUE],
        ['', 4, FALSE],
        ['Desarrollador:',                                  11, TRUE],
        ['Josue Geovany Yahir Perez Avendano',             13, TRUE],
        ['Carne: 202300814',                               11, FALSE],
        ['', 4, FALSE],
        ['Auxiliar: Giovanni Saul Concoha Cax',            10, FALSE],
        ['Fecha: Marzo 2026',                              10, FALSE],
        ['', 4, FALSE],
        ['Tecnologias: Perl 5  +  GTK3  +  Graphviz',     10, FALSE],
        ['', 4, FALSE],
        ['Estructuras implementadas:',                      10, TRUE],
        ['  Arbol AVL  -  Personal medico',                10, FALSE],
        ['  Arbol BST  -  Equipos medicos',                10, FALSE],
        ['  Arbol B Orden 4  -  Suministros',              10, FALSE],
        ['  Lista Doblemente Enlazada  -  Medicamentos',   10, FALSE],
        ['  Lista Circular Doble  -  Proveedores',         10, FALSE],
        ['  Matriz Dispersa  -  Proveedor vs Fabricante',  10, FALSE],
    );
    for my $line (@lines) {
        my ($text, $size, $bold) = @$line;
        my $lbl = Gtk3::Label->new('');
        my $w = $bold ? 'bold' : 'normal';
        $lbl->set_markup("<span font='$size' weight='$w' foreground='#2c3e50'>$text</span>");
        $lbl->set_halign('start');
        $box->pack_start($lbl, FALSE, FALSE, 0);
    }
    return $box;
}

sub show { $_[0]->{window}->show_all(); }
sub hide { $_[0]->{window}->hide(); }

1;