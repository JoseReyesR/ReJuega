# 🧸 ReJuega — Guía de Instalación, Configuración y Pruebas para el Equipo

Aplicación Android para la gestión trazable de donaciones de juguetes infantiles, con:

- **App Android nativa (Kotlin + Jetpack Compose)** — versión estable en producción.
- **App Android migrada (Flutter + Riverpod)** — versión paralela en fase de pruebas finales.
- **Backend compartido (Node.js + Express + MySQL)** con respaldo Firebase Firestore y sincronización automática Firestore → MySQL al arrancar el servidor.

📌 **Lee este documento completo antes de ejecutar el proyecto.** La mayoría de errores comunes están en la sección [Solución de problemas](#15--solución-de-problemas).

📅 Última actualización: noviembre 2026 — proyecto con versión Kotlin estable y versión Flutter en Fase 7 (pruebas finales).

---

## 📋 Contenido

1. [Requisitos previos](#1-requisitos-previos)
2. [Clonar el repositorio](#2-clonar-el-repositorio)
3. [Archivos ignorados esenciales (pedir por .zip)](#3-archivos-ignorados-esenciales-pedir-por-zip)
4. [Configurar la base de datos MySQL](#4-configurar-la-base-de-datos-mysql)
5. [Configurar el servidor Node.js](#5-configurar-el-servidor-nodejs)
6. [Permitir conexiones desde un celular físico](#6-permitir-conexiones-desde-un-celular-físico)
7. [📱 Ejecutar la app Kotlin (Android Studio)](#7--ejecutar-la-app-kotlin-android-studio)
8. [🐦 Ejecutar la app Flutter](#8--ejecutar-la-app-flutter)
9. [Estructura del proyecto](#9-estructura-del-proyecto)
10. [Endpoints disponibles](#10-endpoints-disponibles)
11. [Arquitectura y fuentes de datos](#11-arquitectura-y-fuentes-de-datos)
12. [Sistema de roles](#12-sistema-de-roles)
13. [Scripts de sincronización y respaldo](#13-scripts-de-sincronización-y-respaldo)
14. [🧪 Plan de pruebas (versión Flutter)](#14--plan-de-pruebas-versión-flutter)
15. [🐞 Solución de problemas](#15--solución-de-problemas)
16. [Buenas prácticas Git](#16-buenas-prácticas-git)
17. [Comandos útiles](#17-comandos-útiles)
18. [Datos semilla incluidos](#18-datos-semilla-incluidos)
19. [Responsables y contacto](#-responsables-y-contacto)

---

## 1. Requisitos previos

| Herramienta | Versión probada | Comando de verificación |
|---|---|---|
| Android Studio | 2024.x o superior | — |
| JDK | 17 o 21 (incluido en Android Studio) | Ver sección 7.2 |
| Flutter SDK | 3.x (canal stable) | `flutter --version` |
| Dart SDK | 3.x (viene con Flutter) | `dart --version` |
| Node.js | v18+ (probado en v24.16.0) | `node --version` |
| npm | 9+ (probado en 11.13.0) | `npm --version` |
| MySQL | 8.0.x (probado en 8.0.46) | `mysql --version` |
| MySQL Workbench | 8.x (opcional pero recomendado) | — |
| Git | Cualquier versión reciente | `git --version` |

⚠️ No necesitas instalar Express ni firebase-admin globalmente. Se instalan por proyecto con `npm install`.

---

## 2. Clonar el repositorio

```bash
git clone https://github.com/JoseReyesR/ReJuega.git
cd ReJuega
```

Verifica que tengas estas carpetas principales:

```text
ReJuega/
├── app/                 → App Android (Kotlin + Jetpack Compose) — versión estable
├── rejuega_flutter/     → App Android (Flutter + Riverpod) — versión en pruebas
├── server/              → Servidor Node.js + Express + scripts SQL y de sync
└── README.md            → Este documento
```

🌿 **Ramas:**
- `main` / `develop_server` → desarrollo estable de Kotlin y backend.
- `flutter-migration` → desarrollo de la versión Flutter. Úsala solo si trabajas en Flutter.

---

## 3. Archivos ignorados esenciales (pedir por .zip)

El `.gitignore` protege secretos, por lo que algunos archivos necesarios NO están en el repo. Pídeselos al líder del equipo en un .zip por canal privado (nunca por Git):

| Archivo | ¿Obligatorio? | Para qué sirve |
|---|---|---|
| `server/firebase-service-account.json` | ✅ Sí, crítico | Permite al servidor escribir en Firestore (scripts de sync y cambio de roles) |
| `server/.env` | 🔶 Recomendado | Tus variables locales (contraseña de MySQL). También puedes crearlo desde `.env.example` |
| `app/google-services.json` | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Android (Kotlin) |
| `rejuega_flutter/android/app/google-services.json` | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Flutter |

Verifica si te falta algo:

```bash
git check-ignore -v server/firebase-service-account.json
git ls-files app/google-services.json
```

❌ **NO pidas ni compartas:** `node_modules/` (se regenera con `npm install`).

📥 Al recibir el zip: coloca `firebase-service-account.json` dentro de `server/` y `.env` dentro de `server/`.

---

## 4. Configurar la base de datos MySQL

### 4.1 Asegúrate de que MySQL esté corriendo

Windows: abre `services.msc` y verifica que el servicio `MySQL80` esté **En ejecución**. O abre MySQL Workbench y conecta a tu instancia local.

### 4.2 Ejecutar el script de esquema y datos semilla

El script crea la base `rejuega_db`, las 9 tablas y los datos semilla base.

**Opción A — MySQL Workbench (recomendada):**
1. Abre `server/database/rejuega_schema.sql` en Workbench.
2. Clic en el ícono de rayo (⚡ Execute).

**Opción B — Consola:**

```bash
cd server
mysql -u root -p < database/rejuega_schema.sql
```

### 4.3 Verificar

```sql
USE rejuega_db;
SHOW TABLES;
SELECT COUNT(*) FROM users;      -- esperado base: 8
SELECT COUNT(*) FROM campaigns;  -- esperado base: 5
SELECT COUNT(*) FROM materials;  -- esperado: 7
```

💡 **Importante:** estos son los conteos base del script. Cuando arranques el servidor por primera vez, la auto-reconciliación copiará desde Firestore los datos de prueba del equipo (campañas, donaciones, usuarios extra), por lo que los conteos finales serán mayores. Es el comportamiento esperado.

🔐 Si tu usuario root tiene contraseña distinta, solo ajústala en tu `.env` local (paso 5.2). Nunca la subas a Git.

---

## 5. Configurar el servidor Node.js

### 5.1 Instalar dependencias

```bash
cd server
npm install
```

Instala: `express`, `mysql2`, `cors`, `dotenv`, `uuid`, `firebase-admin` y `nodemon` (dev).

### 5.2 Crear tu archivo `.env`

```bash
copy .env.example .env        # Windows
cp .env.example .env          # Mac/Linux
```

Edita `server/.env`:

```env
PORT=3000
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=TU_CONTRASENA_MYSQL
DB_NAME=rejuega_db
DB_PORT=3306
ALLOWED_ORIGINS=*
```

🚫 **REGLA DE ORO:** el `.env` NUNCA se sube a Git (ya está en `.gitignore`).

### 5.3 Colocar la clave de servicio de Firebase

Copia el archivo `firebase-service-account.json` (del zip del líder) dentro de `server/`.

Sin este archivo fallarán: los scripts de sincronización y el cambio de roles desde el servidor.

### 5.4 Iniciar el servidor

```bash
npm run dev
```

Salida esperada:

```text
✅ Conectado a MySQL: rejuega_db
🚀 Servidor corriendo en http://localhost:3000
🔄 Auto-reconciliación Firestore → MySQL iniciada...
✅ Auto-reconciliación completada
```

💡 La auto-reconciliación integra a MySQL todo lo que exista en Firestore y falte en MySQL (útil tras una caída del servidor). Es idempotente: puede correr muchas veces sin duplicar datos.

### 5.5 Verificar en el navegador

- `http://localhost:3000` → JSON de estado de la API.
- `http://localhost:3000/api/materiales` → lista 7 materiales.

💡 El servidor escucha en `0.0.0.0` para permitir conexiones desde emulador y celulares en la misma red.

---

## 6. Permitir conexiones desde un celular físico

Solo necesario si pruebas en celular físico (el emulador no lo necesita).

### 6.1 Abrir el puerto 3000 en el Firewall de Windows

PowerShell como administrador:

```powershell
New-NetFirewallRule -DisplayName "Node.js ReJuega API" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
```

### 6.2 Conocer la IP de tu PC

```powershell
ipconfig
```

Copia la **Dirección IPv4** (ej. `192.168.1.100`).

### 6.3 Configurar la app

**Kotlin** — edita `app/src/main/java/pe/rejuega/app/data/remote/ApiConfig.kt`:

```kotlin
const val NODE_BASE_URL = "http://TU_IP_LOCAL:3000/"   // ej. http://192.168.1.100:3000/
```

**Flutter** — edita `rejuega_flutter/lib/data/remote/api/api_config.dart`:

```dart
static const String nodeBaseUrl = 'http://TU_IP_LOCAL:3000/';
```

📶 Tu PC y tu celular deben estar en la **misma red Wi-Fi**.

Para **emulador**, en cambio usa `http://10.0.2.2:3000/` en ambas apps.

---

## 7. 📱 Ejecutar la app Kotlin (Android Studio)

### 7.1 Abrir el proyecto

Android Studio → Open → selecciona la carpeta raíz `ReJuega`.

Espera el Gradle Sync inicial (puede tardar varios minutos).

### 7.2 ⚠️ FIX conocido: error de `jlink.exe`

Si al compilar ves:

```text
Cause: jlink executable C:\Users\usuario\.vscode\extensions\redhat.java-1.58.0-win32-x64\jre\25.0.4.1-win32-x86_64\bin\jlink.exe does not exist.
```

**Soluciones más comunes:**

**Solución 1: Cambiar la JVM de Gradle en Android Studio (la más usada)**

1. Abre Android Studio.
2. Ve a **File → Settings → Build, Execution, Deployment → Build Tools → Gradle**.
3. En **Gradle JVM**, cambia de la versión 25 a **17 o 21** (la que viene con Android Studio).
4. Clic en **Apply → OK**.
5. **File → Sync Project with Gradle Files**.

**Solución 2: Agregar `org.gradle.java.home` en `gradle.properties`**

📂 `gradle.properties` (raíz del proyecto):

```properties
org.gradle.java.home=C:\\Program Files\\Android\\Android Studio\\jbr
```

**Solución 3: Desinstalar la extensión de Java de VS Code**

Si no usas VS Code para Java, desinstala la extensión **Red Hat Java** para evitar conflictos de rutas.

### 7.3 Firebase

`app/google-services.json` debe existir (en el repo o desde el zip del líder).

Si Android Studio lo pide, acepta actualizar los servicios de Google.

### 7.4 Cloudinary (subida de imágenes)

Las constantes deben coincidir con la cuenta del equipo:

`app/.../data/remote/DonationRepository.kt` y `app/.../data/repository/CampaignGalleryRepository.kt`:

```kotlin
private const val CLOUD_NAME = "NOMBRE_DE_CLOUD_DEL_EQUIPO"
private const val UPLOAD_PRESET = "rejuega_preset"
```

📣 Pídele al líder el `CLOUD_NAME` si ves `TU_CLOUD_NAME`.

### 7.5 Tráfico sin cifrar (HTTP local)

Verifica que `AndroidManifest.xml` contenga:

```xml
<application
    android:usesCleartextTraffic="true"
    ... >
```

### 7.6 Ejecutar

Orden de encendido:

1. MySQL corriendo (servicio activo).
2. Servidor Node: `cd server` → `npm run dev`.
3. App Android: botón Run ▶ en Android Studio.

Prueba rápida de integración: **Menú lateral (Admin/Gestor) → Pruebas del Servidor → Ejecutar todas las pruebas**. Debes ver tarjetas con códigos 200, 201, 400 y 404.

---

## 8. 🐦 Ejecutar la app Flutter

### 8.1 Verificar instalación de Flutter

```bash
flutter doctor
```

Debe mostrar todo en verde (Android SDK, Android Studio, dispositivos conectados).

### 8.2 Instalar dependencias

```bash
cd rejuega_flutter
flutter pub get
```

### 8.3 Colocar el archivo de Firebase

Asegúrate de que `rejuega_flutter/android/app/google-services.json` exista. Pídelo por zip si falta.

### 8.4 Configurar la IP del servidor

Edita `lib/data/remote/api/api_config.dart`:

```dart
static const String nodeBaseUrl = 'http://TU_IP_LOCAL:3000/';

// Timeouts holgados para redes Wi-Fi lentas (evitan el banner "Sin conexión" falso):
static const int connectTimeoutSeconds = 15;
static const int receiveTimeoutSeconds = 20;
static const int sendTimeoutSeconds = 20;
```

### 8.5 compileSdk y desugaring (requerido)

📂 `rejuega_flutter/android/app/build.gradle.kts`:

```kotlin
android {
    namespace = "pe.rejuega.app"
    compileSdk = 37          // requerido por permission_handler_android
    ndkVersion = "25.1.8937393"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true   // requerido por flutter_local_notifications
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }
    // ...
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

### 8.6 Ejecutar en dispositivo

```bash
flutter run
```

O desde Android Studio: abrir la carpeta `rejuega_flutter` y hacer clic en ▶.

### 8.7 Comandos útiles de Flutter

```bash
flutter clean                    # Limpia el build
flutter pub get                  # Reinstala dependencias
flutter analyze                  # Analiza el código
flutter test                     # Ejecuta pruebas unitarias y de widget
flutter test integration_test/   # Ejecuta pruebas E2E en dispositivo
flutter build apk                # Compila APK release
flutter build appbundle          # Compila AAB para Play Store
```

### 8.8 Reglas de Firestore (obligatorias para edición y roles)

Firebase Console → **Firestore Database → Reglas** → pega y publica:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function estaAutenticado() { return request.auth != null; }

    function existeUsuario(uid) {
      return exists(/databases/$(database)/documents/users/$(uid));
    }

    function rolUsuario(uid) {
      return get(/databases/$(database)/documents/users/$(uid)).data.rol;
    }

    function esAdministrador() {
      return estaAutenticado() && existeUsuario(request.auth.uid)
        && rolUsuario(request.auth.uid) == "Administrador";
    }

    function esGestor() {
      return estaAutenticado() && existeUsuario(request.auth.uid)
        && rolUsuario(request.auth.uid) == "Gestor";
    }

    function esGestorOAdmin() { return esAdministrador() || esGestor(); }

    function esPropietario(uid) {
      return estaAutenticado() && request.auth.uid == uid;
    }

    match /users/{userId} {
      allow read: if esPropietario(userId) || esAdministrador();
      allow create: if esPropietario(userId) && request.resource.data.rol == "Donante";
      allow update: if esPropietario(userId) || esAdministrador();
      allow delete: if false;
    }

    match /donations/{docId} {
      allow read: if estaAutenticado();
      allow create: if estaAutenticado() && request.resource.data.uid == request.auth.uid;
      allow update: if esAdministrador()
        || (esPropietario(resource.data.uid)
            && resource.data.estadoTrazabilidad == "Pendiente");
      allow delete: if esPropietario(resource.data.uid)
        && resource.data.estadoTrazabilidad == "Pendiente";
    }

    match /campaigns/{docId} {
      allow read: if estaAutenticado();
      allow create, update, delete: if esGestorOAdmin();
    }

    match /deliveryPoints/{docId} {
      allow read: if estaAutenticado();
      allow create, update, delete: if esGestorOAdmin();
    }

    match /pickupEvents/{docId} {
      allow read: if estaAutenticado();
      allow create, update, delete: if esGestorOAdmin();
    }

    match /campaignGallery/{docId} {
      allow read: if estaAutenticado();
      allow create, update, delete: if esGestorOAdmin();
    }

    match /notifications/{docId} {
      allow read: if esPropietario(resource.data.uidDestinatario) || esAdministrador();
      allow create: if esGestorOAdmin();
      allow update: if esPropietario(resource.data.uidDestinatario) || esGestorOAdmin();
      allow delete: if esGestorOAdmin();
    }

    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

---

## 9. Estructura del proyecto

```text
ReJuega/
├── app/                          # APP ANDROID (Kotlin + Compose) — estable
│   └── src/main/java/pe/rejuega/app/
│       ├── data/
│       │   ├── local/            # Room (caché offline / respaldo)
│       │   ├── remote/           # Firebase, Cloudinary, Retrofit, DTOs
│       │   └── repository/       # Repositorios (fuentes de datos)
│       ├── viewmodel/            # ViewModels (MVVM)
│       ├── ui/
│       │   ├── screens/          # Pantallas Compose
│       │   ├── components/       # Menú lateral, tarjetas
│       │   └── navigation/       # Rutas y NavHost
│       ├── domain/model/         # Modelos de dominio
│       ├── utils/                # RefreshTrigger, fechas, imágenes
│       └── service/              # Servicio FCM
│
├── rejuega_flutter/              # APP FLUTTER — en pruebas finales
│   ├── lib/
│   │   ├── app.dart              # MaterialApp + ProviderScope
│   │   ├── main.dart             # Punto de entrada
│   │   ├── firebase_options.dart # Configuración generada por FlutterFire
│   │   │
│   │   ├── data/
│   │   │   ├── local/            # Almacenamiento local (reservado)
│   │   │   │   ├── datastore/
│   │   │   │   ├── db/
│   │   │   │   └── sharedprefs/
│   │   │   ├── remote/
│   │   │   │   ├── api/          # api_config, http_client, node_api,
│   │   │   │   │                 # cloudinary_service, geocoding_service
│   │   │   │   ├── firebase/     # auth_service, fcm_service
│   │   │   │   └── model/        # node_dtos, parse_utils
│   │   │   └── repository/       # Repositorios (patrón Node → Firestore)
│   │   │       ├── campaign_repository.dart
│   │   │       ├── donation_repository.dart
│   │   │       ├── gallery_repository.dart
│   │   │       ├── material_repository.dart
│   │   │       ├── notification_repository.dart
│   │   │       ├── punto_recojo_repository.dart
│   │   │       ├── repo_utils.dart
│   │   │       └── user_repository.dart
│   │   │
│   │   ├── model/                # Modelos de dominio
│   │   │   ├── app_models.dart
│   │   │   └── user_model.dart
│   │   │
│   │   ├── util/                 # Utilidades
│   │   │   ├── date_utils.dart
│   │   │   ├── location_utils.dart
│   │   │   ├── logger.dart
│   │   │   ├── report_pdf_service.dart
│   │   │   └── report_service.dart
│   │   │
│   │   ├── view/                 # UI (screens, widgets, layouts, router, theme)
│   │   │   ├── layouts/shell_layout.dart
│   │   │   ├── router/app_router.dart
│   │   │   ├── theme/
│   │   │   │   ├── app_colors.dart
│   │   │   │   └── app_theme.dart
│   │   │   ├── widgets/app_drawer.dart
│   │   │   └── screens/
│   │   │       ├── admin/        # Dashboard, campañas, donaciones, puntos,
│   │   │       │                 # eventos, galería, usuarios
│   │   │       ├── campaign/     # Detalle de campaña
│   │   │       ├── donation/     # Registrar, mis donaciones, editar
│   │   │       ├── home/         # Lista de campañas con filtro
│   │   │       ├── impact/       # Huella ecológica, impacto ambiental
│   │   │       ├── login/        # Login y registro
│   │   │       ├── map/          # Mapa de puntos (flutter_map)
│   │   │       ├── notification/ # Centro de notificaciones
│   │   │       ├── profile/      # Mi perfil + cambio de contraseña
│   │   │       ├── reports/      # Hub + 7 reportes con export PDF
│   │   │       │   └── widgets/  # report_widgets.dart
│   │   │       ├── splash/       # Splash + restauración de sesión
│   │   │       └── test/         # Pruebas de servidor y capa de datos
│   │   │
│   │   └── viewmodel/            # Providers Riverpod
│   │       ├── auth_providers.dart
│   │       ├── campaign_providers.dart
│   │       └── data_providers.dart
│   │
│   ├── test/                     # Pruebas unitarias y de widget
│   ├── integration_test/         # Pruebas E2E
│   └── pubspec.yaml              # Dependencias Flutter
│
└── server/                       # SERVIDOR NODE.JS (compartido por ambas apps)
    ├── database/rejuega_schema.sql   # Esquema MySQL + datos semilla
    ├── scripts/
    │   ├── seed-to-firebase.js       # MySQL → Firestore (backup inicial)
    │   └── sync-from-firebase.js     # Firestore → MySQL (reconciliación)
    ├── src/
    │   ├── models/                   # Consultas SQL
    │   ├── controllers/              # Lógica de negocio y códigos HTTP
    │   └── routes/                   # Endpoints REST
    ├── server.js                     # Entrada + auto-reconciliación
    ├── db.js                         # Pool MySQL + Firestore (firebase-admin)
    ├── firebase-service-account.json # ⚠️ IGNORADO: pedir por zip
    ├── .env.example                  # Plantilla de variables (sí se sube)
    └── .env                          # ⚠️ IGNORADO: tus variables locales
```

---

## 10. Endpoints disponibles

Base: `http://localhost:3000` (o tu IP local).

| Método | Endpoint | Descripción |
|---|---|---|
| GET | `/api/materiales` | Lista materiales (huella ecológica) |
| GET | `/api/materiales/:id` | Material por ID (404 si no existe) |
| POST | `/api/materiales` | Crear material (400 si faltan campos) |
| GET | `/api/campaigns` | Lista campañas (`?estado=Activa`) |
| GET | `/api/campaigns/:id` | Campaña por ID |
| POST | `/api/campaigns` | Crear campaña |
| PUT | `/api/campaigns/:id` | Editar campaña |
| PUT | `/api/campaigns/:id/estado` | Cerrar/activar campaña |
| DELETE | `/api/campaigns/:id` | Eliminar campaña (cascada) |
| GET | `/api/donations` | Lista donaciones (`?user_id=`, `?campaign_id=`) |
| GET | `/api/donations/:id` | Donación por ID + historial |
| POST | `/api/donations` | Registrar donación |
| PUT | `/api/donations/:id` | Editar donación (solo estado Pendiente) |
| PUT | `/api/donations/:id/estado` | Avanzar/rechazar estado (trazabilidad) |
| DELETE | `/api/donations/:id` | Eliminar donación (solo Pendiente) |
| GET | `/api/users` | Lista usuarios |
| GET | `/api/users/:uid` | Usuario por UID |
| POST | `/api/users/sync` | Sincronizar usuario desde Firebase Auth |
| PUT | `/api/users/:uid` | Actualizar perfil (incluye `fcm_token`) |
| PUT | `/api/users/:uid/rol` | Cambiar rol (**solo Administrador**) |
| GET | `/api/delivery-points` | Puntos fijos de recojo |
| POST | `/api/delivery-points` | Crear punto fijo |
| PUT | `/api/delivery-points/:id` | Editar punto fijo |
| DELETE | `/api/delivery-points/:id` | Eliminar punto fijo |
| GET | `/api/pickup-events` | Eventos de recojo (`?campaign_id=`) |
| POST | `/api/pickup-events` | Crear evento |
| PUT | `/api/pickup-events/:id` | Editar evento |
| DELETE | `/api/pickup-events/:id` | Eliminar evento |
| GET | `/api/campaign-gallery/campaign/:id` | Evidencias de una campaña |
| POST | `/api/campaign-gallery` | Subir evidencia |
| DELETE | `/api/campaign-gallery/:id` | Eliminar evidencia |
| GET | `/api/notifications/user/:uid` | Notificaciones de un usuario |
| GET | `/api/notifications/user/:uid/unread-count` | Conteo de no leídas |
| POST | `/api/notifications` | Crear notificación |
| PUT | `/api/notifications/:id/read` | Marcar una como leída |
| PUT | `/api/notifications/user/:uid/read-all` | Marcar todas como leídas |

---

## 11. Arquitectura y fuentes de datos

```text
[ UI Jetpack Compose / Flutter ]
             ↓
[ ViewModel (StateFlow) / Providers Riverpod ]
             ↓
[ Repository ]
   ├─ 1º) SERVIDOR NODE + MySQL   → fuente primaria (cliente-servidor)
   ├─ 2º) Firebase Firestore      → respaldo en la nube
   └─ 3º) Room (SQLite) / semilla local → caché offline
```

- **Lectura:** Node primero; si falla (server caído), Firestore; si falla, Room o semilla local.
- **Escritura:** Node (MySQL) + copia best-effort en Firestore (con logs visibles de OK/FAIL).
- **Auto-reconciliación:** al arrancar el servidor, todo lo que exista solo en Firestore se integra a MySQL (`INSERT IGNORE`, sin duplicar).
- **Autenticación:** Firebase Auth (login, registro, cambio de contraseña por correo).
- **Imágenes:** Cloudinary (la app sube y guarda la URL).
- **Notificaciones push:** Firebase Cloud Messaging (token guardado en MySQL vía `PUT /api/users/:uid`).
- **Mapas:** osmdroid / OpenStreetMap (Kotlin) — `flutter_map` / OpenStreetMap (Flutter). Sin API key.
- **Geocoding:** Nominatim (OpenStreetMap) para búsqueda de direcciones al crear puntos/eventos.
- **Reportes:** generación de PDF en el propio dispositivo (`pdf` + `printing`), sin servicios externos.
- **Offline:** con el servidor caído, la app sigue leyendo desde Firestore y muestra el banner "Sin conexión con el servidor".

---

## 12. Sistema de roles

| Capacidad | Donante | Gestor | Administrador |
|---|:---:|:---:|:---:|
| Ver campañas y donar juguetes | ✅ | ✅ | ✅ |
| Mis donaciones, huella, impacto, mapa (menú donante) | ✅ | ❌ | ❌ |
| Panel de gestión (campañas, donaciones, puntos, eventos, galería, reportes) | ❌ | ✅ | ✅ |
| Ver lista de usuarios | ❌ | ✅ | ✅ |
| Cambiar rol de un usuario | ❌ | ❌ | ✅ |
| Reporte "Usuarios y Roles" (R8) | ❌ | ❌ | ✅ |
| Pruebas del Servidor (menú) | ❌ | ✅ | ✅ |

**Segmentación de UI (versión Flutter):**
- El drawer y el toolbar cambian según el rol en vivo (StreamProvider sobre Firestore).
- Toolbar: la hojita (Huella Ecológica) solo aparece para Donante; la campana y logout para todos.
- Donante: NO ve "Pruebas del Servidor" ni la sección GESTIÓN.
- Gestor/Admin: NO ven las opciones de donante (Mis Donaciones, Mapa, Huella, Impacto).

**Reglas del cambio de rol:**

- Solo un Administrador puede cambiar roles (el servidor valida y responde 403 si no).
- El cambio solo funciona con el servidor encendido (actualiza MySQL y Firestore a la vez).
- Un Admin no puede quitarse el rol a sí mismo (protección contra quedar sin admins).
- Con el servidor caído, la app muestra: *"Servidor no disponible. No puedes cambiar roles…"*

---

## 13. Scripts de sincronización y respaldo

| Comando | Dirección | Cuándo usarlo |
|---|---|---|
| (automático al arrancar) | Firestore → MySQL | Siempre: el servidor se auto-reconcilia al iniciar |
| `npm run sync:from-firebase` | Firestore → MySQL | Manual, tras una caída larga o para forzar reconciliación |
| `npm run seed:to-firebase` | MySQL → Firestore | Una vez, para sembrar el backup inicial desde MySQL |

**Notas:**

- Todos son idempotentes (`INSERT IGNORE` / `set()` por ID): correrlos varias veces no duplica datos.
- Requieren `firebase-service-account.json` en `server/` (ver sección 3).

---

## 14. 🧪 Plan de pruebas (versión Flutter)

Organizado por tipo de prueba, de más simple a más complejo (pirámide de testing).

### Pirámide de pruebas

```text
                    /\
                   /  \          E2E (pocas, críticas)
                  /____\
                 /      \        Integración (algunas)
                /________\
               /          \      Widget (varias)
              /____________\
             /              \    Unitarias (muchas, base)
            /________________\
```

### Cuadro de tipos de prueba

| # | Tipo | Qué valida | Herramienta | Automatizable | Dificultad | N° aprox |
|---|---|---|---|:---:|:---:|:---:|
| T1 | 🔵 Unitaria | Lógica pura aislada (sin red, sin UI) | `flutter_test` + `mocktail` | ✅ | 🟢 Fácil | ~25 |
| T2 | 🟣 Widget | UI de un componente aislado | `flutter_test` + `WidgetTester` | ✅ | 🟡 Media | ~10 |
| T3 | 🟠 Integración | Conexión entre capas (repo ↔ Node/Firestore) | `flutter_test` + servidor real | ⚠️ Semi | 🟡 Media | ~8 |
| T4 | 🔴 E2E | Flujos completos de usuario en app real | `integration_test` | ✅ | 🟠 Media-Alta | ~5 |
| T5 | 🟢 Regresión | Lo que ya funcionaba sigue funcionando | Reusar T3/T4 + manual | ⚠️ Semi | 🟢 Fácil | ~10 |
| T6 | 🟤 Seguridad | Reglas de Firestore por rol | Manual + Firebase Console | ❌ Manual | 🟡 Media | ~8 |
| T7 | ⚪ Rendimiento | Tiempos de carga, memoria | DevTools | ⚠️ Semi | 🟢 Fácil | ~4 |
| T8 | 📱 Compatibilidad | Funciona en distintos dispositivos | Manual | ❌ Manual | 🟢 Fácil | ~3 |

### Orden de ejecución recomendado

1. **T1 Unitarias** → pruebas de lógica pura: `ReportService`, `parse_utils`, `AppDateUtils`, modelos (~30 min)
2. **T2 Widget** → `KpiCard`, `BarRow`, `AppDrawer` por rol (~20 min)
3. **T3 Integración** → repositorios contra Node real (~15 min)
4. **T4 E2E** → 2 flujos críticos con `integration_test` (~45 min)
5. **T6 Seguridad** → Simulador de Reglas de Firebase (~20 min)
6. **T7 Rendimiento** → DevTools (FPS, memoria) (~15 min)
7. **T5 Regresión** → `flutter test` completo (~10 min)
8. **T8 Compatibilidad** → distintos dispositivos y modo oscuro (~20 min)

### Dependencias de testing

```bash
flutter pub add --dev mocktail
flutter pub add --dev integration_test
flutter pub add --dev http_mock_adapter
```

### Estructura de carpetas de pruebas

```text
rejuega_flutter/
├── test/
│   ├── unit/                 # 🔵 Unitarias
│   ├── widget/               # 🟣 Widget
│   └── integration/          # 🟠 Integración (requiere Node corriendo)
└── integration_test/         # 🔴 E2E (requiere celular/emulador)
```

### Comandos para ejecutar pruebas

```bash
flutter test test/unit/           # Unitarias
flutter test test/widget/         # Widget
flutter test test/integration/    # Integración (con Node corriendo)
flutter test integration_test/    # E2E en dispositivo
flutter test                      # Todas (unit + widget)
```

---

## 15. 🐞 Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `jlink.exe does not exist` al compilar | Gradle usa el JRE de VS Code | Sección 7.2 (JVM 21/17) |
| Pruebas del servidor salen OFF | Servidor apagado o URL mal | `npm run dev` y revisar `ApiConfig.kt` / `api_config.dart` |
| OFF solo en emulador | URL con `localhost` | Usar `http://10.0.2.2:3000/` |
| OFF solo en celular | Firewall, IP cambió o distinta Wi-Fi | Sección 6 + `ipconfig` |
| Banner "Sin conexión" solo al abrir (Flutter) | Primer fetch con red inestable | Ya hay reintento automático; si persiste, sube timeouts (8.4) |
| `EADDRINUSE: port 3000` | Puerto ocupado | Cierra la otra instancia o cambia `PORT` |
| `Cannot GET /` | Falta ruta raíz o archivo equivocado | Verifica `server.js` y prueba `/api/materiales` |
| `Cannot read properties of undefined (reading 'cert')` | Falta `firebase-admin` o la clave de servicio | `npm install firebase-admin` + colocar `firebase-service-account.json` |
| Push bloqueado por GitHub (GH013, secret) | Se commiteó la clave de servicio | Sacarla del historial (rebase) y rotar la clave |
| Fecha "31/12/1969" en la app | `fecha_registro` nula o sin normalizar | Reiniciar el servidor (normalización `aMillis`); verificar MySQL |
| El rol vuelve a Donante al re-loguear | Cambio de rol hecho con server caído | Cambiar roles solo con server ON |
| `Cleartext HTTP not permitted` (Kotlin) | Falta permiso en Manifest | Sección 7.5 |
| Gradle cache corrupto | Caché de configuración | `.\gradlew --stop` + `clean` + Invalidate Caches |
| No carga el mapa (Kotlin) | Sin User-Agent osmdroid | Verificar `Configuration` en `ReJuegaApp.kt` |
| No carga el mapa (Flutter) | Sin `userAgentPackageName` en `TileLayer` | Verificar `map_screen.dart` |
| Login falla | Cuenta no existe en Firebase | Registrar cuenta nueva desde la app |
| `permission_handler_android requires SDK 37` (Flutter) | Plugin requiere SDK mayor | `compileSdk = 37` en `android/app/build.gradle.kts` (sección 8.5) |
| `requires core library desugaring` (Flutter) | `flutter_local_notifications` requiere desugaring | Habilitar `isCoreLibraryDesugaringEnabled = true` + dependencia `desugar_jdk_libs` (sección 8.5) |
| PDF muestra recuadros con X (CO₂, flechas) | Helvetica no soporta subíndices/flechas Unicode | `report_pdf_service.dart` ya normaliza con `_safe()` |
| `Bind parameters must not contain undefined` | Flutter enviaba campos vacíos al crear puntos/eventos | Strings vacíos → `null` en `punto_recojo_repository.dart` |
| `Illegal percent encoding in URI` al donar | Título con ñ/espacios en la ruta | El título viaja por `extra`, no por la URI |
| Edición no se refleja en Firestore | `set()` sin merge o catch silencioso | Repositorios usan `SetOptions(merge: true)` + logs visibles |
| `permission-denied` en Firestore | Reglas desactualizadas | Publicar las reglas de la sección 8.8 |
| Botón retroceso cierra la app | Navegación con `go()` en lugar de `push()` | Drawer y pantallas usan `context.push()` |

---

## 16. Buenas prácticas Git

**Nunca subas:** `.env`, `firebase-service-account.json`, `node_modules`, `google-services.json`, contraseñas, claves privadas.

**Archivos esenciales ignorados:** se comparten por .zip privado (sección 3), jamás por Git.

**Ramas:** trabaja en `feature/nombre-corto` y haz merge con pull request.

**Commits convencionales:** `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.

**Antes de hacer push:**

1. `npm run dev` y prueba 1 endpoint.
2. Build de Android Studio sin errores (Kotlin) o `flutter analyze` sin errores (Flutter).
3. `git status` para confirmar que no vas a subir ignorados esenciales.

---

## 17. Comandos útiles

```bash
# Servidor
cd server
npm install                 # primera vez
npm run dev                 # desarrollo con auto-reinicio y auto-reconciliación
npm start                   # producción
npm run sync:from-firebase  # Firestore → MySQL (manual)
npm run seed:to-firebase    # MySQL → Firestore (backup inicial)

# Base de datos
mysql -u root -p < database/rejuega_schema.sql   # recrear BD desde cero

# Android (Kotlin)
.\gradlew clean
.\gradlew build

# Flutter
cd rejuega_flutter
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk
flutter build appbundle

# Red
ipconfig
New-NetFirewallRule -DisplayName "Node.js ReJuega API" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
```

---

## 18. Datos semilla incluidos

El script `rejuega_schema.sql` carga la semilla base:

| Tabla | Registros base | Detalle |
|---|---|---|
| users | 8 | 2 administradores + 1 gestor + 5 donantes |
| materials | 7 | Con imágenes y kg de CO₂ |
| campaigns | 5 | 4 activas + 1 cerrada |
| donations | 10 | En todos los estados de trazabilidad |
| donation_history | 24 | Trazabilidad completa |
| delivery_points | 3 | Puntos fijos en Trujillo |
| pickup_events | 3 | Eventos ligados a campañas |
| campaign_gallery | 5 | Evidencias fotográficas |
| notifications | 5 | Leídas y no leídas |

💡 Tras el primer arranque del servidor, la auto-reconciliación agrega desde Firestore los datos de prueba del equipo (campañas, donaciones, puntos y usuarios adicionales creados en sesiones reales), por lo que los conteos finales serán mayores. Ambos conjuntos conviven sin duplicarse.

### Cuentas de prueba

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | `admin@rejuega.app` | (canal del equipo) |
| Gestor | `ana.torres@correo.com` | (canal del equipo) |
| Donante | `donante@rejuega.app` | (canal del equipo) |

🔑 Por seguridad, las contraseñas no se publican en este README. También puedes registrar una cuenta nueva desde la pantalla de Login (nace como Donante; un Admin puede promoverla).

---

## 🤝 Responsables y contacto

| Área | Responsable | Contacto |
|---|---|---|
| Backend Node/MySQL | (nombre) | (correo) |
| App Android (Kotlin) | (nombre) | (correo) |
| App Android (Flutter) | (nombre) | (correo) |
| Firebase / Cloudinary | (nombre) | (correo) |
| Documentación | (nombre) | (correo) |

Última actualización del documento: noviembre 2026 — Proyecto ReJuega, curso de Aplicaciones Móviles.