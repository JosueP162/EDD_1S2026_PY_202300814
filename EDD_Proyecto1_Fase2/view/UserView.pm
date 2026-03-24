package UserView;
use strict;
use utf8;
use warnings;
use Gtk3 -init;
use Glib qw(TRUE FALSE);

# ============================================================
# UserView.pm - Panel de usuario medico (tema claro)
# ============================================================

sub new {
    my ($class, %args) = @_;
    my $self = bless {
        ctrl      => $args{ctrl},
        user_node => $args{user_node},
        on_logout => $args{on_logout},
    }, $class;
    $self->_build_ui();
    return $self;
}

sub _apply_css {
    my $css_data = join('',
        "window { background-color: #f5f6fa; }\n",
        ".sidebar { background-color: #2c3e50; }\n",
        ".sidebar-btn { background-color: transparent; color: #ecf0f1; border: none;\n",
        "    border-radius: 0; padding: 10px 16px; font-size: 12px; }\n",
        ".sidebar-btn:hover { background-color: #34495e; }\n",
        ".sidebar-btn-active { background-color: #27ae60; color: white; font-weight: bold; }\n",
        ".topbar { background-color: #27ae60; padding: 8px 16px; }\n",
        ".topbar-title { color: white; font-size: 14px; font-weight: bold; }\n",
        ".form-label { color: #2c3e50; font-size: 11px; font-weight: bold; }\n",
        ".form-entry { background-color: white; color: #2c3e50;\n",
        "    border: 1px solid #bdc3c7; border-radius: 3px; padding: 4px; }\n",
        ".btn-primary   { background-color: #27ae60; color: white; border: none;\n",
        "    border-radius: 4px; padding: 6px 14px; font-weight: bold; }\n",
        ".btn-secondary { background-color: #ecf0f1; color: #2c3e50;\n",
        "    border: 1px solid #bdc3c7; border-radius: 4px; padding: 5px 10px; }\n",
        ".btn-danger    { background-color: #c0392b; color: white; border: none;\n",
        "    border-radius: 4px; padding: 5px 10px; }\n",
        ".msg-ok  { color: #27ae60; font-size: 11px; font-weight: bold; }\n",
        ".msg-err { color: #c0392b; font-size: 11px; font-weight: bold; }\n",
        ".alert-label { color: #e67e22; font-size: 12px; font-weight: bold; }\n",
        ".info-label  { color: #2c3e50; font-size: 12px; }\n",
    );
    my $css = Gtk3::CssProvider->new();
    $css->load_from_data([unpack('C*', $css_data)]);
    my $screen = Gtk3::Gdk::Screen::get_default();
    Gtk3::StyleContext::add_provider_for_screen($screen, $css, 600);
}

sub _build_ui {
    my ($self) = @_;
    $self->_apply_css();

    $self->{window} = Gtk3::Window->new('toplevel');
    my $nom = $self->{user_node}{nombre_completo};
    $self->{window}->set_title("EDD MedTrack - $nom");
    $self->{window}->set_default_size(950, 620);
    $self->{window}->set_position('center');
    $self->{window}->signal_connect(destroy => sub { Gtk3::main_quit(); });

    my @accesos = $self->{ctrl}->get_user_access($self->{user_node});
    my $dep  = $self->{user_node}{departamento};
    my $tipo = $self->{user_node}{tipo_usuario};

    my $main_box = Gtk3::Box->new('horizontal', 0);

    # SIDEBAR
    my $sidebar = Gtk3::Box->new('vertical', 0);
    $sidebar->get_style_context()->add_class('sidebar');
    $sidebar->set_size_request(185, -1);

    my $title_lbl = Gtk3::Label->new('');
    $title_lbl->set_markup('<span foreground="white" font="12" weight="bold">EDD MedTrack</span>');
    $title_lbl->set_halign('start');
    $title_lbl->set_margin_start(12); $title_lbl->set_margin_top(12); $title_lbl->set_margin_bottom(2);
    $sidebar->pack_start($title_lbl, FALSE, FALSE, 0);

    my $usr_dep = $self->{ctrl}->get_dep_name($dep);
    my $dep_lbl = Gtk3::Label->new('');
    $dep_lbl->set_markup("<span foreground=\"#95a5a6\" font=\"9\">$usr_dep</span>");
    $dep_lbl->set_line_wrap(TRUE);
    $dep_lbl->set_margin_start(12); $dep_lbl->set_margin_end(8); $dep_lbl->set_margin_bottom(6);
    $sidebar->pack_start($dep_lbl, FALSE, FALSE, 0);
    $sidebar->pack_start(Gtk3::Separator->new('horizontal'), FALSE, FALSE, 0);

    $self->{user_sidebar_btns} = {};
    $self->_add_sidebar_btn($sidebar, 'Inicio',        'panel_home');
    $self->_add_sidebar_btn($sidebar, 'Medicamentos',  'panel_med')    if grep { $_ eq 'MEDICAMENTOS' } @accesos;
    $self->_add_sidebar_btn($sidebar, 'Equipos',       'panel_equ')    if grep { $_ eq 'EQUIPO'       } @accesos;
    $self->_add_sidebar_btn($sidebar, 'Suministros',   'panel_sum')    if grep { $_ eq 'SUMINISTROS'  } @accesos;
    $self->_add_sidebar_btn($sidebar, 'Mi Perfil',     'panel_perfil');

    $sidebar->pack_start(Gtk3::Box->new('vertical', 0), TRUE, TRUE, 0);

    my $logout_btn = Gtk3::Button->new_with_label('Cerrar Sesion');
    $logout_btn->get_style_context()->add_class('btn-danger');
    $logout_btn->set_margin_start(10); $logout_btn->set_margin_end(10); $logout_btn->set_margin_bottom(8);
    $logout_btn->signal_connect(clicked => sub {
        $self->{window}->hide();
        $self->{on_logout}->();
    });
    $sidebar->pack_end($logout_btn, FALSE, FALSE, 0);
    $main_box->pack_start($sidebar, FALSE, FALSE, 0);

    # CONTENT
    my $content = Gtk3::Box->new('vertical', 0);
    my $topbar = Gtk3::Box->new('horizontal', 10);
    $topbar->get_style_context()->add_class('topbar');
    $self->{user_topbar_title} = Gtk3::Label->new('Bienvenido');
    $self->{user_topbar_title}->get_style_context()->add_class('topbar-title');
    $self->{user_topbar_title}->set_halign('start');

    my $tipo_nombre = $self->{ctrl}->get_tipo_name($tipo);
    my $usr_info_lbl = Gtk3::Label->new("$nom  |  $tipo_nombre");
    $usr_info_lbl->get_style_context()->add_class('form-label');
    $usr_info_lbl->set_markup("<span foreground='white' font='11'>$nom  |  $tipo_nombre</span>");
    $usr_info_lbl->set_halign('end'); $usr_info_lbl->set_hexpand(TRUE);

    $topbar->pack_start($self->{user_topbar_title}, FALSE, FALSE, 0);
    $topbar->pack_end($usr_info_lbl, FALSE, FALSE, 0);
    $content->pack_start($topbar, FALSE, FALSE, 0);

    $self->{user_stack} = Gtk3::Stack->new();
    $self->{user_stack}->set_transition_type('none');
    $self->{user_stack}->add_named($self->_build_panel_home(\@accesos), 'panel_home');
    $self->{user_stack}->add_named($self->_build_panel_med(),           'panel_med');
    $self->{user_stack}->add_named($self->_build_panel_equ(),           'panel_equ');
    $self->{user_stack}->add_named($self->_build_panel_sum(),           'panel_sum');
    $self->{user_stack}->add_named($self->_build_panel_perfil(),        'panel_perfil');

    $content->pack_start($self->{user_stack}, TRUE, TRUE, 0);
    $main_box->pack_start($content, TRUE, TRUE, 0);
    $self->{window}->add($main_box);
    $self->_show_user_panel('panel_home');
}

sub _add_sidebar_btn {
    my ($self, $sidebar, $label, $key) = @_;
    my $btn = Gtk3::Button->new_with_label("  $label");
    $btn->get_style_context()->add_class('sidebar-btn');
    $btn->set_relief('none');
    my $k = $key;
    $btn->signal_connect(clicked => sub { $self->_show_user_panel($k); });
    $sidebar->pack_start($btn, FALSE, FALSE, 0);
    $self->{user_sidebar_btns}{$k} = $btn;
}

sub _show_user_panel {
    my ($self, $key) = @_;
    $self->{user_stack}->set_visible_child_name($key);
    my %titles = (
        panel_home   => 'Panel Principal',
        panel_med    => 'Consultar Medicamentos',
        panel_equ    => 'Consultar Equipos Medicos',
        panel_sum    => 'Consultar Suministros',
        panel_perfil => 'Mi Perfil',
    );
    $self->{user_topbar_title}->set_text($titles{$key} // '');
    for my $k (keys %{$self->{user_sidebar_btns}}) {
        $self->{user_sidebar_btns}{$k}->get_style_context()->remove_class('sidebar-btn-active');
    }
    $self->{user_sidebar_btns}{$key}->get_style_context()->add_class('sidebar-btn-active')
        if exists $self->{user_sidebar_btns}{$key};
}

# --- Panel Inicio ---
sub _build_panel_home {
    my ($self, $accesos_ref) = @_;
    my $box = Gtk3::Box->new('vertical', 15);
    $box->set_margin_start(30); $box->set_margin_top(20);

    my $node = $self->{user_node};
    my $dep_name = $self->{ctrl}->get_dep_name($node->{departamento});
    my $tipo_name = $self->{ctrl}->get_tipo_name($node->{tipo_usuario});

    my $title = Gtk3::Label->new('');
    $title->set_markup("<span font='15' weight='bold'>Bienvenido, $node->{nombre_completo}</span>");
    $title->set_halign('start');
    $box->pack_start($title, FALSE, FALSE, 0);

    my $sub = Gtk3::Label->new('');
    $sub->set_markup("<span font='11' foreground='#7f8c8d'>$tipo_name  —  $dep_name</span>");
    $sub->set_halign('start');
    $box->pack_start($sub, FALSE, FALSE, 0);

    $box->pack_start(Gtk3::Separator->new('horizontal'), FALSE, FALSE, 5);

    my $acc_lbl = Gtk3::Label->new('');
    $acc_lbl->set_markup("<span font='11' weight='bold'>Inventario accesible:</span>");
    $acc_lbl->set_halign('start');
    $box->pack_start($acc_lbl, FALSE, FALSE, 0);

    my %nombres = (MEDICAMENTOS => 'Medicamentos', EQUIPO => 'Equipos Medicos', SUMINISTROS => 'Suministros');
    for my $acc (@$accesos_ref) {
        my $l = Gtk3::Label->new("  - " . ($nombres{$acc} // $acc));
        $l->get_style_context()->add_class('info-label');
        $l->set_halign('start');
        $box->pack_start($l, FALSE, FALSE, 0);
    }
    return $box;
}

# --- Panel Medicamentos ---
sub _build_panel_med {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(20); $box->set_margin_end(20); $box->set_margin_top(15);

    my $title = Gtk3::Label->new('');
    $title->set_markup('<span font="13" weight="bold">Consultar Medicamento</span>');
    $title->set_halign('start');
    $box->pack_start($title, FALSE, FALSE, 0);

    my $sb = Gtk3::Box->new('horizontal', 8);
    $self->{u_med_entry} = Gtk3::Entry->new();
    $self->{u_med_entry}->set_placeholder_text('Codigo del medicamento (ej: MED-001)');
    $self->{u_med_entry}->get_style_context()->add_class('form-entry');
    $self->{u_med_entry}->set_hexpand(TRUE);
    my $btn = Gtk3::Button->new_with_label('Consultar');
    $btn->get_style_context()->add_class('btn-primary');
    $btn->signal_connect(clicked => sub { $self->_user_search_med(); });
    $self->{u_med_entry}->signal_connect(activate => sub { $self->_user_search_med(); });
    $sb->pack_start($self->{u_med_entry}, TRUE, TRUE, 0);
    $sb->pack_start($btn, FALSE, FALSE, 0);
    $box->pack_start($sb, FALSE, FALSE, 0);

    $self->{u_med_result} = Gtk3::Box->new('vertical', 6);
    $box->pack_start($self->{u_med_result}, FALSE, FALSE, 0);
    return $box;
}

sub _user_search_med {
    my ($self) = @_;
    my $cod = $self->{u_med_entry}->get_text(); return unless $cod;
    $_->destroy() for $self->{u_med_result}->get_children();
    my ($ok, $msg, $node) = $self->{ctrl}->search_medication($self->{user_node}, $cod);
    if (!$ok) {
        my $lbl = Gtk3::Label->new("Error: $msg");
        $lbl->get_style_context()->add_class('msg-err');
        $self->{u_med_result}->pack_start($lbl, FALSE, FALSE, 0);
    } else {
        my @data = (
            ['Codigo',         $node->{codigo}],
            ['Nombre',         $node->{nombre}],
            ['Princ. Activo',  $node->{principio_activo}//'N/A'],
            ['Fabricante',     $node->{fabricante}],
            ['Precio',         sprintf("Q%.2f",$node->{precio})],
            ['Stock',          $node->{cantidad}],
            ['Nivel Minimo',   $node->{nivel_minimo}],
            ['Vencimiento',    $node->{fecha_venc}//'N/A'],
        );
        my $grid = Gtk3::Grid->new();
        $grid->set_column_spacing(16); $grid->set_row_spacing(6); $grid->set_margin_top(10);
        for my $i (0..$#data) {
            my $k = Gtk3::Label->new($data[$i][0].":");
            $k->get_style_context()->add_class('form-label'); $k->set_halign('end');
            my $v = Gtk3::Label->new($data[$i][1]);
            $v->get_style_context()->add_class('info-label'); $v->set_halign('start');
            $grid->attach($k, 0, $i, 1, 1); $grid->attach($v, 1, $i, 1, 1);
        }
        $self->{u_med_result}->pack_start($grid, FALSE, FALSE, 0);
        if ($node->{cantidad} <= $node->{nivel_minimo}) {
            my $alrt = Gtk3::Label->new("⚠ STOCK BAJO");
            $alrt->get_style_context()->add_class('alert-label');
            $self->{u_med_result}->pack_start($alrt, FALSE, FALSE, 4);
        }
    }
    $self->{u_med_result}->show_all();
}

# --- Panel Equipos ---
sub _build_panel_equ {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(20); $box->set_margin_end(20); $box->set_margin_top(15);

    my $title = Gtk3::Label->new('');
    $title->set_markup('<span font="13" weight="bold">Consultar Equipo Medico</span>');
    $title->set_halign('start');
    $box->pack_start($title, FALSE, FALSE, 0);

    my $sb = Gtk3::Box->new('horizontal', 8);
    $self->{u_equ_entry} = Gtk3::Entry->new();
    $self->{u_equ_entry}->set_placeholder_text('Codigo del equipo (ej: EQU-001)');
    $self->{u_equ_entry}->get_style_context()->add_class('form-entry');
    $self->{u_equ_entry}->set_hexpand(TRUE);
    my $btn = Gtk3::Button->new_with_label('Consultar');
    $btn->get_style_context()->add_class('btn-primary');
    $btn->signal_connect(clicked => sub { $self->_user_search_equ(); });
    $self->{u_equ_entry}->signal_connect(activate => sub { $self->_user_search_equ(); });
    $sb->pack_start($self->{u_equ_entry}, TRUE, TRUE, 0);
    $sb->pack_start($btn, FALSE, FALSE, 0);
    $box->pack_start($sb, FALSE, FALSE, 0);

    $self->{u_equ_result} = Gtk3::Box->new('vertical', 6);
    $box->pack_start($self->{u_equ_result}, FALSE, FALSE, 0);
    return $box;
}

sub _user_search_equ {
    my ($self) = @_;
    my $cod = $self->{u_equ_entry}->get_text(); return unless $cod;
    $_->destroy() for $self->{u_equ_result}->get_children();
    my ($ok, $msg, $node) = $self->{ctrl}->search_equipment($self->{user_node}, $cod);
    if (!$ok) {
        my $lbl = Gtk3::Label->new("Error: $msg");
        $lbl->get_style_context()->add_class('msg-err');
        $self->{u_equ_result}->pack_start($lbl, FALSE, FALSE, 0);
    } else {
        my @data = (
            ['Codigo',       $node->{codigo}],
            ['Nombre',       $node->{nombre}],
            ['Fabricante',   $node->{fabricante}],
            ['Precio',       sprintf("Q%.2f",$node->{precio_unitario})],
            ['Stock',        $node->{cantidad}],
            ['Nivel Minimo', $node->{nivel_minimo}],
            ['F. Ingreso',   $node->{fecha_ingreso}],
        );
        my $grid = Gtk3::Grid->new();
        $grid->set_column_spacing(16); $grid->set_row_spacing(6); $grid->set_margin_top(10);
        for my $i (0..$#data) {
            my $k = Gtk3::Label->new($data[$i][0].":");
            $k->get_style_context()->add_class('form-label'); $k->set_halign('end');
            my $v = Gtk3::Label->new($data[$i][1]);
            $v->get_style_context()->add_class('info-label'); $v->set_halign('start');
            $grid->attach($k, 0, $i, 1, 1); $grid->attach($v, 1, $i, 1, 1);
        }
        $self->{u_equ_result}->pack_start($grid, FALSE, FALSE, 0);
        if ($node->{cantidad} <= $node->{nivel_minimo}) {
            my $alrt = Gtk3::Label->new("⚠ STOCK BAJO");
            $alrt->get_style_context()->add_class('alert-label');
            $self->{u_equ_result}->pack_start($alrt, FALSE, FALSE, 4);
        }
    }
    $self->{u_equ_result}->show_all();
}

# --- Panel Suministros ---
sub _build_panel_sum {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(20); $box->set_margin_end(20); $box->set_margin_top(15);

    my $title = Gtk3::Label->new('');
    $title->set_markup('<span font="13" weight="bold">Consultar Suministro</span>');
    $title->set_halign('start');
    $box->pack_start($title, FALSE, FALSE, 0);

    my $sb = Gtk3::Box->new('horizontal', 8);
    $self->{u_sum_entry} = Gtk3::Entry->new();
    $self->{u_sum_entry}->set_placeholder_text('Codigo del suministro (ej: SUM-001)');
    $self->{u_sum_entry}->get_style_context()->add_class('form-entry');
    $self->{u_sum_entry}->set_hexpand(TRUE);
    my $btn = Gtk3::Button->new_with_label('Consultar');
    $btn->get_style_context()->add_class('btn-primary');
    $btn->signal_connect(clicked => sub { $self->_user_search_sum(); });
    $self->{u_sum_entry}->signal_connect(activate => sub { $self->_user_search_sum(); });
    $sb->pack_start($self->{u_sum_entry}, TRUE, TRUE, 0);
    $sb->pack_start($btn, FALSE, FALSE, 0);
    $box->pack_start($sb, FALSE, FALSE, 0);

    $self->{u_sum_result} = Gtk3::Box->new('vertical', 6);
    $box->pack_start($self->{u_sum_result}, FALSE, FALSE, 0);
    return $box;
}

sub _user_search_sum {
    my ($self) = @_;
    my $cod = $self->{u_sum_entry}->get_text(); return unless $cod;
    $_->destroy() for $self->{u_sum_result}->get_children();
    my ($ok, $msg, $node) = $self->{ctrl}->search_supply($self->{user_node}, $cod);
    if (!$ok) {
        my $lbl = Gtk3::Label->new("Error: $msg");
        $lbl->get_style_context()->add_class('msg-err');
        $self->{u_sum_result}->pack_start($lbl, FALSE, FALSE, 0);
    } else {
        my @data = (
            ['Codigo',       $node->{codigo}],
            ['Nombre',       $node->{nombre}],
            ['Fabricante',   $node->{fabricante}],
            ['Precio',       sprintf("Q%.2f",$node->{precio})],
            ['Stock',        $node->{cantidad}],
            ['Nivel Minimo', $node->{nivel_minimo}],
            ['Vencimiento',  $node->{fecha_venc}//'N/A'],
        );
        my $grid = Gtk3::Grid->new();
        $grid->set_column_spacing(16); $grid->set_row_spacing(6); $grid->set_margin_top(10);
        for my $i (0..$#data) {
            my $k = Gtk3::Label->new($data[$i][0].":");
            $k->get_style_context()->add_class('form-label'); $k->set_halign('end');
            my $v = Gtk3::Label->new($data[$i][1]);
            $v->get_style_context()->add_class('info-label'); $v->set_halign('start');
            $grid->attach($k, 0, $i, 1, 1); $grid->attach($v, 1, $i, 1, 1);
        }
        $self->{u_sum_result}->pack_start($grid, FALSE, FALSE, 0);
        if ($node->{cantidad} <= $node->{nivel_minimo}) {
            my $alrt = Gtk3::Label->new("⚠ STOCK BAJO");
            $alrt->get_style_context()->add_class('alert-label');
            $self->{u_sum_result}->pack_start($alrt, FALSE, FALSE, 4);
        }
    }
    $self->{u_sum_result}->show_all();
}

# --- Panel Perfil ---
sub _build_panel_perfil {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 12);
    $box->set_margin_start(40); $box->set_margin_end(40); $box->set_margin_top(20);

    my $lbl = Gtk3::Label->new('');
    $lbl->set_markup('<span font="15" weight="bold">Mi Perfil</span>');
    $lbl->set_halign('start');
    $box->pack_start($lbl, FALSE, FALSE, 0);

    my $node = $self->{user_node};
    my @info = (
        ['Numero de Colegio', $node->{numero_colegio}],
        ['Nombre Completo',   $node->{nombre_completo}],
        ['Tipo de Usuario',   $node->{tipo_usuario}],
        ['Departamento',      $node->{departamento}],
        ['Especialidad',      $node->{especialidad} // 'N/A'],
    );
    my $grid = Gtk3::Grid->new();
    $grid->set_column_spacing(16); $grid->set_row_spacing(8); $grid->set_margin_top(10);
    for my $i (0..$#info) {
        my $k = Gtk3::Label->new($info[$i][0].":");
        $k->get_style_context()->add_class('form-label'); $k->set_halign('end');
        my $v = Gtk3::Label->new($info[$i][1]);
        $v->get_style_context()->add_class('info-label'); $v->set_halign('start');
        $grid->attach($k, 0, $i, 1, 1); $grid->attach($v, 1, $i, 1, 1);
    }
    $box->pack_start($grid, FALSE, FALSE, 0);
    $box->pack_start(Gtk3::Separator->new('horizontal'), FALSE, FALSE, 10);

    my $edit_lbl = Gtk3::Label->new('');
    $edit_lbl->set_markup('<span font="12" weight="bold">Editar Perfil</span>');
    $edit_lbl->set_halign('start');
    $box->pack_start($edit_lbl, FALSE, FALSE, 0);

    my $nom_box = Gtk3::Box->new('horizontal', 8);
    my $nl = Gtk3::Label->new('Nuevo nombre:');
    $nl->get_style_context()->add_class('form-label');
    $self->{edit_nom} = Gtk3::Entry->new();
    $self->{edit_nom}->set_text($node->{nombre_completo});
    $self->{edit_nom}->get_style_context()->add_class('form-entry');
    $self->{edit_nom}->set_width_chars(30);
    $nom_box->pack_start($nl, FALSE, FALSE, 0);
    $nom_box->pack_start($self->{edit_nom}, FALSE, FALSE, 0);
    $box->pack_start($nom_box, FALSE, FALSE, 0);

    my $pass_box = Gtk3::Box->new('horizontal', 8);
    my $pl = Gtk3::Label->new('Nueva contrasena:');
    $pl->get_style_context()->add_class('form-label');
    $self->{edit_pass} = Gtk3::Entry->new();
    $self->{edit_pass}->set_visibility(FALSE);
    $self->{edit_pass}->set_placeholder_text('Dejar vacio para no cambiar');
    $self->{edit_pass}->get_style_context()->add_class('form-entry');
    $self->{edit_pass}->set_width_chars(25);
    $pass_box->pack_start($pl, FALSE, FALSE, 0);
    $pass_box->pack_start($self->{edit_pass}, FALSE, FALSE, 0);
    $box->pack_start($pass_box, FALSE, FALSE, 0);

    my $save_btn = Gtk3::Button->new_with_label('Guardar Cambios');
    $save_btn->get_style_context()->add_class('btn-primary');
    $save_btn->set_halign('start');
    $save_btn->signal_connect(clicked => sub { $self->_save_profile(); });
    $box->pack_start($save_btn, FALSE, FALSE, 0);

    $self->{perfil_msg} = Gtk3::Label->new('');
    $self->{perfil_msg}->get_style_context()->add_class('msg-ok');
    $self->{perfil_msg}->set_halign('start');
    $box->pack_start($self->{perfil_msg}, FALSE, FALSE, 0);

    return $box;
}

sub _save_profile {
    my ($self) = @_;
    my $nom  = $self->{edit_nom}->get_text();
    my $pass = $self->{edit_pass}->get_text();
    my ($ok, $msg) = $self->{ctrl}->update_profile($self->{user_node}, $nom, $pass || undef);
    $self->{perfil_msg}->get_style_context()->remove_class($ok ? 'msg-err' : 'msg-ok');
    $self->{perfil_msg}->get_style_context()->add_class($ok ? 'msg-ok' : 'msg-err');
    $self->{perfil_msg}->set_text($ok ? "Guardado: $msg" : "Error: $msg");
}

sub show { $_[0]->{window}->show_all(); }
sub hide { $_[0]->{window}->hide(); }

1;