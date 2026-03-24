package AdminView;
use strict;
use utf8;
use warnings;
use Gtk3 -init;
use Glib qw(TRUE FALSE);

# ============================================================
# AdminView.pm - Panel Administrador (tema claro)
# ============================================================

sub new {
    my ($class, %args) = @_;
    my $self = bless {
        ctrl        => $args{ctrl},
        reports_dir => $args{reports_dir} // './reports',
        on_logout   => $args{on_logout},
    }, $class;
    $self->_build_ui();
    return $self;
}

sub _apply_css {
    my $css = Gtk3::CssProvider->new();
    $css->load_from_data(<<'CSS');
window { background-color: #f5f6fa; }
.sidebar { background-color: #2c3e50; }
.sidebar-btn { background-color: transparent; color: #ecf0f1; border: none;
    border-radius: 0; padding: 10px 16px; font-size: 12px; }
.sidebar-btn:hover { background-color: #34495e; }
.sidebar-btn-active { background-color: #2980b9; color: white; font-weight: bold; }
.topbar { background-color: #2c3e50; padding: 8px 16px; }
.topbar-title { color: white; font-size: 14px; font-weight: bold; }
.topbar-user  { color: #bdc3c7; font-size: 11px; }
.form-label { color: #2c3e50; font-size: 11px; font-weight: bold; }
.form-entry { background-color: white; color: #2c3e50;
    border: 1px solid #bdc3c7; border-radius: 3px; padding: 4px; }
.btn-primary   { background-color: #2980b9; color: white; border: none;
    border-radius: 4px; padding: 6px 12px; font-weight: bold; }
.btn-secondary { background-color: #ecf0f1; color: #2c3e50;
    border: 1px solid #bdc3c7; border-radius: 4px; padding: 5px 10px; }
.btn-danger    { background-color: #c0392b; color: white; border: none;
    border-radius: 4px; padding: 5px 10px; }
.btn-warning   { background-color: #e67e22; color: white; border: none;
    border-radius: 4px; padding: 5px 10px; }
.msg-ok  { color: #27ae60; font-size: 11px; font-weight: bold; }
.msg-err { color: #c0392b; font-size: 11px; font-weight: bold; }
CSS
    my $screen = Gtk3::Gdk::Screen::get_default();
    Gtk3::StyleContext::add_provider_for_screen($screen, $css, 600);
}

sub _build_ui {
    my ($self) = @_;
    $self->_apply_css();

    $self->{window} = Gtk3::Window->new('toplevel');
    $self->{window}->set_title('EDD MedTrack - Panel Administrador');
    $self->{window}->set_default_size(1150, 720);
    $self->{window}->set_position('center');
    $self->{window}->signal_connect(destroy => sub { Gtk3::main_quit(); });

    my $main_box = Gtk3::Box->new('horizontal', 0);

    # SIDEBAR
    my $sidebar = Gtk3::Box->new('vertical', 1);
    $sidebar->get_style_context()->add_class('sidebar');
    $sidebar->set_size_request(190, -1);

    my $title_lbl = Gtk3::Label->new('');
    $title_lbl->set_markup('<span foreground="white" font="12" weight="bold">EDD MedTrack</span>');
    $title_lbl->set_halign('start');
    $title_lbl->set_margin_start(12); $title_lbl->set_margin_top(12); $title_lbl->set_margin_bottom(2);
    $sidebar->pack_start($title_lbl, FALSE, FALSE, 0);

    my $admin_lbl = Gtk3::Label->new('');
    $admin_lbl->set_markup('<span foreground="#95a5a6" font="10">Administrador</span>');
    $admin_lbl->set_halign('start'); $admin_lbl->set_margin_start(12); $admin_lbl->set_margin_bottom(6);
    $sidebar->pack_start($admin_lbl, FALSE, FALSE, 0);
    $sidebar->pack_start(Gtk3::Separator->new('horizontal'), FALSE, FALSE, 0);

    my @menu = (
        ['Personal Medico (AVL)',  'panel_avl'],
        ['Equipos Medicos (BST)',  'panel_bst'],
        ['Suministros (Arbol B)',  'panel_btree'],
        ['Medicamentos',           'panel_med'],
        ['Proveedores',            'panel_prov'],
        ['Matriz Proveedor/Fab',   'panel_matrix'],
        ['Carga Masiva JSON',      'panel_load'],
        ['Reportes Graphviz',      'panel_reports'],
        ['Info Desarrollador',     'panel_info'],
    );
    $self->{sidebar_btns} = {};
    for my $item (@menu) {
        my ($lbl, $key) = @$item;
        my $btn = Gtk3::Button->new_with_label("  $lbl");
        $btn->get_style_context()->add_class('sidebar-btn');
        $btn->set_relief('none');
        my $k = $key;
        $btn->signal_connect(clicked => sub { $self->_show_panel($k); });
        $sidebar->pack_start($btn, FALSE, FALSE, 0);
        $self->{sidebar_btns}{$k} = $btn;
    }
    $sidebar->pack_start(Gtk3::Box->new('vertical', 0), TRUE, TRUE, 0);
    my $logout = Gtk3::Button->new_with_label('Cerrar Sesion');
    $logout->get_style_context()->add_class('btn-danger');
    $logout->set_margin_start(8); $logout->set_margin_end(8); $logout->set_margin_bottom(8);
    $logout->signal_connect(clicked => sub { $self->{window}->hide(); $self->{on_logout}->(); });
    $sidebar->pack_end($logout, FALSE, FALSE, 0);
    $main_box->pack_start($sidebar, FALSE, FALSE, 0);

    # CONTENT
    my $content = Gtk3::Box->new('vertical', 0);
    my $topbar = Gtk3::Box->new('horizontal', 8);
    $topbar->get_style_context()->add_class('topbar');
    $self->{topbar_title} = Gtk3::Label->new('Panel Administrador');
    $self->{topbar_title}->get_style_context()->add_class('topbar-title');
    $self->{topbar_title}->set_halign('start');
    my $usr_lbl = Gtk3::Label->new('AdminHospital | Administracion General');
    $usr_lbl->get_style_context()->add_class('topbar-user');
    $usr_lbl->set_halign('end'); $usr_lbl->set_hexpand(TRUE);
    $topbar->pack_start($self->{topbar_title}, FALSE, FALSE, 8);
    $topbar->pack_end($usr_lbl, FALSE, FALSE, 8);
    $content->pack_start($topbar, FALSE, FALSE, 0);

    $self->{stack} = Gtk3::Stack->new();
    $self->{stack}->set_transition_type('none');
    $self->{stack}->add_named($self->_build_panel_avl(),     'panel_avl');
    $self->{stack}->add_named($self->_build_panel_bst(),     'panel_bst');
    $self->{stack}->add_named($self->_build_panel_btree(),   'panel_btree');
    $self->{stack}->add_named($self->_build_panel_med(),     'panel_med');
    $self->{stack}->add_named($self->_build_panel_prov(),    'panel_prov');
    $self->{stack}->add_named($self->_build_panel_matrix(),  'panel_matrix');
    $self->{stack}->add_named($self->_build_panel_load(),    'panel_load');
    $self->{stack}->add_named($self->_build_panel_reports(), 'panel_reports');
    $self->{stack}->add_named($self->_build_panel_info(),    'panel_info');
    $content->pack_start($self->{stack}, TRUE, TRUE, 0);
    $main_box->pack_start($content, TRUE, TRUE, 0);
    $self->{window}->add($main_box);
    $self->_show_panel('panel_avl');
}

sub _show_panel {
    my ($self, $key) = @_;
    $self->{stack}->set_visible_child_name($key);
    my %t = (
        panel_avl     => 'Personal Medico - Arbol AVL',
        panel_bst     => 'Equipos Medicos - Arbol BST',
        panel_btree   => 'Suministros - Arbol B Orden 4',
        panel_med     => 'Medicamentos - Lista Doble',
        panel_prov    => 'Proveedores - Lista Circular',
        panel_matrix  => 'Matriz Dispersa Proveedor/Fabricante',
        panel_load    => 'Carga Masiva JSON',
        panel_reports => 'Reportes Graphviz',
        panel_info    => 'Informacion del Desarrollador',
    );
    $self->{topbar_title}->set_text($t{$key} // '');
    for my $k (keys %{$self->{sidebar_btns}}) {
        $self->{sidebar_btns}{$k}->get_style_context()->remove_class('sidebar-btn-active');
    }
    $self->{sidebar_btns}{$key}->get_style_context()->add_class('sidebar-btn-active')
        if exists $self->{sidebar_btns}{$key};
}

# -------- helpers --------
sub _make_tv {
    my ($self, $store_key, @cols) = @_;
    $self->{$store_key} = Gtk3::ListStore->new(('Glib::String') x scalar @cols);
    my $tv = Gtk3::TreeView->new($self->{$store_key});
    $tv->set_rules_hint(TRUE);
    for my $i (0..$#cols) {
        my $col = Gtk3::TreeViewColumn->new_with_attributes(
            $cols[$i], Gtk3::CellRendererText->new(), text => $i);
        $col->set_resizable(TRUE); $col->set_min_width(80);
        $tv->append_column($col);
    }
    return $tv;
}

sub _scroll {
    my ($self, $tv) = @_;
    my $s = Gtk3::ScrolledWindow->new();
    $s->set_policy('automatic', 'automatic');
    $s->add($tv);
    return $s;
}

sub _msg_lbl {
    my ($self, $key) = @_;
    $self->{$key} = Gtk3::Label->new('');
    $self->{$key}->get_style_context()->add_class('msg-ok');
    $self->{$key}->set_halign('start');
    return $self->{$key};
}

sub _set_msg {
    my ($self, $key, $ok, $text) = @_;
    $self->{$key}->get_style_context()->remove_class($ok ? 'msg-err' : 'msg-ok');
    $self->{$key}->get_style_context()->add_class($ok ? 'msg-ok' : 'msg-err');
    $self->{$key}->set_text($text);
}

# ============================================================
# PANEL AVL
# ============================================================
sub _build_panel_avl {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);

    # Barra de controles — todo creado directamente aqui
    my $ctrl = Gtk3::Box->new('horizontal', 5);

    $self->{avl_search_entry} = Gtk3::Entry->new();
    $self->{avl_search_entry}->set_placeholder_text('No. colegio...');
    $self->{avl_search_entry}->get_style_context()->add_class('form-entry');
    $self->{avl_search_entry}->set_width_chars(16);
    $ctrl->pack_start($self->{avl_search_entry}, FALSE, FALSE, 0);

    my $btn_buscar = Gtk3::Button->new_with_label('Buscar');
    $btn_buscar->get_style_context()->add_class('btn-secondary');
    $btn_buscar->signal_connect(clicked => sub { $self->_avl_search(); });
    $ctrl->pack_start($btn_buscar, FALSE, FALSE, 0);

    my $btn_eliminar = Gtk3::Button->new_with_label('Eliminar');
    $btn_eliminar->get_style_context()->add_class('btn-danger');
    $btn_eliminar->signal_connect(clicked => sub { $self->_avl_delete(); });
    $ctrl->pack_start($btn_eliminar, FALSE, FALSE, 0);

    $ctrl->pack_start(Gtk3::Separator->new('vertical'), FALSE, FALSE, 4);
    $ctrl->pack_start(Gtk3::Label->new('Recorrido:'), FALSE, FALSE, 0);

    $self->{avl_recorrido} = Gtk3::ComboBoxText->new();
    $self->{avl_recorrido}->append_text($_) for ('In-Orden', 'Pre-Orden', 'Post-Orden');
    $self->{avl_recorrido}->set_active(0);
    $ctrl->pack_start($self->{avl_recorrido}, FALSE, FALSE, 0);

    my $btn_act = Gtk3::Button->new_with_label('Actualizar');
    $btn_act->get_style_context()->add_class('btn-secondary');
    $btn_act->signal_connect(clicked => sub { $self->_avl_refresh(); });
    $ctrl->pack_start($btn_act, FALSE, FALSE, 0);

    $ctrl->pack_start(Gtk3::Separator->new('vertical'), FALSE, FALSE, 4);
    $ctrl->pack_start(Gtk3::Label->new('Filtrar:'), FALSE, FALSE, 0);

    $self->{avl_filter} = Gtk3::ComboBoxText->new();
    $self->{avl_filter}->append_text('Todos');
    $self->{avl_filter}->append_text($_) for ('DEP-ADM','DEP-MED','DEP-CIR','DEP-LAB','DEP-FAR');
    $self->{avl_filter}->set_active(0);
    $self->{avl_filter}->signal_connect(changed => sub { $self->_avl_refresh(); });
    $ctrl->pack_start($self->{avl_filter}, FALSE, FALSE, 0);

    $box->pack_start($ctrl, FALSE, FALSE, 0);

    my $tv = $self->_make_tv('avl_store','No. Colegio','Nombre Completo','Tipo','Departamento','Especialidad');
    $box->pack_start($self->_scroll($tv), TRUE, TRUE, 0);
    $box->pack_start($self->_msg_lbl('avl_msg'), FALSE, FALSE, 0);

    my $frame = Gtk3::Frame->new('Registrar Nuevo Usuario');
    my $fb = Gtk3::Box->new('horizontal', 5);
    $fb->set_margin_start(8); $fb->set_margin_top(6); $fb->set_margin_bottom(6);

    for my $f (['avl_nc','No. Colegio'],['avl_nom','Nombre'],['avl_esp','Especialidad'],['avl_pass','Contrasena']) {
        my ($k, $l) = @$f;
        my $lbl = Gtk3::Label->new("$l:");
        $lbl->get_style_context()->add_class('form-label');
        $fb->pack_start($lbl, FALSE, FALSE, 0);
        $self->{$k} = Gtk3::Entry->new();
        $self->{$k}->get_style_context()->add_class('form-entry');
        $self->{$k}->set_visibility($k ne 'avl_pass');
        $self->{$k}->set_width_chars(13);
        $fb->pack_start($self->{$k}, FALSE, FALSE, 0);
    }

    $self->{avl_tipo_combo} = Gtk3::ComboBoxText->new();
    $self->{avl_tipo_combo}->append_text($_) for ('TIPO-01','TIPO-02','TIPO-03','TIPO-04','TIPO-05');
    $self->{avl_tipo_combo}->set_active(0);
    $fb->pack_start(Gtk3::Label->new('Tipo:'), FALSE, FALSE, 0);
    $fb->pack_start($self->{avl_tipo_combo}, FALSE, FALSE, 0);

    $self->{avl_dep_combo} = Gtk3::ComboBoxText->new();
    $self->{avl_dep_combo}->append_text($_) for ('DEP-ADM','DEP-MED','DEP-CIR','DEP-LAB','DEP-FAR');
    $self->{avl_dep_combo}->set_active(0);
    $fb->pack_start(Gtk3::Label->new('Dep:'), FALSE, FALSE, 0);
    $fb->pack_start($self->{avl_dep_combo}, FALSE, FALSE, 0);

    my $ab = Gtk3::Button->new_with_label('Agregar');
    $ab->get_style_context()->add_class('btn-primary');
    $ab->signal_connect(clicked => sub { $self->_avl_add(); });
    $fb->pack_start($ab, FALSE, FALSE, 0);

    $frame->add($fb);
    $box->pack_start($frame, FALSE, FALSE, 0);
    $self->_avl_refresh();
    return $box;
}

sub _avl_refresh {
    my ($self) = @_;
    $self->{avl_store}->clear();
    my $rec = $self->{avl_recorrido}->get_active() // 0;
    my @n = ($rec == 0) ? $self->{ctrl}->avl_inorder()
          : ($rec == 1) ? $self->{ctrl}->avl_preorder()
          :               $self->{ctrl}->avl_postorder();
    my $fi = $self->{avl_filter}->get_active();
    my @deps = ('','DEP-ADM','DEP-MED','DEP-CIR','DEP-LAB','DEP-FAR');
    my $fd = $deps[$fi];
    for my $n (@n) {
        next if $fd && $n->{departamento} ne $fd;
        $self->{avl_store}->set($self->{avl_store}->append(),
            0, $n->{numero_colegio}, 1, $n->{nombre_completo},
            2, $n->{tipo_usuario},   3, $n->{departamento},
            4, $n->{especialidad} // '');
    }
}

sub _avl_search {
    my ($self) = @_;
    my $nc = $self->{avl_search_entry}->get_text(); return unless $nc;
    my $n = $self->{ctrl}->avl_search($nc);
    $self->_set_msg('avl_msg', defined $n,
        defined $n ? "Encontrado: $n->{nombre_completo} | $n->{tipo_usuario} | $n->{departamento}"
                   : "No encontrado: $nc");
}

sub _avl_delete {
    my ($self) = @_;
    my $nc = $self->{avl_search_entry}->get_text(); return unless $nc;
    my ($ok, $msg) = $self->{ctrl}->avl_delete($nc);
    $self->_set_msg('avl_msg', $ok, $msg);
    $self->_avl_refresh() if $ok;
}

sub _avl_add {
    my ($self) = @_;
    my ($nc,$nom,$esp,$pass) = map { $self->{"avl_$_"}->get_text() } qw(nc nom esp pass);
    my @tipos = ('TIPO-01','TIPO-02','TIPO-03','TIPO-04','TIPO-05');
    my @deps  = ('DEP-ADM','DEP-MED','DEP-CIR','DEP-LAB','DEP-FAR');
    unless ($nc && $nom && $pass) {
        $self->_set_msg('avl_msg', 0, "Complete colegio, nombre y contrasena.");
        return;
    }
    my ($ok, $msg) = $self->{ctrl}->avl_insert($nc, $nom,
        $tipos[$self->{avl_tipo_combo}->get_active()],
        $deps[$self->{avl_dep_combo}->get_active()],
        $esp, $pass);
    $self->_set_msg('avl_msg', $ok, $msg);
    if ($ok) {
        $self->{"avl_$_"}->set_text('') for qw(nc nom esp pass);
        $self->_avl_refresh();
    }
}

# ============================================================
# PANEL BST
# ============================================================
sub _build_panel_bst {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);

    my $ctrl = Gtk3::Box->new('horizontal', 5);
    $self->{bst_search_entry} = Gtk3::Entry->new();
    $self->{bst_search_entry}->set_placeholder_text('Codigo EQU...');
    $self->{bst_search_entry}->get_style_context()->add_class('form-entry');
    $self->{bst_search_entry}->set_width_chars(14);
    $ctrl->pack_start($self->{bst_search_entry}, FALSE, FALSE, 0);

    for my $p (['Buscar',    sub { $self->_bst_search(); },    'btn-secondary'],
               ['Editar',    sub { $self->_bst_load_edit(); }, 'btn-warning'],
               ['Eliminar',  sub { $self->_bst_delete(); },    'btn-danger']) {
        my ($l, $cb, $c) = @$p;
        my $b = Gtk3::Button->new_with_label($l);
        $b->get_style_context()->add_class($c);
        $b->signal_connect(clicked => $cb);
        $ctrl->pack_start($b, FALSE, FALSE, 0);
    }
    $ctrl->pack_start(Gtk3::Separator->new('vertical'), FALSE, FALSE, 4);
    $ctrl->pack_start(Gtk3::Label->new('Recorrido:'), FALSE, FALSE, 0);

    $self->{bst_recorrido} = Gtk3::ComboBoxText->new();
    $self->{bst_recorrido}->append_text($_) for ('In-Orden','Pre-Orden','Post-Orden');
    $self->{bst_recorrido}->set_active(0);
    $ctrl->pack_start($self->{bst_recorrido}, FALSE, FALSE, 0);

    my $rb = Gtk3::Button->new_with_label('Actualizar');
    $rb->get_style_context()->add_class('btn-secondary');
    $rb->signal_connect(clicked => sub { $self->_bst_refresh(); });
    $ctrl->pack_start($rb, FALSE, FALSE, 0);
    $box->pack_start($ctrl, FALSE, FALSE, 0);

    my $tv = $self->_make_tv('bst_store','Codigo','Nombre','Fabricante','Precio','Cantidad','Nivel Min.','F. Ingreso');
    $box->pack_start($self->_scroll($tv), TRUE, TRUE, 0);
    $box->pack_start($self->_msg_lbl('bst_msg'), FALSE, FALSE, 0);

    my $frame = Gtk3::Frame->new('Registrar / Editar Equipo Medico');
    my $fb = Gtk3::Box->new('horizontal', 4);
    $fb->set_margin_start(8); $fb->set_margin_top(6); $fb->set_margin_bottom(6);
    for my $f (['bst_cod','Codigo'],['bst_nom','Nombre'],['bst_fab','Fabricante'],
               ['bst_precio','Precio'],['bst_cant','Cantidad'],['bst_fecha','F.Ingreso'],['bst_nmin','Niv.Min']) {
        my ($k, $l) = @$f;
        my $lbl = Gtk3::Label->new("$l:");
        $lbl->get_style_context()->add_class('form-label');
        $fb->pack_start($lbl, FALSE, FALSE, 0);
        $self->{$k} = Gtk3::Entry->new();
        $self->{$k}->get_style_context()->add_class('form-entry');
        $self->{$k}->set_width_chars(9);
        $fb->pack_start($self->{$k}, FALSE, FALSE, 0);
    }
    my $ab = Gtk3::Button->new_with_label('Agregar');
    $ab->get_style_context()->add_class('btn-primary');
    $ab->signal_connect(clicked => sub { $self->_bst_add(); });
    $fb->pack_start($ab, FALSE, FALSE, 0);

    $self->{bst_save_btn} = Gtk3::Button->new_with_label('Guardar Edicion');
    $self->{bst_save_btn}->get_style_context()->add_class('btn-warning');
    $self->{bst_save_btn}->signal_connect(clicked => sub { $self->_bst_save_edit(); });
    $self->{bst_save_btn}->set_sensitive(FALSE);
    $fb->pack_start($self->{bst_save_btn}, FALSE, FALSE, 0);

    $frame->add($fb);
    $box->pack_start($frame, FALSE, FALSE, 0);
    $self->_bst_refresh();
    return $box;
}

sub _bst_refresh {
    my ($self) = @_;
    $self->{bst_store}->clear();
    my $rec = $self->{bst_recorrido}->get_active() // 0;
    my @n = ($rec == 0) ? $self->{ctrl}->bst_inorder()
          : ($rec == 1) ? $self->{ctrl}->bst_preorder()
          :               $self->{ctrl}->bst_postorder();
    for my $n (@n) {
        $self->{bst_store}->set($self->{bst_store}->append(),
            0, $n->{codigo}, 1, $n->{nombre}, 2, $n->{fabricante},
            3, sprintf("Q%.2f",$n->{precio_unitario}), 4, "$n->{cantidad}",
            5, "$n->{nivel_minimo}", 6, $n->{fecha_ingreso});
    }
}

sub _bst_search {
    my ($self) = @_;
    my $cod = $self->{bst_search_entry}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->bst_search($cod);
    $self->_set_msg('bst_msg', defined $n,
        defined $n ? "Encontrado: $n->{nombre} | Stock: $n->{cantidad} | Min: $n->{nivel_minimo}"
                   : "No encontrado: $cod");
}

sub _bst_delete {
    my ($self) = @_;
    my $cod = $self->{bst_search_entry}->get_text(); return unless $cod;
    my ($ok, $msg) = $self->{ctrl}->bst_delete($cod);
    $self->_set_msg('bst_msg', $ok, $msg);
    $self->_bst_refresh() if $ok;
}

sub _bst_add {
    my ($self) = @_;
    my ($cod,$nom,$fab,$precio,$cant,$fecha,$nmin) =
        map { $self->{"bst_$_"}->get_text() } qw(cod nom fab precio cant fecha nmin);
    unless ($cod && $nom) {
        $self->_set_msg('bst_msg', 0, "Codigo y nombre son obligatorios.");
        return;
    }
    my ($ok,$msg) = $self->{ctrl}->bst_insert($cod,$nom,$fab,$precio//0,$cant//0,$fecha//'',$nmin//0);
    $self->_set_msg('bst_msg', $ok, $msg);
    $self->_bst_refresh() if $ok;
}

sub _bst_load_edit {
    my ($self) = @_;
    my $cod = $self->{bst_search_entry}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->bst_search($cod);
    unless (defined $n) { $self->_set_msg('bst_msg', 0, "No encontrado: $cod"); return; }
    $self->{bst_cod}->set_text($n->{codigo});
    $self->{bst_nom}->set_text($n->{nombre});
    $self->{bst_fab}->set_text($n->{fabricante});
    $self->{bst_precio}->set_text($n->{precio_unitario});
    $self->{bst_cant}->set_text($n->{cantidad});
    $self->{bst_fecha}->set_text($n->{fecha_ingreso});
    $self->{bst_nmin}->set_text($n->{nivel_minimo});
    $self->{bst_cod}->set_sensitive(FALSE);
    $self->{bst_save_btn}->set_sensitive(TRUE);
    $self->_set_msg('bst_msg', 1, "Editando $cod — modifique y presione 'Guardar Edicion'");
}

sub _bst_save_edit {
    my ($self) = @_;
    my $cod = $self->{bst_cod}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->bst_search($cod);
    unless (defined $n) { $self->_set_msg('bst_msg', 0, "Error: no encontrado."); return; }
    $n->{nombre}          = $self->{bst_nom}->get_text()   if $self->{bst_nom}->get_text();
    $n->{fabricante}      = $self->{bst_fab}->get_text()   if $self->{bst_fab}->get_text();
    $n->{precio_unitario} = $self->{bst_precio}->get_text() + 0;
    $n->{cantidad}        = $self->{bst_cant}->get_text()  + 0;
    $n->{fecha_ingreso}   = $self->{bst_fecha}->get_text() if $self->{bst_fecha}->get_text();
    $n->{nivel_minimo}    = $self->{bst_nmin}->get_text()  + 0;
    $self->_set_msg('bst_msg', 1, "Equipo '$cod' actualizado.");
    $self->{bst_cod}->set_sensitive(TRUE);
    $self->{bst_save_btn}->set_sensitive(FALSE);
    $self->_bst_refresh();
}

# ============================================================
# PANEL BTREE
# ============================================================
sub _build_panel_btree {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);

    my $ctrl = Gtk3::Box->new('horizontal', 5);
    $self->{btree_search_entry} = Gtk3::Entry->new();
    $self->{btree_search_entry}->set_placeholder_text('Codigo SUM...');
    $self->{btree_search_entry}->get_style_context()->add_class('form-entry');
    $self->{btree_search_entry}->set_width_chars(14);
    $ctrl->pack_start($self->{btree_search_entry}, FALSE, FALSE, 0);

    for my $p (['Buscar',    sub { $self->_btree_search(); },    'btn-secondary'],
               ['Editar',    sub { $self->_btree_load_edit(); }, 'btn-warning'],
               ['Eliminar',  sub { $self->_btree_delete(); },    'btn-danger'],
               ['Actualizar',sub { $self->_btree_refresh(); },   'btn-secondary']) {
        my ($l, $cb, $c) = @$p;
        my $b = Gtk3::Button->new_with_label($l);
        $b->get_style_context()->add_class($c);
        $b->signal_connect(clicked => $cb);
        $ctrl->pack_start($b, FALSE, FALSE, 0);
    }
    $box->pack_start($ctrl, FALSE, FALSE, 0);

    my $tv = $self->_make_tv('btree_store','Codigo','Nombre','Fabricante','Precio','Cantidad','Vencimiento','Nivel Min.');
    $box->pack_start($self->_scroll($tv), TRUE, TRUE, 0);
    $box->pack_start($self->_msg_lbl('btree_msg'), FALSE, FALSE, 0);

    my $frame = Gtk3::Frame->new('Registrar / Editar Suministro');
    my $fb = Gtk3::Box->new('horizontal', 4);
    $fb->set_margin_start(8); $fb->set_margin_top(6); $fb->set_margin_bottom(6);
    for my $f (['btree_cod','Codigo'],['btree_nom','Nombre'],['btree_fab','Fabricante'],
               ['btree_precio','Precio'],['btree_cant','Cantidad'],['btree_venc','Vencimiento'],['btree_nmin','Niv.Min']) {
        my ($k, $l) = @$f;
        my $lbl = Gtk3::Label->new("$l:");
        $lbl->get_style_context()->add_class('form-label');
        $fb->pack_start($lbl, FALSE, FALSE, 0);
        $self->{$k} = Gtk3::Entry->new();
        $self->{$k}->get_style_context()->add_class('form-entry');
        $self->{$k}->set_width_chars(9);
        $fb->pack_start($self->{$k}, FALSE, FALSE, 0);
    }
    my $ab = Gtk3::Button->new_with_label('Agregar');
    $ab->get_style_context()->add_class('btn-primary');
    $ab->signal_connect(clicked => sub { $self->_btree_add(); });
    $fb->pack_start($ab, FALSE, FALSE, 0);

    $self->{btree_save_btn} = Gtk3::Button->new_with_label('Guardar Edicion');
    $self->{btree_save_btn}->get_style_context()->add_class('btn-warning');
    $self->{btree_save_btn}->signal_connect(clicked => sub { $self->_btree_save_edit(); });
    $self->{btree_save_btn}->set_sensitive(FALSE);
    $fb->pack_start($self->{btree_save_btn}, FALSE, FALSE, 0);

    $frame->add($fb);
    $box->pack_start($frame, FALSE, FALSE, 0);
    $self->_btree_refresh();
    return $box;
}

sub _btree_refresh {
    my ($self) = @_;
    $self->{btree_store}->clear();
    for my $n ($self->{ctrl}->btree_inorder()) {
        $self->{btree_store}->set($self->{btree_store}->append(),
            0, $n->{codigo}, 1, $n->{nombre}, 2, $n->{fabricante},
            3, sprintf("Q%.2f",$n->{precio}), 4, "$n->{cantidad}",
            5, $n->{fecha_venc}//'N/A', 6, "$n->{nivel_minimo}");
    }
}

sub _btree_search {
    my ($self) = @_;
    my $cod = $self->{btree_search_entry}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->btree_search($cod);
    $self->_set_msg('btree_msg', defined $n,
        defined $n ? "Encontrado: $n->{nombre} | Stock: $n->{cantidad}"
                   : "No encontrado: $cod");
}

sub _btree_delete {
    my ($self) = @_;
    my $cod = $self->{btree_search_entry}->get_text(); return unless $cod;
    my ($ok, $msg) = $self->{ctrl}->btree_delete($cod);
    $self->_set_msg('btree_msg', $ok, $msg);
    $self->_btree_refresh() if $ok;
}

sub _btree_add {
    my ($self) = @_;
    my ($cod,$nom,$fab,$precio,$cant,$venc,$nmin) =
        map { $self->{"btree_$_"}->get_text() } qw(cod nom fab precio cant venc nmin);
    unless ($cod && $nom) { $self->_set_msg('btree_msg', 0, "Codigo y nombre requeridos."); return; }
    my ($ok,$msg) = $self->{ctrl}->btree_insert($cod,$nom,$fab,$precio//0,$cant//0,$venc//'',$nmin//0);
    $self->_set_msg('btree_msg', $ok, $msg);
    $self->_btree_refresh() if $ok;
}

sub _btree_load_edit {
    my ($self) = @_;
    my $cod = $self->{btree_search_entry}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->btree_search($cod);
    unless (defined $n) { $self->_set_msg('btree_msg', 0, "No encontrado: $cod"); return; }
    $self->{btree_cod}->set_text($n->{codigo});
    $self->{btree_nom}->set_text($n->{nombre});
    $self->{btree_fab}->set_text($n->{fabricante});
    $self->{btree_precio}->set_text($n->{precio});
    $self->{btree_cant}->set_text($n->{cantidad});
    $self->{btree_venc}->set_text($n->{fecha_venc}//'');
    $self->{btree_nmin}->set_text($n->{nivel_minimo});
    $self->{btree_cod}->set_sensitive(FALSE);
    $self->{btree_save_btn}->set_sensitive(TRUE);
    $self->_set_msg('btree_msg', 1, "Editando $cod — modifique y presione 'Guardar Edicion'");
}

sub _btree_save_edit {
    my ($self) = @_;
    my $cod = $self->{btree_cod}->get_text(); return unless $cod;
    my $n = $self->{ctrl}->btree_search($cod);
    unless (defined $n) { $self->_set_msg('btree_msg', 0, "Error: no encontrado."); return; }
    $n->{nombre}       = $self->{btree_nom}->get_text()    if $self->{btree_nom}->get_text();
    $n->{fabricante}   = $self->{btree_fab}->get_text()    if $self->{btree_fab}->get_text();
    $n->{precio}       = $self->{btree_precio}->get_text() + 0;
    $n->{cantidad}     = $self->{btree_cant}->get_text()   + 0;
    $n->{fecha_venc}   = $self->{btree_venc}->get_text()   if $self->{btree_venc}->get_text();
    $n->{nivel_minimo} = $self->{btree_nmin}->get_text()   + 0;
    $self->_set_msg('btree_msg', 1, "Suministro '$cod' actualizado.");
    $self->{btree_cod}->set_sensitive(TRUE);
    $self->{btree_save_btn}->set_sensitive(FALSE);
    $self->_btree_refresh();
}

# ============================================================
# PANEL MEDICAMENTOS
# ============================================================
sub _build_panel_med {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);
    my $rb = Gtk3::Button->new_with_label('Actualizar lista');
    $rb->get_style_context()->add_class('btn-secondary');
    $rb->signal_connect(clicked => sub { $self->_med_refresh(); });
    $box->pack_start($rb, FALSE, FALSE, 0);
    my $tv = $self->_make_tv('med_store','Codigo','Nombre','Princ. Activo','Fabricante','Precio','Stock','Vencimiento');
    $box->pack_start($self->_scroll($tv), TRUE, TRUE, 0);
    $self->_med_refresh();
    return $box;
}

sub _med_refresh {
    my ($self) = @_;
    $self->{med_store}->clear();
    for my $n ($self->{ctrl}->get_all_meds()) {
        $self->{med_store}->set($self->{med_store}->append(),
            0, $n->{codigo}, 1, $n->{nombre}, 2, $n->{principio_activo}//'',
            3, $n->{fabricante}, 4, sprintf("Q%.2f",$n->{precio}),
            5, "$n->{cantidad}", 6, $n->{fecha_venc}//'N/A');
    }
}

# ============================================================
# PANEL PROVEEDORES
# ============================================================
sub _build_panel_prov {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);
    my $rb = Gtk3::Button->new_with_label('Actualizar');
    $rb->get_style_context()->add_class('btn-secondary');
    $rb->signal_connect(clicked => sub { $self->_prov_refresh(); });
    $box->pack_start($rb, FALSE, FALSE, 0);
    my $tv = $self->_make_tv('prov_store','NIT','Nombre','Telefono','No. Entregas');
    $box->pack_start($self->_scroll($tv), TRUE, TRUE, 0);
    $self->_prov_refresh();
    return $box;
}

sub _prov_refresh {
    my ($self) = @_;
    $self->{prov_store}->clear();
    for my $p ($self->{ctrl}->get_all_provs()) {
        $self->{prov_store}->set($self->{prov_store}->append(),
            0, $p->{nit}, 1, $p->{nombre}, 2, $p->{telefono}//'',
            3, scalar(@{$p->{entregas}})."");
    }
}

# ============================================================
# PANEL MATRIZ DISPERSA
# ============================================================
sub _build_panel_matrix {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 6);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(8);
    my $rb = Gtk3::Button->new_with_label('Actualizar tabla');
    $rb->get_style_context()->add_class('btn-secondary');
    $rb->signal_connect(clicked => sub { $self->_matrix_refresh(); });
    $box->pack_start($rb, FALSE, FALSE, 0);
    $self->{matrix_container} = Gtk3::Box->new('vertical', 0);
    my $scroll = Gtk3::ScrolledWindow->new();
    $scroll->set_policy('automatic', 'automatic');
    $scroll->add($self->{matrix_container});
    $box->pack_start($scroll, TRUE, TRUE, 0);
    $self->_matrix_refresh();
    return $box;
}

sub _matrix_refresh {
    my ($self) = @_;
    $_->destroy() for $self->{matrix_container}->get_children();
    my @rows = sort $self->{ctrl}->matrix_get_all_rows();
    my @cols = sort $self->{ctrl}->matrix_get_col_keys();
    return unless @rows;
    my $grid = Gtk3::Grid->new();
    $grid->set_column_spacing(16); $grid->set_row_spacing(5);
    $grid->set_margin_top(8); $grid->set_margin_start(8);
    my $h = Gtk3::Label->new('NIT / Fabricante');
    $h->get_style_context()->add_class('form-label');
    $grid->attach($h, 0, 0, 1, 1);
    for my $ci (0..$#cols) {
        my $l = Gtk3::Label->new($cols[$ci]);
        $l->get_style_context()->add_class('form-label');
        $grid->attach($l, $ci+1, 0, 1, 1);
    }
    for my $ri (0..$#rows) {
        my $rl = Gtk3::Label->new($rows[$ri]);
        $rl->get_style_context()->add_class('form-label');
        $grid->attach($rl, 0, $ri+1, 1, 1);
        for my $ci (0..$#cols) {
            my $cell = $self->{ctrl}->matrix_get_cell($rows[$ri], $cols[$ci]);
            my $l = Gtk3::Label->new(defined $cell ? $cell->{cantidad} : '-');
            $l->set_halign('center');
            $grid->attach($l, $ci+1, $ri+1, 1, 1);
        }
    }
    $self->{matrix_container}->pack_start($grid, FALSE, FALSE, 0);
    $self->{matrix_container}->show_all();
}

# ============================================================
# PANEL CARGA MASIVA
# ============================================================
sub _build_panel_load {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 10);
    $box->set_margin_start(20); $box->set_margin_end(20); $box->set_margin_top(15);

    for my $pair (['Carga de Inventario (MED/EQU/SUM)','inv','Cargar Inventario',sub{$self->_load_inventory()}],
                  ['Carga de Usuarios Departamentales','usr','Cargar Usuarios',sub{$self->_load_users()}]) {
        my ($title, $key, $btn_lbl, $cb) = @$pair;
        my $frame = Gtk3::Frame->new($title);
        my $fb = Gtk3::Box->new('horizontal', 6);
        $fb->set_margin_start(8); $fb->set_margin_top(8); $fb->set_margin_bottom(8);
        $self->{"${key}_path_entry"} = Gtk3::Entry->new();
        $self->{"${key}_path_entry"}->set_placeholder_text('/ruta/archivo.json');
        $self->{"${key}_path_entry"}->get_style_context()->add_class('form-entry');
        $self->{"${key}_path_entry"}->set_hexpand(TRUE);
        my $br = Gtk3::Button->new_with_label('Examinar...');
        $br->get_style_context()->add_class('btn-secondary');
        my $k = "${key}_path_entry";
        $br->signal_connect(clicked => sub { $self->_browse_file($k); });
        my $lb = Gtk3::Button->new_with_label($btn_lbl);
        $lb->get_style_context()->add_class('btn-primary');
        $lb->signal_connect(clicked => $cb);
        $fb->pack_start($self->{"${key}_path_entry"}, TRUE, TRUE, 0);
        $fb->pack_start($br, FALSE, FALSE, 0);
        $fb->pack_start($lb, FALSE, FALSE, 0);
        $frame->add($fb);
        $box->pack_start($frame, FALSE, FALSE, 0);
    }

    my $log_lbl = Gtk3::Label->new('Resultado:');
    $log_lbl->get_style_context()->add_class('form-label');
    $log_lbl->set_halign('start');
    $box->pack_start($log_lbl, FALSE, FALSE, 0);
    $self->{load_log} = Gtk3::TextView->new();
    $self->{load_log}->set_editable(FALSE);
    $self->{load_log}->set_wrap_mode('word');
    my $ls = Gtk3::ScrolledWindow->new();
    $ls->set_policy('automatic', 'automatic');
    $ls->set_size_request(-1, 200);
    $ls->add($self->{load_log});
    $box->pack_start($ls, FALSE, FALSE, 0);
    return $box;
}

sub _browse_file {
    my ($self, $key) = @_;
    my $d = Gtk3::FileChooserDialog->new('Seleccionar JSON', $self->{window}, 'open',
        'Cancelar','cancel','Abrir','accept');
    my $f = Gtk3::FileFilter->new();
    $f->set_name('JSON'); $f->add_pattern('*.json');
    $d->add_filter($f);
    $self->{$key}->set_text($d->get_filename()) if $d->run() eq 'accept';
    $d->destroy();
}

sub _load_inventory {
    my ($self) = @_;
    my $path = $self->{inv_path_entry}->get_text();
    return $self->_log_add("Ingrese la ruta del archivo.") unless $path;
    my ($ok, $log) = $self->{ctrl}->load_inventory_json($path);
    $self->_log_add("=== Carga Inventario: ".($ok?"OK":"ERROR")." ===");
    $self->_log_add("[$_->{type}] $_->{msg}") for @$log;
    $self->_bst_refresh(); $self->_btree_refresh();
    $self->_med_refresh(); $self->_prov_refresh(); $self->_matrix_refresh();
}

sub _load_users {
    my ($self) = @_;
    my $path = $self->{usr_path_entry}->get_text();
    return $self->_log_add("Ingrese la ruta del archivo.") unless $path;
    my ($ok, $log) = $self->{ctrl}->load_users_json($path);
    $self->_log_add("=== Carga Usuarios: ".($ok?"OK":"ERROR")." ===");
    $self->_log_add("[$_->{type}] $_->{msg}") for @$log;
    $self->_avl_refresh();
}

sub _log_add {
    my ($self, $t) = @_;
    my $b = $self->{load_log}->get_buffer();
    $b->insert($b->get_end_iter(), "$t\n");
}

# ============================================================
# PANEL REPORTES
# ============================================================
sub _build_panel_reports {
    my ($self) = @_;
    my $box = Gtk3::Box->new('vertical', 8);
    $box->set_margin_start(12); $box->set_margin_end(12); $box->set_margin_top(10);

    my $btn_box = Gtk3::Box->new('horizontal', 6);
    for my $r (['AVL','avl'],['BST','bst'],['Arbol B','btree'],
               ['Matriz','matrix'],['Medicamentos','medlist'],['Proveedores','provlist']) {
        my ($l, $t) = @$r;
        my $b = Gtk3::Button->new_with_label($l);
        $b->get_style_context()->add_class('btn-secondary');
        my $type = $t;
        $b->signal_connect(clicked => sub { $self->_gen_report($type); });
        $btn_box->pack_start($b, FALSE, FALSE, 0);
    }
    my $ab = Gtk3::Button->new_with_label('Generar TODOS');
    $ab->get_style_context()->add_class('btn-primary');
    $ab->signal_connect(clicked => sub { $self->_gen_all_reports(); });
    $btn_box->pack_start($ab, FALSE, FALSE, 0);
    $box->pack_start($btn_box, FALSE, FALSE, 0);

    $self->{report_msg} = Gtk3::Label->new('Seleccione un reporte para generarlo.');
    $self->{report_msg}->get_style_context()->add_class('msg-ok');
    $self->{report_msg}->set_halign('start');
    $box->pack_start($self->{report_msg}, FALSE, FALSE, 0);

    $self->{report_image} = Gtk3::Image->new();
    my $s = Gtk3::ScrolledWindow->new();
    $s->set_policy('automatic', 'automatic');
    $s->add($self->{report_image});
    $box->pack_start($s, TRUE, TRUE, 0);
    return $box;
}

sub _gen_report {
    my ($self, $type) = @_;
    my $method = "generate_report_$type";
    my ($ok, $err) = $self->{ctrl}->$method();
    my $png = "$self->{reports_dir}/${type}_report.png";
    if ($ok && -f $png) {
        $self->{report_image}->set_from_file($png);
        $self->{report_msg}->set_text("Reporte '$type' generado.");
    } else {
        $self->{report_msg}->set_text("Error en '$type': $err");
    }
}

sub _gen_all_reports {
    my ($self) = @_;
    my @r = $self->{ctrl}->generate_all_reports();
    my $ok = grep { $_->[1] } @r;
    $self->{report_msg}->set_text("Reportes: $ok/".scalar(@r)." generados.");
    for my $t ('avl','bst','btree','matrix','medlist','provlist') {
        my $p = "$self->{reports_dir}/${t}_report.png";
        if (-f $p) { $self->{report_image}->set_from_file($p); last; }
    }
}

# ============================================================
# PANEL INFO DESARROLLADOR
# ============================================================
sub _build_panel_info {
    my ($self) = @_;
    my $outer = Gtk3::Box->new('vertical', 0);
    $outer->set_halign('center'); $outer->set_valign('center');

    my $frame = Gtk3::Frame->new();
    $frame->set_shadow_type('etched-in');
    $frame->set_margin_start(100); $frame->set_margin_end(100);
    $frame->set_margin_top(50);    $frame->set_margin_bottom(50);

    my $inner = Gtk3::Box->new('vertical', 8);
    $inner->set_margin_start(40); $inner->set_margin_end(40);
    $inner->set_margin_top(30);   $inner->set_margin_bottom(30);

    my @lines = (
        ['Universidad de San Carlos de Guatemala',          13, TRUE],
        ['Facultad de Ingenieria - ECYS',                   11, FALSE],
        ['Escuela de Ciencias y Sistemas',                  11, FALSE],
        ['', 6, FALSE],
        ['Estructuras de Datos - Seccion C',                12, TRUE],
        ['Proyecto 1 - Fase 2  |  EDD MedTrack',           12, TRUE],
        ['', 6, FALSE],
        ['Desarrollador:',                                   11, TRUE],
        ['Josue Geovany Yahir Perez Avendano',              15, TRUE],
        ['Carne: 202300814',                                12, FALSE],
        ['', 6, FALSE],
        ['Auxiliar: Giovanni Saul Concoha Cax',             10, FALSE],
        ['Fecha: Marzo 2026',                               10, FALSE],
        ['', 6, FALSE],
        ['Tecnologias: Perl 5  +  GTK3  +  Graphviz',      10, FALSE],
    );
    for my $line (@lines) {
        my ($text, $size, $bold) = @$line;
        my $lbl = Gtk3::Label->new('');
        my $w = $bold ? 'bold' : 'normal';
        $lbl->set_markup("<span font='$size' weight='$w'>$text</span>");
        $lbl->set_halign('center');
        $inner->pack_start($lbl, FALSE, FALSE, 0);
    }
    $frame->add($inner);
    $outer->pack_start($frame, FALSE, FALSE, 0);
    return $outer;
}

sub show { $_[0]->{window}->show_all(); }
sub hide { $_[0]->{window}->hide(); }

1;