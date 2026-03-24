#!/usr/bin/perl
use strict;
use utf8;
use warnings;
use FindBin qw($Bin);
use lib "$Bin/model";
use lib "$Bin/controller";
use lib "$Bin/view";

use Gtk3 -init;

use AVLTree;
use BSTTree;
use BTree;
use DoubleLinkedList;
use CircularDoubleList;
use SparseMatrix;

use JSONLoader;
use AdminController;
use UserController;

use LoginView;
use AdminView;
use UserView;

# ============================================================
# Directorio de reportes
# ============================================================
my $reports_dir = "$Bin/reports";
mkdir $reports_dir unless -d $reports_dir;

# ============================================================
# Instanciar estructuras de datos (modelos)
# ============================================================
my $avl_tree  = AVLTree->new();
my $bst_tree  = BSTTree->new();
my $btree     = BTree->new();
my $med_list  = DoubleLinkedList->new();
my $prov_list = CircularDoubleList->new();
my $matrix    = SparseMatrix->new();

# ============================================================
# Instanciar controladores
# ============================================================
my $json_loader = JSONLoader->new(
    avl_tree  => $avl_tree,
    bst_tree  => $bst_tree,
    btree     => $btree,
    med_list  => $med_list,
    prov_list => $prov_list,
    matrix    => $matrix,
);

my $admin_ctrl = AdminController->new(
    avl_tree    => $avl_tree,
    bst_tree    => $bst_tree,
    btree       => $btree,
    med_list    => $med_list,
    prov_list   => $prov_list,
    matrix      => $matrix,
    json_loader => $json_loader,
    reports_dir => $reports_dir,
);

my $user_ctrl = UserController->new(
    avl_tree => $avl_tree,
    bst_tree => $bst_tree,
    btree    => $btree,
    med_list => $med_list,
);

# ============================================================
# Variables de vistas (declaradas antes de los callbacks
# para que los closures puedan capturarlas por referencia)
# ============================================================
my $login_view;
my $admin_view;
my $user_view;

# ============================================================
# Callback: login como administrador
# ============================================================
my $on_admin = sub {
    # Destruir vista de usuario anterior si existe
    if (defined $user_view) {
        $user_view->hide();
        $user_view = undef;
    }

    $admin_view = AdminView->new(
        ctrl        => $admin_ctrl,
        reports_dir => $reports_dir,
        on_logout   => sub {
            $admin_view->hide();
            $admin_view = undef;
            $login_view->show();
        },
    );
    # CORRECTO: llamar ->show() sobre el objeto — internamente llama show_all() en la ventana GTK
    $admin_view->show();
};

# ============================================================
# Callback: login como usuario medico
# ============================================================
my $on_user = sub {
    my ($user_node) = @_;

    # Destruir vista de admin anterior si existe
    if (defined $admin_view) {
        $admin_view->hide();
        $admin_view = undef;
    }

    $user_view = UserView->new(
        ctrl      => $user_ctrl,
        user_node => $user_node,
        on_logout => sub {
            $user_view->hide();
            $user_view = undef;
            $login_view->show();
        },
    );
    # CORRECTO: igual que con AdminView — solo ->show(), nunca ->add() ni ->show_all() directo
    $user_view->show();
};

# ============================================================
# Instanciar y mostrar LoginView
# ============================================================
$login_view = LoginView->new(
    admin_ctrl => $admin_ctrl,
    user_ctrl  => $user_ctrl,
    on_admin   => $on_admin,
    on_user    => $on_user,
);
$login_view->show();

# ============================================================
# Bucle principal GTK
# ============================================================
Gtk3::main();