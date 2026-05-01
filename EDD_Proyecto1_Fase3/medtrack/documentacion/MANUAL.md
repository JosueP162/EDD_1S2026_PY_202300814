# EDD MedTrack F3 — Manual Técnico y de Usuario
## Hospital General San Carlos | Estructuras de Datos 1S-2026

---

## MANUAL DE USUARIO

### Credenciales de Acceso

| Usuario          | Contraseña     | Rol           |
|------------------|----------------|---------------|
| AdminHospital    | MedTrack2026.  | Administrador |
| COL-10245        | medgen2026     | Médico General (DEP-MED) |
| COL-10389        | cirug2026      | Cirujano (DEP-CIR) |
| COL-20134        | enfer2026      | Enfermera (DEP-FAR) |
| COL-20567        | pediat2026     | Enfermero (DEP-MED) |
| COL-30412        | lab2026        | Técnico Lab (DEP-LAB) |
| COL-30789        | medint2026     | Médico General (DEP-MED) |
| COL-40123        | neuro2026      | Neurocirujano (DEP-CIR) |
| COL-40456        | hema2026       | Técnico Lab (DEP-LAB) |
| COL-50111        | quirur2026     | Enfermera Quirúrgica (DEP-CIR) |
| COL-99001        | temporal2026   | **Sin depto** (pendiente) |
| COL-99002        | ortop2026      | **Sin depto** (pendiente) |

### Cómo Ejecutar

```bash
# 1. Verificar estructuras (sin display)
perl test_estructuras.pl

# 2. Ejecutar aplicación principal (requiere display)
perl medtrack.pl
```

### Funciones de Administrador
1. **Dashboard** — Estadísticas del sistema + raíz del Árbol de Merkle
2. **Carga Masiva** — Cargar usuarios.json, relaciones.json, inventario.json
3. **Red de Colaboración** — Ver grafo, agregar relaciones, asignar departamentos
4. **Pendientes** — Lista de usuarios sin departamento + asignación en línea
5. **Directorio Hash** — Consultar personal por tipo (TIPO-01..04)
6. **Solicitudes** — Aprobar/rechazar solicitudes de reabastecimiento
7. **Reportes** — Generar los 5 reportes Graphviz en PNG

### Funciones de Usuario
1. **Mi Panel** — Info personal + estadísticas de colaboración
2. **Solicitud Insumos** — Enviar solicitudes según departamento
3. **Colaboradores** — Ver directos, sugerencias BFS, enviar/gestionar solicitudes
4. **Mensajería** — Chat con colaboradores directos (persistido con LZW)
5. **Reportes** — Ver reportes del sistema

### Formato de Archivos JSON

#### usuarios.json
```json
{
  "usuarios": [
    {
      "numero_colegio": "COL-10245",
      "nombre_completo": "Ana Ramirez",
      "tipo_usuario": "TIPO-01",
      "departamento": "DEP-MED",
      "especialidad": "Medicina General",
      "contrasena": "medgen2026"
    }
  ]
}
```
- `departamento: null` → usuario queda en estado SIN-DEP (pendiente)

#### relaciones.json
```json
[
  { "solicitante": "COL-10245", "receptor": "COL-10389", "estado": "ACTIVA" },
  { "solicitante": "COL-20134", "receptor": "COL-10245", "estado": "PENDIENTE" },
  { "solicitante": "COL-30412", "receptor": "COL-20567", "estado": "RECHAZADA" }
]
```
- Solo ACTIVA genera arista en el grafo al cargar

---

## MANUAL TÉCNICO

### Estructuras de Datos Implementadas

#### 1. Árbol AVL (`medtrack.pl` — funciones `avl_*`)
- Almacena todos los usuarios indexados por `numero_colegio`
- Inserción, búsqueda y rotaciones (LL, RR, LR, RL) implementadas manualmente
- Recorrido inorder produce lista ordenada por colegio
- Complejidad: O(log n) inserción/búsqueda

#### 2. Tabla Hash (`hash_*`)
- 4 buckets fijos: TIPO-01..TIPO-04
- Función hash: `TIPO-0X → bucket X-1`
- Manejo de colisiones por **chaining** (listas de referencias)
- O(1) acceso por tipo, O(n/4) amortizado por bucket
- Se actualiza automáticamente al cambiar departamento

#### 3. Grafo No Dirigido (`grafo_*`)
- Representación: **lista de adyacencia** (`%grafo` hash de hashes)
- Cada arista se almacena en ambas direcciones (no dirigido)
- BFS 2-saltos para sugerencias de colaboración
- Solo relaciones ACTIVA generan aristas

#### 4. Lista Circular Doblemente Enlazada (`lcde_*`)
- Solicitudes de reabastecimiento en cola FIFO
- Cada nodo tiene punteros `next` y `prev`
- El último nodo apunta al primero (circular)
- Aprobación verifica stock en las 3 estructuras de inventario

#### 5. Compresión LZW (`lzw_compress / lzw_decompress`)
- Implementación desde cero sin módulos externos
- Diccionario inicial: 256 caracteres ASCII
- Compresión: construye diccionario de secuencias repetidas → códigos enteros
- Descompresión: reconstruye el texto original desde los códigos
- Persistencia: `chats/<numero_colegio>.lzw` (códigos separados por coma)
- Flujo: login → deserializar .lzw → sesión → serializar → comprimir → guardar

#### 6. Árbol de Merkle (`merkle_*`)
- Construido sobre las hojas de solicitudes de reabastecimiento
- Cada hoja: `sha256_hex` del contenido de la solicitud serializada
- Nodos internos: hash de la concatenación de sus dos hijos
- Nodos impares: el último se duplica (padding)
- La raíz actúa como "fingerprint" de integridad del historial

#### 7. Lista Doblemente Enlazada — Medicamentos (`med_*`)
- Inserción al final, búsqueda lineal por código
- Actualización de cantidad por referencia directa al nodo

#### 8. BST — Equipos (`bst_*`)
- Árbol binario de búsqueda por código de equipo
- Sin balanceo (suficiente para el tamaño esperado)

#### 9. Árbol B Orden 4 — Suministros (`btree_*`)
- Máximo 3 claves por nodo, split automático al llenar
- Búsqueda e inserción implementadas manualmente

### Reportes Graphviz Generados

| Archivo | Contenido |
|---------|-----------|
| `reportes/grafo_colaboracion.png` | Grafo completo, nodos coloreados por departamento |
| `reportes/lista_adyacencia.png`   | Representación de lista de adyacencia con record shapes |
| `reportes/tabla_hash.png`         | 4 buckets con chaining encadenado |
| `reportes/merkle.png`             | Árbol de Merkle con hashes truncados |
| `reportes/compresion.png`         | Archivos .lzw existentes en chats/ |

### Estructura de Directorios

```
medtrack/
├── medtrack.pl          ← Aplicación principal (Gtk3)
├── test_estructuras.pl  ← Suite de pruebas sin display
├── data/
│   ├── usuarios.json    ← Usuarios de prueba (11 registros)
│   ├── relaciones.json  ← Relaciones de colaboración (10 registros)
│   └── inventario.json  ← Medicamentos, equipos, suministros (5c/u)
├── chats/
│   └── *.lzw           ← Historiales comprimidos por usuario
├── reportes/
│   └── *.png / *.dot   ← Reportes generados por Graphviz
└── documentacion/
    └── MANUAL.md        ← Este archivo
```

### Dependencias

```
perl 5.38+
libgtk3-perl      ← Interfaz gráfica
libjson-perl      ← Parseo de archivos JSON
graphviz (dot)    ← Generación de reportes PNG
Digest::SHA       ← Árbol de Merkle (módulo core de Perl)
```

### Colores de Departamento en el Grafo

| Departamento | Color |
|--------------|-------|
| DEP-ADM | Rojo (#E74C3C) |
| DEP-MED | Azul (#3498DB) |
| DEP-CIR | Verde (#2ECC71) |
| DEP-LAB | Naranja (#F39C12) |
| DEP-FAR | Morado (#9B59B6) |
| SIN-DEP | Gris (#95A5A6) |
