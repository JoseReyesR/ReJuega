# 🧸 ReJuega — Guía de Instalación, Configuración, Pruebas y Despliegue

Aplicación Android para la gestión trazable de donaciones de juguetes infantiles, con:

- **App Android nativa (Kotlin + Jetpack Compose)** — versión estable en producción.
- **App Android migrada (Flutter + Riverpod)** — versión principal del proyecto, **desarrollo congelado en `v1.0-dev`** con pruebas T1–T6 en verde.
- **Backend compartido (Node.js + Express + MySQL)** con respaldo Firebase Firestore y sincronización automática Firestore → MySQL al arrancar el servidor.
- **Compatibilidad Flutter Web** (misma base de código, FCM omitido en navegador).

📌 **Lee este documento completo antes de ejecutar el proyecto.** La mayoría de errores comunes están en la sección [Solución de problemas](#17--solución-de-problemas).

📅 Última actualización: diciembre 2026 — desarrollo Flutter congelado (tag `v1.0-dev`, pruebas T1–T6 cerradas); fase de release y despliegue en curso sobre la rama `release/v1.0`.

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
15. [✅ Resultados de pruebas y cierre v1.0-dev](#15--resultados-de-pruebas-y-cierre-v10-dev)
16. [🚀 Release y despliegue (plan F0–F6)](#16--release-y-despliegue-plan-f0f6)
17. [🐞 Solución de problemas](#17--solución-de-problemas)
18. [Buenas prácticas Git](#18-buenas-prácticas-git)
19. [Comandos útiles](#19-comandos-útiles)
20. [Datos semilla incluidos](#20-datos-semilla-incluidos)
21. [Responsables y contacto](#21--responsables-y-contacto)

---

## 1. Requisitos previos

| Herramienta     | Versión probada                      | Comando de verificación |
| --------------- | ------------------------------------ | ----------------------- |
| Android Studio  | 2024.x o superior                    | —                       |
| JDK             | 17 o 21 (incluido en Android Studio) | Ver sección 7.2         |
| Flutter SDK     | 3.x (canal stable)                   | `flutter --version`     |
| Dart SDK        | 3.x (viene con Flutter)              | `dart --version`        |
| Node.js         | v18+ (probado en v24.16.0)           | `node --version`        |
| npm             | 9+ (probado en 11.13.0)              | `npm --version`         |
| MySQL           | 8.0.x (probado en 8.0.46)            | `mysql --version`       |
| MySQL Workbench | 8.x (opcional pero recomendado)      | —                       |
| Git             | Cualquier versión reciente           | `git --version`         |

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
├── rejuega_flutter/     → App Android (Flutter + Riverpod) — versión principal
├── server/              → Servidor Node.js + Express + scripts SQL y de sync
├── firestore-tests/     → Pruebas de reglas Firestore con emulador local (T6)
├── docs/pruebas/        → Evidencias y logs de pruebas
└── README.md            → Este documento
```

🌿 **Ramas y tags:**

| Ref                       | Propósito                                                             |
| ------------------------- | --------------------------------------------------------------------- |
| `main` / `develop_server` | Desarrollo estable de Kotlin y backend                                |
| `flutter-migration`       | Desarrollo de la versión Flutter — **congelada en tag `v1.0-dev`**    |
| `release/v1.0`            | Ícono, despliegue en la nube, APK release — terminará en tag `v1.0.0` |

---

## 3. Archivos ignorados esenciales (pedir por .zip)

El `.gitignore` protege secretos, por lo que algunos archivos necesarios NO están en el repo. Pídeselos al líder del equipo en un .zip por canal privado (nunca por Git):

| Archivo                                            | ¿Obligatorio?                  | Para qué sirve                                                                           |
| -------------------------------------------------- | ------------------------------ | ---------------------------------------------------------------------------------------- |
| `server/firebase-service-account.json`             | ✅ Sí, crítico                 | Permite al servidor escribir en Firestore (scripts de sync y cambio de roles)            |
| `server/.env`                                      | 🔶 Recomendado                 | Tus variables locales (contraseña de MySQL). También puedes crearlo desde `.env.example` |
| `app/google-services.json`                         | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Android (Kotlin)                                     |
| `rejuega_flutter/android/app/google-services.json` | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Flutter                                              |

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

💡 El servidor escucha en `0.0.0.0` y el middleware `cors` acepta origen dinámico con soporte de preflight `OPTIONS`, para permitir emulador, celulares y Flutter Web.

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

Copia la **Dirección IPv4** (ej. `192.168.100.106`).

### 6.3 Configurar la app

**Kotlin** — edita `app/src/main/java/pe/rejuega/app/data/remote/ApiConfig.kt`:

```kotlin
const val NODE_BASE_URL = "http://TU_IP_LOCAL:3000/"   // ej. http://192.168.100.106:3000/
```

**Flutter** — la URL es inyectable al compilar (ver sección 16.4). Por defecto usa tu IP local en `lib/data/remote/api/api_config.dart`:

```dart
static const String _urlDefinida = String.fromEnvironment(
  'NODE_URL',
  defaultValue: 'http://192.168.100.106:3000/',
);
static String get nodeBaseUrl => kIsWeb ? 'http://localhost:3000/' : _urlDefinida;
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

### 8.4 Configurar la URL del servidor

La URL es inyectable con `--dart-define=NODE_URL=...` (ver sección 16.4). Para desarrollo local basta el `defaultValue` de `api_config.dart` con tu IP.

Timeouts holgados para redes Wi-Fi lentas (evitan el banner "Sin conexión" falso):

```dart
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
flutter test                     # Ejecuta pruebas unitarias, widget e integración
flutter test integration_test/   # Ejecuta pruebas E2E en dispositivo
flutter build apk                # Compila APK release
flutter build appbundle          # Compila AAB para Play Store
```

### 8.8 Reglas de Firestore (obligatorias para edición y roles)

Firebase Console → **Firestore Database → Reglas** → pega y publica. Estas mismas reglas viven en `firestore-tests/firestore.rules` y se validan automáticamente con el emulador (sección 15):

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

### 8.9 Ejecutar en navegador (Flutter Web)

```bash
flutter create --platforms=web .   # solo la primera vez (crea web/)
flutter run -d chrome
```

Ajustes ya aplicados para Web:

| Punto                             | Estado                                                                                        |
| --------------------------------- | --------------------------------------------------------------------------------------------- |
| CORS en `server.js`               | ✅ Origen dinámico + preflight `OPTIONS` + credenciales                                       |
| `firebase_options.dart`           | ✅ Constante `web` + `currentPlatform` con `kIsWeb`                                           |
| FCM en Web                        | ✅ Omitido con `if (kIsWeb) return;` en `fcm_service.dart`                                    |
| `dart:io` removido                | ✅ Cloudinary usa `XFile` + `MultipartFile.fromBytes`; previews con `Image.memory(Uint8List)` |
| Geolocalización, flutter_map, PDF | ✅ Compatibles con Web (permisos del navegador / tiles HTTP / impresión nativa)               |

⚠️ En Web, `nodeBaseUrl` apunta a `http://localhost:3000/` (servidor en la misma PC).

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
├── rejuega_flutter/              # APP FLUTTER — congelada en v1.0-dev
│   ├── lib/
│   │   ├── app.dart              # MaterialApp + ProviderScope
│   │   ├── main.dart             # Punto de entrada
│   │   ├── firebase_options.dart # Configuración FlutterFire (android + web)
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
│   │   │   ├── report_pdf_service.dart   # normaliza Unicode con _safe()
│   │   │   └── report_service.dart
│   │   │
│   │   ├── view/                 # UI (screens, widgets, layouts, router, theme)
│   │   │   ├── layouts/shell_layout.dart
│   │   │   ├── router/app_router.dart
│   │   │   ├── theme/
│   │   │   │   ├── app_colors.dart
│   │   │   │   └── app_theme.dart
│   │   │   ├── widgets/app_drawer.dart   # menú segmentado por rol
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
│   │       ├── auth_providers.dart     # AuthRefreshNotifier con guarda _disposed
│   │       ├── campaign_providers.dart
│   │       └── data_providers.dart
│   │
│   ├── test/
│   │   ├── unit/                 # 🔵 T1: ReportService, parse_utils, date_utils, modelos, logger
│   │   ├── widget/               # 🟣 T2: KpiCard, BarRow, AppDrawer por rol
│   │   └── integration/          # 🟠 T3: NodeApi y repositorios contra Node real
│   ├── integration_test/         # 🔴 T4: E2E login + navegación por drawer (celular)
│   └── pubspec.yaml
│
├── firestore-tests/              # 🟤 T6: pruebas de reglas con emulador local
│   ├── firebase.json             # Configuración del emulador (puerto 8080)
│   ├── firestore.rules           # Copia exacta de las reglas publicadas
│   ├── rules.test.mjs            # 12 casos con @firebase/rules-unit-testing
│   └── package.json
│
├── docs/pruebas/                 # Evidencias de QA
│   ├── cierre_t1_t3.log
│   ├── cierre_t4_e2e.log
│   ├── cierre_t6_reglas.log
│   ├── ACTA_CIERRE_V1.0-DEV.md
│   └── t6/                       # Capturas del emulador
│
└── server/                       # SERVIDOR NODE.JS (compartido por ambas apps)
    ├── database/rejuega_schema.sql   # Esquema MySQL + datos semilla
    ├── scripts/
    │   ├── seed-to-firebase.js       # MySQL → Firestore (backup inicial)
    │   └── sync-from-firebase.js     # Firestore → MySQL (reconciliación)
    ├── src/
    │   ├── models/                   # Consultas SQL (incluye DELETE de puntos/eventos/notifs)
    │   ├── controllers/              # Lógica de negocio y códigos HTTP
    │   └── routes/                   # Endpoints REST
    ├── server.js                     # Entrada + CORS dinámico + auto-reconciliación
    ├── db.js                         # Pool MySQL + Firestore (firebase-admin)
    ├── firebase-service-account.json # ⚠️ IGNORADO: pedir por zip
    ├── .env.example                  # Plantilla de variables (sí se sube)
    └── .env                          # ⚠️ IGNORADO: tus variables locales
```

---

## 10. Endpoints disponibles

Base: `http://localhost:3000` (o tu IP local / URL pública de despliegue).

| Método | Endpoint                                    | Descripción                                     |
| ------ | ------------------------------------------- | ----------------------------------------------- |
| GET    | `/api/materiales`                           | Lista materiales (huella ecológica)             |
| GET    | `/api/materiales/:id`                       | Material por ID (404 si no existe)              |
| POST   | `/api/materiales`                           | Crear material (400 si faltan campos)           |
| GET    | `/api/campaigns`                            | Lista campañas (`?estado=Activa`)               |
| GET    | `/api/campaigns/:id`                        | Campaña por ID                                  |
| POST   | `/api/campaigns`                            | Crear campaña                                   |
| PUT    | `/api/campaigns/:id`                        | Editar campaña                                  |
| PUT    | `/api/campaigns/:id/estado`                 | Cerrar/activar campaña                          |
| DELETE | `/api/campaigns/:id`                        | Eliminar campaña (cascada)                      |
| GET    | `/api/donations`                            | Lista donaciones (`?user_id=`, `?campaign_id=`) |
| GET    | `/api/donations/:id`                        | Donación por ID + historial                     |
| POST   | `/api/donations`                            | Registrar donación                              |
| PUT    | `/api/donations/:id`                        | Editar donación (solo estado Pendiente)         |
| PUT    | `/api/donations/:id/estado`                 | Avanzar/rechazar estado (trazabilidad)          |
| DELETE | `/api/donations/:id`                        | Eliminar donación (solo Pendiente)              |
| GET    | `/api/users`                                | Lista usuarios                                  |
| GET    | `/api/users/:uid`                           | Usuario por UID                                 |
| POST   | `/api/users/sync`                           | Sincronizar usuario desde Firebase Auth         |
| PUT    | `/api/users/:uid`                           | Actualizar perfil (incluye `fcm_token`)         |
| PUT    | `/api/users/:uid/rol`                       | Cambiar rol (**solo Administrador**, 403 si no) |
| GET    | `/api/delivery-points`                      | Puntos fijos de recojo                          |
| POST   | `/api/delivery-points`                      | Crear punto fijo                                |
| PUT    | `/api/delivery-points/:id`                  | Editar punto fijo                               |
| DELETE | `/api/delivery-points/:id`                  | Eliminar punto fijo                             |
| GET    | `/api/pickup-events`                        | Eventos de recojo (`?campaign_id=`)             |
| POST   | `/api/pickup-events`                        | Crear evento                                    |
| PUT    | `/api/pickup-events/:id`                    | Editar evento                                   |
| DELETE | `/api/pickup-events/:id`                    | Eliminar evento                                 |
| GET    | `/api/campaign-gallery/campaign/:id`        | Evidencias de una campaña                       |
| POST   | `/api/campaign-gallery`                     | Subir evidencia                                 |
| DELETE | `/api/campaign-gallery/:id`                 | Eliminar evidencia                              |
| GET    | `/api/notifications/user/:uid`              | Notificaciones de un usuario                    |
| GET    | `/api/notifications/user/:uid/unread-count` | Conteo de no leídas                             |
| POST   | `/api/notifications`                        | Crear notificación                              |
| PUT    | `/api/notifications/:id/read`               | Marcar una como leída                           |
| PUT    | `/api/notifications/user/:uid/read-all`     | Marcar todas como leídas                        |
| DELETE | `/api/notifications/:id`                    | Eliminar notificación                           |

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
- **Escritura:** Node (MySQL) + copia best-effort en Firestore (con logs visibles de OK/FAIL y `SetOptions(merge: true)`).
- **Auto-reconciliación:** al arrancar el servidor, todo lo que exista solo en Firestore se integra a MySQL (`INSERT IGNORE`, sin duplicar).
- **Autenticación:** Firebase Auth (login, registro, cambio de contraseña por correo).
- **Imágenes:** Cloudinary (la app sube y guarda la URL; sin `dart:io`, compatible Web).
- **Notificaciones push:** Firebase Cloud Messaging (token guardado en MySQL vía `PUT /api/users/:uid`; omitido en Web).
- **Mapas:** osmdroid / OpenStreetMap (Kotlin) — `flutter_map` / OpenStreetMap (Flutter). Sin API key.
- **Geocoding:** Nominatim (OpenStreetMap) para búsqueda de direcciones al crear puntos/eventos.
- **Reportes:** generación de PDF en el propio dispositivo (`pdf` + `printing`), sin servicios externos; caracteres Unicode normalizados con `_safe()`.
- **Offline:** con el servidor caído, la app sigue leyendo desde Firestore y muestra el banner "Sin conexión con el servidor".

---

## 12. Sistema de roles

| Capacidad                                                                   | Donante | Gestor | Administrador |
| --------------------------------------------------------------------------- | :-----: | :----: | :-----------: |
| Ver campañas y donar juguetes                                               |   ✅    |   ✅   |      ✅       |
| Mis donaciones, huella, impacto, mapa (menú donante)                        |   ✅    |   ❌   |      ❌       |
| Panel de gestión (campañas, donaciones, puntos, eventos, galería, reportes) |   ❌    |   ✅   |      ✅       |
| Ver lista de usuarios                                                       |   ❌    |   ✅   |      ✅       |
| Cambiar rol de un usuario                                                   |   ❌    |   ❌   |      ✅       |
| Reporte "Usuarios y Roles" (R8)                                             |   ❌    |   ❌   |      ✅       |
| Pruebas del Servidor (menú)                                                 |   ❌    |   ✅   |      ✅       |

**Segmentación de UI (versión Flutter):**

- El drawer y el toolbar cambian según el rol en vivo (StreamProvider sobre Firestore).
- Toolbar: la hojita (Huella Ecológica) solo aparece para Donante; la campana y logout para todos.
- Donante: NO ve "Pruebas del Servidor" ni la sección GESTIÓN.
- Gestor/Admin: NO ven las opciones de donante (Mis Donaciones, Mapa, Huella, Impacto).

**Reglas del cambio de rol:**

- Solo un Administrador puede cambiar roles (el servidor valida y responde 403 si no).
- El cambio solo funciona con el servidor encendido (actualiza MySQL y Firestore a la vez).
- Un Admin no puede quitarse el rol a sí mismo (protección contra quedar sin admins).
- Con el servidor caído, la app muestra: _"Servidor no disponible. No puedes cambiar roles…"_

---

## 13. Scripts de sincronización y respaldo

| Comando                      | Dirección         | Cuándo usarlo                                             |
| ---------------------------- | ----------------- | --------------------------------------------------------- |
| (automático al arrancar)     | Firestore → MySQL | Siempre: el servidor se auto-reconcilia al iniciar        |
| `npm run sync:from-firebase` | Firestore → MySQL | Manual, tras una caída larga o para forzar reconciliación |
| `npm run seed:to-firebase`   | MySQL → Firestore | Una vez, para sembrar el backup inicial desde MySQL       |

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

| #   | Tipo              | Qué valida                                      | Herramienta                                     | Automatizable |
| --- | ----------------- | ----------------------------------------------- | ----------------------------------------------- | :-----------: |
| T1  | 🔵 Unitaria       | Lógica pura aislada (sin red, sin UI)           | `flutter_test` + `mocktail`                     |      ✅       |
| T2  | 🟣 Widget         | UI de un componente aislado                     | `flutter_test` + `WidgetTester`                 |      ✅       |
| T3  | 🟠 Integración    | Conexión entre capas (repo/NodeApi ↔ Node real) | `flutter_test` + servidor real                  |    ⚠️ Semi    |
| T4  | 🔴 E2E            | Flujos completos de usuario en app real         | `integration_test`                              |      ✅       |
| T5  | 🟢 Regresión      | Lo que ya funcionaba sigue funcionando          | Re-ejecutar T1–T4                               |    ⚠️ Semi    |
| T6  | 🟤 Seguridad      | Reglas de Firestore por rol                     | Emulador local + `@firebase/rules-unit-testing` |      ✅       |
| T7  | ⚪ Rendimiento    | Tiempos de carga, memoria                       | DevTools                                        |    ⚠️ Semi    |
| T8  | 📱 Compatibilidad | Funciona en distintos dispositivos              | Manual                                          |   ❌ Manual   |

### Estructura de carpetas de pruebas

```text
rejuega_flutter/
├── test/
│   ├── unit/                 # 🔵 T1
│   ├── widget/               # 🟣 T2
│   └── integration/          # 🟠 T3 (requiere Node corriendo)
└── integration_test/         # 🔴 T4 (requiere celular/emulador)

firestore-tests/              # 🟤 T6 (emulador local, sin facturación)
├── firebase.json
├── firestore.rules
└── rules.test.mjs
```

### Comandos para ejecutar pruebas

```bash
flutter test test/unit/           # T1 Unitarias
flutter test test/widget/         # T2 Widget
flutter test test/integration/    # T3 Integración (con Node corriendo)
flutter test integration_test/    # T4 E2E en dispositivo
flutter test                      # T1+T2+T3 juntas

cd firestore-tests
npx firebase emulators:exec --only firestore --project rejuega-test-local "node --test rules.test.mjs"   # T6
```

---

## 15. ✅ Resultados de pruebas y cierre v1.0-dev

Al congelar el desarrollo (tag `v1.0-dev` en `flutter-migration`), el estado de QA es:

| Suite                                  | Comando                          | Pruebas | Resultado           | Evidencia                              |
| -------------------------------------- | -------------------------------- | ------- | ------------------- | -------------------------------------- |
| T1+T2+T3 (unit / widget / integración) | `flutter test`                   | ~60     | ✅ All tests passed | `docs/pruebas/cierre_t1_t3.log`        |
| T4 E2E (login + drawer por rol)        | `flutter test integration_test/` | 4       | ✅ All tests passed | `docs/pruebas/cierre_t4_e2e.log`       |
| T6 Reglas Firestore (emulador)         | `emulators:exec` + `node --test` | 12      | ✅ pass 12 / fail 0 | `docs/pruebas/cierre_t6_reglas.log`    |
| **Total cerrado**                      |                                  | **~76** | **✅ Verde**        | `docs/pruebas/ACTA_CIERRE_V1.0-DEV.md` |

### Casos T6 validados (reglas por rol)

| #   | Caso                                | Esperado     |
| --- | ----------------------------------- | ------------ |
| 1   | Donante lee su propio perfil        | ✅ Permitido |
| 2   | Donante lee perfil ajeno            | ❌ Denegado  |
| 3   | Admin lee cualquier perfil          | ✅ Permitido |
| 4   | Donante crea campaña                | ❌ Denegado  |
| 5   | Gestor crea campaña                 | ✅ Permitido |
| 6   | Admin crea campaña                  | ✅ Permitido |
| 7   | Donante edita su donación Pendiente | ✅ Permitido |
| 8   | Donante edita donación Aprobada     | ❌ Denegado  |
| 9   | Gestor cambia rol                   | ❌ Denegado  |
| 10  | Admin cambia rol                    | ✅ Permitido |
| 11  | Sin sesión: cualquier acceso        | ❌ Denegado  |
| 12  | Donante marca su notificación leída | ✅ Permitido |

### Fuera de alcance (trabajo futuro declarado)

- **T5** regresión formalizada como script/CI (se re-ejecutan T1–T4 manualmente antes de cada tag).
- **T7** métricas de rendimiento con DevTools.
- **T8** matriz de compatibilidad multi-dispositivo.
- Paridad de reportes en la app Kotlin y CI/CD con GitHub Actions.

### Limitaciones conocidas

- FCM no disponible en Flutter Web (omitido con `kIsWeb`).
- Contraseñas de E2E en texto plano (entorno académico; se migrarán a `--dart-define` en release).
- El simulador de reglas de Firebase Console requiere facturación; por eso T6 se valida con **emulador local**, que es equivalente y gratuito.

---

## 16. 🚀 Release y despliegue (plan F0–F6)

Rama de trabajo: `release/v1.0` (creada desde el tag `v1.0-dev`). En esta rama **no se agrega funcionalidad nueva**, solo configuración de release.

| Fase | Nombre               | Qué se hace                                                                                     | Entregable                    | Estado       |
| ---- | -------------------- | ----------------------------------------------------------------------------------------------- | ----------------------------- | ------------ |
| F0   | 🧊 Congelamiento     | Verificación verde T1–T6, limpieza, acta, tag `v1.0-dev`                                        | Tag + logs en `docs/pruebas/` | 🟡 En curso  |
| F1   | 🌿 Rama de release   | `git checkout -b release/v1.0 v1.0-dev`                                                         | Rama creada                   | ⏳ Pendiente |
| F2   | 🎨 Identidad         | Ícono propio (`flutter_launcher_icons`) + label "ReJuega"                                       | Ícono en launcher             | ⏳ Pendiente |
| F3   | ☁️ Servidor en línea | Node en **Render** + MySQL compatible en **TiDB Cloud Serverless** + keep-awake con UptimeRobot | URL pública HTTPS             | ⏳ Pendiente |
| F4   | 📱 APK release       | `flutter build apk --split-per-abi --dart-define=NODE_URL=<url>`                                | APK instalable                | ⏳ Pendiente |
| F5   | 📶 Verificación 4G   | Smoke test de 8 puntos sin Wi-Fi                                                                | Checklist en verde            | ⏳ Pendiente |
| F6   | 📄 Cierre documental | README + informe final + tag `v1.0.0`                                                           | Entregable final              | ⏳ Pendiente |

### 16.1 Ícono y nombre (F2)

```bash
flutter pub add --dev flutter_launcher_icons
# colocar PNG 1024x1024 en assets/icon/icono_rejuega.png
dart run flutter_launcher_icons
```

Config en `pubspec.yaml`:

```yaml
flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/icon/icono_rejuega.png"
  min_sdk_android: 21
  adaptive_icon_background: "#388E3C"
  adaptive_icon_foreground: "assets/icon/icono_rejuega.png"
```

Y en `android/app/src/main/AndroidManifest.xml`: `android:label="ReJuega"`.

### 16.2 Despliegue gratuito del servidor (F3)

| Componente    | Servicio                                     | Plan                             | Rol                         |
| ------------- | -------------------------------------------- | -------------------------------- | --------------------------- |
| API Node      | **Render.com** (Web Service, root `server/`) | Gratis                           | Corre `npm start` con HTTPS |
| Base de datos | **TiDB Cloud Serverless**                    | Gratis (5 GB, protocolo MySQL 8) | Reemplaza MySQL local       |
| Keep-awake    | **UptimeRobot** (ping cada 5 min)            | Gratis                           | Evita cold-start de Render  |

Variables de entorno en Render: `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `PORT`, `ALLOWED_ORIGINS=*`. El esquema se crea ejecutando `rejuega_schema.sql` contra TiDB desde Workbench; la auto-reconciliación semea el resto al primer arranque.

**Plan B** (contingencia el día de la sustentación): túnel desde tu PC con `cloudflared tunnel --url http://localhost:3000` (HTTPS sin registro) o `ngrok http 3000` (con header `ngrok-skip-browser-warning` en `http_client.dart`).

### 16.3 URL inyectable y builds (F4)

```bash
# APK para red local (default del código)
flutter build apk --split-per-abi

# APK para cualquier red (4G, otra Wi-Fi)
flutter build apk --split-per-abi --dart-define=NODE_URL=https://TU-SERVICIO.onrender.com/
```

Salidas: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (celulares modernos) y variantes.

### 16.4 Checklist de verificación F5 (con 4G, Wi-Fi apagado)

1. Ícono y nombre "ReJuega" en launcher. 2. Login entra. 3. Home carga campañas. 4. Donar con foto. 5. Aprobar como Admin. 6. Reporte PDF. 7. Push llega. 8. Mapa carga tiles.

---

## 17. 🐞 Solución de problemas

| Síntoma                                                                             | Causa probable                                       | Solución                                                                          |
| ----------------------------------------------------------------------------------- | ---------------------------------------------------- | --------------------------------------------------------------------------------- |
| `jlink.exe does not exist` al compilar                                              | Gradle usa el JRE de VS Code                         | Sección 7.2 (JVM 21/17)                                                           |
| Pruebas del servidor salen OFF                                                      | Servidor apagado o URL mal                           | `npm run dev` y revisar `ApiConfig.kt` / `api_config.dart`                        |
| OFF solo en emulador                                                                | URL con `localhost`                                  | Usar `http://10.0.2.2:3000/`                                                      |
| OFF solo en celular                                                                 | Firewall, IP cambió o distinta Wi-Fi                 | Sección 6 + `ipconfig`                                                            |
| Banner "Sin conexión" solo al abrir (Flutter)                                       | Primer fetch con red inestable                       | Reintento automático; si persiste, subir timeouts (8.4)                           |
| `EADDRINUSE: port 3000`                                                             | Puerto ocupado                                       | Cierra la otra instancia o cambia `PORT`                                          |
| `Cannot read properties of undefined (reading 'cert')`                              | Falta `firebase-admin` o la clave de servicio        | `npm install firebase-admin` + colocar `firebase-service-account.json`            |
| Push bloqueado por GitHub (GH013, secret)                                           | Se commiteó la clave de servicio                     | Sacarla del historial (rebase) y rotar la clave                                   |
| Fecha "31/12/1969" en la app                                                        | `fecha_registro` nula o sin normalizar               | Reiniciar el servidor (normalización `aMillis`); verificar MySQL                  |
| El rol vuelve a Donante al re-loguear                                               | Cambio de rol hecho con server caído                 | Cambiar roles solo con server ON                                                  |
| `Cleartext HTTP not permitted` (Kotlin)                                             | Falta permiso en Manifest                            | Sección 7.5                                                                       |
| No carga el mapa (Kotlin / Flutter)                                                 | Sin User-Agent                                       | `Configuration` en `ReJuegaApp.kt` / `userAgentPackageName` en `TileLayer`        |
| PDF muestra recuadros con X (CO₂, flechas)                                          | Helvetica no soporta subíndices/flechas Unicode      | `report_pdf_service.dart` normaliza con `_safe()`                                 |
| `Bind parameters must not contain undefined`                                        | Campos vacíos al crear puntos/eventos                | Strings vacíos → `null` en `punto_recojo_repository.dart`                         |
| `Illegal percent encoding in URI` al donar                                          | Título con ñ/espacios en la ruta                     | El título viaja por `extra`, no por la URI                                        |
| `permission-denied` en Firestore                                                    | Reglas desactualizadas                               | Publicar las reglas de la sección 8.8                                             |
| Botón retroceso cierra la app                                                       | Navegación con `go()` en lugar de `push()`           | Drawer y pantallas usan `context.push()`                                          |
| HTTP 500 al crear puntos/eventos/galería en tests                                   | FK de MySQL: `campaign_id`/`uid` inexistentes        | Tests obtienen IDs reales en `setUp()` (ciclo CRUD aislado)                       |
| HTTP 400 en `DELETE /api/donations/:id` en tests                                    | Solo se elimina en estado Pendiente                  | Cambiar nombre con `PUT` antes del DELETE, no el estado                           |
| HTTP 400 falso en tests de integración (`TestWidgetsFlutterBinding` intercepta Dio) | El test runner bloquea HttpClient de Dio             | Tests T3 usan `NodeApi` (http puro) directamente                                  |
| `[core/no-app] No Firebase App created` en tests                                    | Repositorios instancian `FirebaseFirestore.instance` | Tests T3 van por NodeApi; las reglas se prueban con emulador (`firestore-tests/`) |
| `withSecurityContextDisabled is not a function`                                     | Nombre de API incorrecto                             | El método correcto es `withSecurityRulesDisabled`                                 |
| `A request for permissions is already running` (FCM) en E2E                         | `requestPermission` duplicado entre tests            | Flag `_isInitializing` + reintento en `fcm_service.dart`                          |
| `AuthRefreshNotifier was used after being disposed`                                 | Listener de Auth emite tras el dispose               | Flag `_disposed` + `cancel()` de suscripción en `auth_providers.dart`             |
| Drawer no encuentra textos en tests de widget                                       | El Drawer no se abre / ListView lazy                 | `ScaffoldState.openDrawer()` + `scrollUntilVisible`                               |
| `parseInt`/`parseDouble` "fallan" esperando null                                    | Contrato real devuelve 0                             | Tests ajustados al contrato (0 / 0.0)                                             |
| 34 000+ archivos unversioned al commitear                                           | `node_modules/` de `firestore-tests/`                | `.gitignore` global: `node_modules/` y `firestore-tests/*.log`                    |
| Simulador de reglas pide facturación                                                | Proyecto Firebase sin plan Blaze                     | Usar emulador local: `firestore-tests/` (sección 15)                              |

---

## 18. Buenas prácticas Git

**Nunca subas:** `.env`, `firebase-service-account.json`, `node_modules`, `google-services.json`, contraseñas, claves privadas.

**Archivos esenciales ignorados:** se comparten por .zip privado (sección 3), jamás por Git.

**Ramas:** desarrollo en `flutter-migration` (congelada); release en `release/v1.0`; features en `feature/nombre-corto` con pull request.

**Tags:** `v1.0-dev` (cierre de desarrollo) y `v1.0.0` (entregable final de release).

**Commits convencionales:** `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.

**Antes de hacer push:**

1. `npm run dev` y prueba 1 endpoint.
2. Build de Android Studio sin errores (Kotlin) o `flutter analyze` sin errores (Flutter).
3. `git status` para confirmar que no vas a subir ignorados esenciales.

---

## 19. Comandos útiles

```bash
# Servidor
cd server
npm install                 # primera vez
npm run dev                 # desarrollo con auto-reinicio y auto-reconciliación
npm start                   # producción (usado en Render)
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
flutter test                       # T1+T2+T3
flutter test integration_test/     # T4 E2E (celular conectado)
flutter run -d chrome              # Web
flutter build apk --split-per-abi --dart-define=NODE_URL=<URL>
flutter build appbundle

# Pruebas de reglas (T6)
cd firestore-tests
npx firebase emulators:exec --only firestore --project rejuega-test-local "node --test rules.test.mjs"

# Ícono
dart run flutter_launcher_icons

# Red / túneles
ipconfig
New-NetFirewallRule -DisplayName "Node.js ReJuega API" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
cloudflared tunnel --url http://localhost:3000     # plan B de despliegue
```

---

## 20. Datos semilla incluidos

El script `rejuega_schema.sql` carga la semilla base:

| Tabla            | Registros base | Detalle                                   |
| ---------------- | -------------- | ----------------------------------------- |
| users            | 8              | 2 administradores + 1 gestor + 5 donantes |
| materials        | 7              | Con imágenes y kg de CO₂                  |
| campaigns        | 5              | 4 activas + 1 cerrada                     |
| donations        | 10             | En todos los estados de trazabilidad      |
| donation_history | 24             | Trazabilidad completa                     |
| delivery_points  | 3              | Puntos fijos en Trujillo                  |
| pickup_events    | 3              | Eventos ligados a campañas                |
| campaign_gallery | 5              | Evidencias fotográficas                   |
| notifications    | 5              | Leídas y no leídas                        |

💡 Tras el primer arranque del servidor, la auto-reconciliación agrega desde Firestore los datos de prueba del equipo (campañas, donaciones, puntos y usuarios adicionales creados en sesiones reales), por lo que los conteos finales serán mayores. Ambos conjuntos conviven sin duplicarse.

### Cuentas de prueba

| Rol           | Correo                  | Contraseña         |
| ------------- | ----------------------- | ------------------ |
| Administrador | `admin@rejuega.app`     | (canal del equipo) |
| Gestor        | `ana.torres@correo.com` | (canal del equipo) |
| Donante       | `donante@rejuega.app`   | (canal del equipo) |

🔑 Por seguridad, las contraseñas no se publican en este README. También puedes registrar una cuenta nueva desde la pantalla de Login (nace como Donante; un Admin puede promoverla).

---

## 21. 🤝 Responsables y contacto

| Área                  | Responsable | Contacto |
| --------------------- | ----------- | -------- |
| Backend Node/MySQL    | (nombre)    | (correo) |
| App Android (Kotlin)  | (nombre)    | (correo) |
| App Android (Flutter) | (nombre)    | (correo) |
| Firebase / Cloudinary | (nombre)    | (correo) |
| Documentación         | (nombre)    | (correo) |

Última actualización del documento: diciembre 2026 — Proyecto ReJuega, curso de Aplicaciones Móviles. Desarrollo Flutter congelado en `v1.0-dev`; release y despliegue en `release/v1.0`.
