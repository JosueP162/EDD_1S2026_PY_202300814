# Manual Técnico — EDD MedTrack Fase 2

**Universidad San Carlos de Guatemala**  
**Facultad de Ingeniería — ECYS**  
**Estructuras de Datos — 1S 2026**

---

## Arquitectura del Sistema

El sistema sigue el patrón **MVC (Model-View-Controller)** adaptado a Perl + GTK3:

```
EDD_Proyecto1_Fase2/
├── main.pl                    # Entry point
├── model/
│   ├── AVLTree.pm             # Árbol AVL (usuarios médicos)
│   ├── BSTTree.pm             # Árbol BST (equipos)
│   ├── BTree.pm               # Árbol B Orden 4 (suministros)
│   ├── DoubleLinkedList.pm    # Lista doble (medicamentos)
│   ├── CircularDoubleList.pm  # Lista circular doble (proveedores)
│   └── SparseMatrix.pm        # Matriz dispersa (proveedor/fabricante)
├── controller/
│   ├── AdminController.pm     # Lógica del administrador
│   ├── UserController.pm      # Lógica del usuario médico
│   └── JSONLoader.pm          # Carga masiva JSON
├── view/
│   ├── LoginView.pm           # Pantalla de inicio
│   ├── AdminView.pm           # Panel administrador
│   └── UserView.pm            # Panel usuario médico
└── reports/                   # Archivos .dot y .png generados
```

---

## Estructuras de Datos

### 1. Árbol AVL — `AVLTree.pm`

**Propósito:** Almacena el personal médico autorizado.  
**Clave de ordenamiento:** Número de colegio profesional (string lexicográfico).

**Operaciones:**
- `insert($nc, $nombre, $tipo, $dep, $esp, $pass)` — Inserta un usuario y rebalancea.
- `search($nc)` — Búsqueda O(log n).
- `delete($nc)` — Elimina y rebalancea usando rotaciones AVL.
- `update_user($nc, $nombre, $pass)` — Actualiza nombre o contraseña in-place.
- `inorder()`, `preorder()`, `postorder()` — Retornan array de nodos.
- `generate_dot($filepath)` — Genera archivo DOT para Graphviz.

**Rotaciones implementadas:**
- LL (rotación derecha simple)
- RR (rotación izquierda simple)
- LR (rotación izquierda-derecha doble)
- RL (rotación derecha-izquierda doble)

**Factor de balance:** `bf = height(left) - height(right)`. Se rebalancea cuando `|bf| > 1`.

---

### 2. Árbol BST — `BSTTree.pm`

**Propósito:** Inventario de equipos médicos (prefijo EQU).  
**Clave:** Código del equipo.

**Operaciones:**
- `insert`, `search`, `delete` — Operaciones estándar BST.
- Eliminación usa el sucesor inorden (nodo mínimo del subárbol derecho).
- `inorder()`, `preorder()`, `postorder()`.
- `generate_dot($filepath)`.

---

### 3. Árbol B Orden 4 — `BTree.pm`

**Propósito:** Inventario de suministros médicos (prefijo SUM).  
**Orden:** 4 → máximo 3 claves por nodo, máximo 4 hijos.

**Constantes:**
```perl
ORDER    = 4
MAX_KEYS = 3   (ORDER - 1)
MIN_KEYS = 1   (floor(ORDER/2) - 1)
```

**Operaciones:**
- `insert` — Usa `_insert_non_full` con split preventivo desde la raíz.
- `delete` — Maneja 3 casos: hoja, nodo interno con hijo con suficientes claves, y merge.
- Redistribución: `_borrow_from_prev`, `_borrow_from_next`.
- Fusión: `_merge`.
- `inorder()` — Recorrido inorden correcto para árbol B.
- `generate_dot` — Colores: amarillo (nodo lleno, 3 claves), verde (espacio disponible).

---

### 4. Lista Doblemente Enlazada — `DoubleLinkedList.pm`

**Propósito:** Inventario de medicamentos (prefijo MED).  
**Orden:** Insertada y mantenida en orden por código.

**Nodo:**
```perl
{ codigo, nombre, principio_activo, fabricante, precio, 
  cantidad, fecha_venc, nivel_minimo, prev, next }
```

---

### 5. Lista Circular Doblemente Enlazada — `CircularDoubleList.pm`

**Propósito:** Registro de proveedores con historial de entregas.  
**Estructura circular:** `head->prev` apunta al último nodo, `tail->next` apunta a `head`.

---

### 6. Matriz Dispersa — `SparseMatrix.pm`

**Propósito:** Comparativa proveedor (fila) vs fabricante (columna) con cantidad total.  
**Implementación:** Listas enlazadas cruzadas (sin arrays 2D).  
**Complejidad:** Solo almacena celdas con valores != 0.

---

## Controladores

### AdminController
- Delega todas las operaciones a los modelos correspondientes.
- Método `generate_all_reports()` llama a Graphviz via `dot -Tpng`.
- Credenciales hardcoded: usuario `AdminHospital`, contraseña `MedTrack2025`.

### UserController
- Tabla de permisos por departamento (hash `%PERMISSIONS`).
- `can_access($user_node, $tipo)` valida acceso antes de cada consulta.
- `authenticate($nc, $pass)` busca en AVL y verifica contraseña.

### JSONLoader
- Parsea JSON usando el módulo `JSON` de CPAN.
- Valida campos obligatorios, cantidades positivas, tipos reconocidos.
- Enruta ítems según campo `"tipo"`: MEDICAMENTO → ListaDoble, EQUIPO → BST, SUMINISTRO → BTree.

---

## Flujo de la Aplicación

```
main.pl
  │
  ├── Instancia 6 estructuras de datos
  ├── Instancia 3 controladores
  └── Inicia LoginView
        │
        ├── Admin login → AdminView (sidebar + 8 paneles en Stack)
        └── User login  → UserView  (sidebar + paneles según permisos)
```

---

## Reportes Graphviz

Todos los reportes se generan como archivos `.dot` y luego se convierten a `.png` con:
```bash
dot -Tpng archivo.dot -o archivo.png
```

Los PNGs se muestran directamente en la interfaz GTK3 via `Gtk3::Image`.

---

## Requerimientos del Sistema

- Perl 5.38+
- `libgtk3-perl` (bindings GTK3)
- `libjson-perl` (módulo JSON)
- `graphviz` (herramienta `dot`)
- Kali Linux / Debian / Ubuntu

## Instalación

```bash
chmod +x install.sh
./install.sh
perl main.pl
```
