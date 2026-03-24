# Manual de Usuario — EDD MedTrack Fase 2

**Universidad San Carlos de Guatemala — Facultad de Ingeniería**  
**Estructuras de Datos — 1S 2026**

---

## Inicio Rápido

### Ejecutar la aplicación

```bash
cd EDD_Proyecto1_Fase2
perl main.pl
```

### Requisitos previos

```bash
# En Kali Linux / Debian:
sudo apt install libgtk3-perl libjson-perl graphviz
```

---

## Pantalla de Login

Al abrir la aplicación aparecen tres pestañas:

### Pestaña "Iniciar Sesión"

| Campo | Descripción |
|---|---|
| Usuario | Para admin: `AdminHospital`. Para médicos: su número de colegio (ej: `COL-10001`) |
| Contraseña | Contraseña asignada |

**Credenciales del administrador:**
- Usuario: `AdminHospital`
- Contraseña: `MedTrack2025`

### Pestaña "Registro"

Permite registrar nuevos usuarios departamentales. Requiere aprobación implícita del administrador (acceso a la pantalla de registro en el login).

Campos obligatorios: Número de Colegio, Nombre Completo, Contraseña.

### Pestaña "Información"

Muestra datos del sistema y del desarrollador.

---

## Panel Administrador

### Menú lateral (sidebar)

| Opción | Función |
|---|---|
| 📋 Personal Médico | Gestionar AVL de usuarios |
| 🔧 Equipos (BST) | Gestionar equipos médicos |
| 📦 Suministros (B) | Gestionar suministros |
| 💊 Medicamentos | Ver lista de medicamentos |
| 🏢 Proveedores | Ver proveedores registrados |
| 📊 Matriz Dispersa | Ver relación proveedor/fabricante |
| 📁 Carga Masiva | Cargar archivos JSON |
| 📈 Reportes | Generar reportes Graphviz |

---

### Personal Médico (Árbol AVL)

**Buscar usuario:**
1. Ingresar el número de colegio en el campo de búsqueda.
2. Presionar "🔍 Buscar".
3. El resultado aparece en el mensaje inferior.

**Eliminar usuario:**
1. Ingresar el número de colegio.
2. Presionar "🗑 Eliminar".
3. El árbol se rebalancea automáticamente.

**Agregar usuario:**
Completar el formulario inferior con todos los campos y presionar "➕ Agregar".

**Cambiar recorrido:**
Seleccionar In-Orden / Pre-Orden / Post-Orden y presionar "↻".

**Filtrar por departamento:**
Usar el combo "Filtrar" para ver solo un departamento.

---

### Equipos Médicos (Árbol BST)

Misma lógica que Personal Médico. El código debe tener prefijo `EQU-`.

**Campos al registrar equipo:**
- Código (ej: `EQU-010`)
- Nombre
- Fabricante
- Precio unitario (en quetzales)
- Cantidad
- Fecha de ingreso (formato `YYYY-MM-DD`)
- Nivel mínimo de stock

---

### Suministros (Árbol B Orden 4)

El código debe tener prefijo `SUM-`. Solo muestra recorrido In-Orden (requisito del enunciado).

---

### Carga Masiva JSON

#### Formato de inventario (`inventario_ejemplo.json`):

```json
{
  "proveedor": [
    {
      "nit": "NIT-1234567",
      "nombre": "Distribuidora Médica S.A.",
      "telefono": "2222-1111",
      "direccion": "Zona 1, Guatemala",
      "fecha_entrega": "2025-01-15",
      "numero_factura": "FAC-001",
      "entrega": [
        {
          "tipo": "MEDICAMENTO",
          "codigo": "MED-001",
          "nombre": "Amoxicilina 500mg",
          "principio_activo": "Amoxicilina",
          "fabricante": "Pfizer",
          "precio_unitario": 12.50,
          "cantidad": 500,
          "fecha_vencimiento": "2027-06-30",
          "nivel_minimo": 50
        },
        {
          "tipo": "EQUIPO",
          "codigo": "EQU-001",
          "nombre": "Monitor Cardíaco",
          "fabricante": "Philips",
          "precio_unitario": 45000,
          "cantidad": 10,
          "fecha_ingreso": "2025-01-10",
          "nivel_minimo": 2
        }
      ]
    }
  ]
}
```

#### Formato de usuarios (`usuarios_ejemplo.json`):

```json
{
  "usuarios": [
    {
      "numero_colegio": "COL-10001",
      "nombre_completo": "Dr. Carlos Méndez",
      "tipo_usuario": "TIPO-01",
      "departamento": "DEP-MED",
      "especialidad": "Medicina Interna",
      "contrasena": "mipass123"
    }
  ]
}
```

**Pasos:**
1. Ir a "📁 Carga Masiva".
2. Presionar "📂 Examinar" y seleccionar el archivo.
3. Presionar "⬆ Cargar Inventario" o "⬆ Cargar Usuarios".
4. Revisar el log de resultados (ítems insertados y errores).

---

### Reportes Graphviz

1. Ir a "📈 Reportes".
2. Presionar el botón del reporte deseado (AVL, BST, Árbol B, Matriz, Medicam., Proveed.).
3. El reporte se genera y muestra en la pantalla.
4. Presionar "📈 TODOS" para generar todos los reportes de una vez.
5. Los archivos `.dot` y `.png` quedan guardados en la carpeta `reports/`.

---

## Panel Usuario Médico

Al iniciar sesión con credenciales de personal médico, el sistema muestra solo las opciones accesibles según el departamento.

### Tabla de permisos

| Departamento | Medicamentos | Equipos | Suministros |
|---|:---:|:---:|:---:|
| DEP-ADM (Administración) | ✓ | ✓ | ✓ |
| DEP-MED (Medicina General) | ✓ | — | ✓ |
| DEP-CIR (Cirugía) | — | ✓ | ✓ |
| DEP-LAB (Laboratorio) | — | ✓ | — |
| DEP-FAR (Farmacia) | ✓ | — | — |

### Consultar Inventario

1. Seleccionar el panel de medicamento, equipo o suministro.
2. Ingresar el código del ítem (ej: `MED-001`, `EQU-003`, `SUM-002`).
3. Presionar "🔍 Consultar" o tecla Enter.
4. Si el stock está en nivel mínimo o menor, aparece **⚠ STOCK BAJO**.

### Mi Perfil

1. Ir a "👤 Mi Perfil".
2. Editar el nombre completo y/o la contraseña.
3. Dejar el campo de contraseña vacío para no cambiarla.
4. Presionar "💾 Guardar Cambios".

---

## Tipos de Usuario

| Código | Descripción |
|---|---|
| TIPO-01 | Médico General |
| TIPO-02 | Médico Especialista / Cirujano |
| TIPO-03 | Enfermero/a |
| TIPO-04 | Técnico de Laboratorio |
| TIPO-05 | Personal Administrativo |

## Departamentos

| Código | Nombre |
|---|---|
| DEP-ADM | Administración General |
| DEP-MED | Medicina General y Consulta Externa |
| DEP-CIR | Cirugía y Quirófanos |
| DEP-LAB | Laboratorio Clínico |
| DEP-FAR | Farmacia Hospitalaria |
