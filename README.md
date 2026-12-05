# 🧸 ReJuega — Plataforma de Donación y Trazabilidad de Juguetes

**ReJuega** es una plataforma móvil para la gestión trazable de donaciones de juguetes usados, conectando donantes con beneficiarios a través de campañas organizadas, puntos de recojo físicos y eventos de recolección. El sistema garantiza la trazabilidad completa de cada donación mediante 5 estados verificables, cálculo de impacto ambiental (CO₂ ahorrado) y generación de reportes ejecutivos.

## 📋 Tabla de Contenidos

1. [Características principales](#-características-principales)
2. [Arquitectura](#-arquitectura)
3. [Tecnologías](#-tecnologías)
4. [Estructura del proyecto](#-estructura-del-proyecto)
5. [Configuración inicial](#-configuración-inicial)
6. [Desarrollo local](#-desarrollo-local)
7. [Sistema de roles](#-sistema-de-roles)
8. [Endpoints de la API](#-endpoints-de-la-api)
9. [Sincronización y respaldo](#-sincronización-y-respaldo)
10. [Reglas de seguridad Firestore](#-reglas-de-seguridad-firestore)
11. [Plan de pruebas](#-plan-de-pruebas)
12. [Cierre de desarrollo v1.0-dev](#-cierre-de-desarrollo-v10-dev)
13. [Despliegue en la nube](#-despliegue-en-la-nube)
14. [Demostración Local ↔ Nube](#-demostración-local--nube)
15. [Limitaciones conocidas](#-limitaciones-conocidas)
16. [Roadmap futuro](#-roadmap-futuro)
17. [Contribución](#-contribución)
18. [Licencia](#-licencia)
19. [Contacto](#-contacto)

---

## ✨ Características principales

### Para donantes
- Registro de donaciones con foto (Cloudinary)
- Trazabilidad en 5 estados: `Pendiente → Recibido → Clasificado → En reparación → Entregado`
- Cálculo automático de huella ecológica (kg CO₂ ahorrados)
- Mapa interactivo de puntos de recojo (flutter_map + OpenStreetMap)
- Centro de notificaciones push (FCM)
- Historial personal de donaciones

### Para gestores y administradores
- Gestión de campañas (CRUD completo)
- Revisión y avance de trazabilidad de donaciones
- Administración de puntos de recojo fijos y eventos
- Galería de evidencias fotográficas por campaña
- Cambio de roles de usuarios (solo admin)
- 7 reportes ejecutivos con exportación PDF

### Para el equipo técnico
- Backend dual: Node.js + MySQL (fuente primaria) + Firebase Firestore (respaldo offline)
- Auto-reconciliación automática al arrancar el servidor
- Sincronización manual bidireccional (scripts de seed/sync)
- API REST completa con 40+ endpoints
- Sistema de roles con 3 niveles de permisos

---

## 🏗️ Arquitectura

```
┌─────────────────────────────────────────────────────────────┐
│                     USUARIOS FINALES                        │
│              (APK instalado en dispositivos)                │
└────────────────────────┬────────────────────────────────────┘
                         │
                         │ HTTPS (Render) / HTTP (local)
                         │
┌────────────────────────▼────────────────────────────────────┐
│                    FLUTTER (App Android)                    │
│                                                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   Pantallas  │  │  Providers   │  │ Repositories │     │
│  │   (UI/UX)    │◄─┤  (Riverpod)  │◄─┤  (Data)      │     │
│  └──────────────┘  └──────────────┘  └──────┬───────┘     │
│                                              │              │
│         ┌────────────────────────────────────┼────────┐    │
│         │                                    │        │    │
│  ┌──────▼───────┐                    ┌───────▼──────┐ │    │
│  │   NodeApi    │                    │  Firebase    │ │    │
│  │  (http/Dio)  │                    │   (directo)  │ │    │
│  └──────┬───────┘                    └───────┬──────┘ │    │
│         │                                    │        │    │
└─────────┼────────────────────────────────────┼────────┘    │
          │                                    │              │
          │ HTTPS                              │ HTTPS        │
          │                                    │              │
┌─────────▼────────────────────────────────────▼──────────────┐
│                    INFRAESTRUCTURA NUBE                      │
│                                                              │
│  ┌─────────────────┐         ┌──────────────────────┐      │
│  │   Render.com    │         │   TiDB Cloud         │      │
│  │   (Node.js API) │◄───────►│   Serverless         │      │
│  │   HTTPS         │  MySQL  │   (MySQL compatible) │      │
│  └────────┬────────┘  4000   └──────────────────────┘      │
│           │                                                │
│           │ firebase-admin (SSL)                           │
│           │                                                │
│  ┌────────▼──────────────────────────────────────────┐    │
│  │         Firebase (Google Cloud)                   │    │
│  │                                                   │    │
│  │  ┌──────────────┐  ┌────────────┐  ┌──────────┐ │    │
│  │  │   Auth       │  │ Firestore  │  │   FCM    │ │    │
│  │  │ (autenticar) │  │ (respaldo) │  │ (push)   │ │    │
│  │  └──────────────┘  └────────────┘  └──────────┘ │    │
│  └───────────────────────────────────────────────────┘    │
│                                                            │
│  ┌──────────────────────────────────────────────────────┐ │
│  │         Servicios externos                           │ │
│  │  • Cloudinary (imágenes)                             │ │
│  │  • Nominatim / OpenStreetMap (geocodificación)       │ │
│  │  • UptimeRobot (monitoreo keep-awake)                │ │
│  └──────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────┘
```

### Flujo de datos

**Lectura:**
1. App consulta Node API → MySQL (TiDB)
2. Si falla → lee de Firestore (respaldo)
3. Si ambos fallan → muestra banner "Sin conexión"

**Escritura:**
1. App escribe en Node API → MySQL (TiDB) + copia best-effort a Firestore
2. Logs visibles: `✅ OK` / `❌ FAIL` con detalles

**Auto-reconciliación:**
- Al arrancar el servidor Node, ejecuta `INSERT IGNORE` de Firestore → MySQL
- Solo agrega registros nuevos, nunca duplica
- Idempotente: puede ejecutarse múltiples veces sin efectos secundarios

---

## 🛠️ Tecnologías

### Frontend (Flutter)
- **Framework:** Flutter 3.x + Dart 3.x
- **Estado:** Riverpod 2.x (providers reactivos)
- **Navegación:** go_router (URLs declarativas + guards)
- **HTTP:** Dio + http (cliente con timeouts configurables)
- **Firebase:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`
- **Mapas:** `flutter_map` + `latlng` (OpenStreetMap, sin API key)
- **Imágenes:** `image_picker`, `cached_network_image`
- **PDF:** `pdf` + `printing` (generación nativa, sin backend)
- **Geolocalización:** `geolocator` + `geocoding`

### Backend (Node.js)
- **Runtime:** Node.js v18+ (probado en v24.16.0)
- **Framework:** Express 4.x
- **Base de datos:** MySQL 8.0 (local) / TiDB Cloud Serverless (nube)
- **Driver:** `mysql2/promise` (con soporte SSL)
- **Firebase Admin:** `firebase-admin` (Firestore + Auth)
- **CORS:** `cors` (origen dinámico + preflight OPTIONS)
- **Variables:** `dotenv` (gestión de entorno)
- **Desarrollo:** `nodemon` (auto-reload)

### Infraestructura
- **API:** Render.com (plan gratuito, HTTPS automático)
- **Base de datos:** TiDB Cloud Serverless (5 GB gratis, protocolo MySQL 8)
- **Monitoreo:** UptimeRobot (ping cada 5 min, evita cold-start)
- **Imágenes:** Cloudinary (almacenamiento + CDN)
- **Mapas:** OpenStreetMap + Nominatim (sin API key)
- **Notificaciones:** Firebase Cloud Messaging (FCM)

### Pruebas
- **Framework:** `flutter_test` + `integration_test`
- **Mocking:** `mocktail`
- **Reglas Firestore:** `@firebase/rules-unit-testing` + emulador local
- **Cobertura:** T1 (unit) + T2 (widget) + T3 (integración) + T4 (E2E) + T6 (seguridad)

---

## 📁 Estructura del proyecto

```
ReJuega/
├── app/                          # App Android (Kotlin + Compose) — versión estable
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
├── rejuega_flutter/              # App Flutter — congelada en v1.0-dev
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
├── docs/
│   ├── pruebas/                  # Evidencias de QA
│   │   ├── cierre_t1_t3.log
│   │   ├── cierre_t4_e2e.log
│   │   ├── cierre_t6_reglas.log
│   │   ├── ACTA_CIERRE_V1.0-DEV.md
│   │   └── t6/                   # Capturas del emulador
│   │
│   └── despliegue/               # 🚀 Evidencias de despliegue en la nube
│       ├── resumen_despliegue.md
│       ├── log_render.png        # Logs del servidor en Render
│       ├── Screenshot_*.jpg      # Capturas de instalación de APKs
│       └── APKs/                 # Binarios release
│           ├── app-release.rar   # APKs comprimidos (arm64-v8a, armeabi-v7a, x86_64)
│           └── app-release.sha1  # Checksums de integridad
│
└── server/                       # SERVIDOR NODE.JS (compartido por ambas apps)
    ├── database/rejuega_schema.sql   # Esquema MySQL + datos semilla
    ├── scripts/
    │   ├── seed-to-firebase.js       # MySQL → Firestore (backup inicial)
    │   ├── sync-from-firebase.js     # Firestore → MySQL (reconciliación)
    │   └── test-cloud-db.js          # Verificación de conexión a TiDB Cloud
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

## ⚙️ Configuración inicial

### 1. Clonar el repositorio

```bash
git clone https://github.com/JoseReyesR/ReJuega.git
cd ReJuega
```

### 2. Ramas y tags

| Ref | Propósito |
|---|---|
| `main` / `develop_server` | Desarrollo estable de Kotlin y backend |
| `flutter-migration` | Desarrollo de la versión Flutter — **congelada en tag `v1.0-dev`** |
| `DespliegueApp` | Rama de despliegue con servidor en la nube y APKs release |

### 3. Archivos ignorados esenciales (pedir por .zip)

El `.gitignore` protege secretos, por lo que algunos archivos necesarios **NO** están en el repo. Pídeselos al líder del equipo en un .zip por canal privado (nunca por Git):

| Archivo | ¿Obligatorio? | Para qué sirve |
|---|---|---|
| `server/firebase-service-account.json` | ✅ Sí, crítico | Permite al servidor escribir en Firestore (scripts de sync y cambio de roles) |
| `server/.env` | 🔶 Recomendado | Tus variables locales (contraseña de MySQL). También puedes crearlo desde `.env.example` |
| `app/google-services.json` | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Android (Kotlin) |
| `rejuega_flutter/android/app/google-services.json` | ⚠️ Solo si tu clon no lo tiene | Configuración de Firebase de la app Flutter |

**Verificar si te falta algo:**

```bash
git check-ignore -v server/firebase-service-account.json
git ls-files app/google-services.json
```

❌ **NO pidas ni compartas:** `node_modules/` (se regenera con `npm install`).

**Al recibir el zip:**
- Coloca `firebase-service-account.json` dentro de `server/`
- Coloca `.env` dentro de `server/`

### 4. Requisitos previos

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

⚠️ **Nota:** No necesitas instalar Express ni firebase-admin globalmente. Se instalan por proyecto con `npm install`.

---

## 🚀 Desarrollo local

### 1. Configurar la base de datos MySQL

#### 1.1 Asegúrate de que MySQL esté corriendo

**Windows:** abre `services.msc` y verifica que el servicio `MySQL80` esté **En ejecución**. O abre MySQL Workbench y conecta a tu instancia local.

#### 1.2 Ejecutar el script de esquema y datos semilla

El script crea la base `rejuega_db`, las 9 tablas y los datos semilla base.

**Opción A — MySQL Workbench (recomendada):**
1. Abre `server/database/rejuega_schema.sql` en Workbench.
2. Clic en el ícono de rayo (⚡ Execute).

**Opción B — Consola:**

```bash
cd server
mysql -u root -p < database/rejuega_schema.sql
```

#### 1.3 Verificar

```sql
USE rejuega_db;
SHOW TABLES;
SELECT COUNT(*) FROM users;      -- esperado base: 8
SELECT COUNT(*) FROM campaigns;  -- esperado base: 5
SELECT COUNT(*) FROM materials;  -- esperado: 7
```

💡 **Importante:** estos son los conteos base del script. Cuando arranques el servidor por primera vez, la auto-reconciliación copiará desde Firestore los datos de prueba del equipo (campañas, donaciones, usuarios extra), por lo que los conteos finales serán mayores. Es el comportamiento esperado.

🔐 Si tu usuario root tiene contraseña distinta, solo ajústala en tu `.env` local (paso 2.2). Nunca la subas a Git.

### 2. Configurar el servidor Node.js

#### 2.1 Instalar dependencias

```bash
cd server
npm install
```

Instala: `express`, `mysql2`, `cors`, `dotenv`, `uuid`, `firebase-admin` y `nodemon` (dev).

#### 2.2 Crear tu archivo `.env`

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

#### 2.3 Colocar la clave de servicio de Firebase

Copia el archivo `firebase-service-account.json` (del zip del líder) dentro de `server/`.

Sin este archivo fallarán: los scripts de sincronización y el cambio de roles desde el servidor.

#### 2.4 Iniciar el servidor

```bash
npm run dev
```

**Salida esperada:**

```text
✅ Conectado a MySQL: rejuega_db
🚀 Servidor corriendo en http://localhost:3000
🔄 Auto-reconciliación Firestore → MySQL iniciada...
✅ Auto-reconciliación completada
```

💡 La auto-reconciliación integra a MySQL todo lo que exista en Firestore y falte en MySQL (útil tras una caída del servidor). Es idempotente: puede correr muchas veces sin duplicar datos.

#### 2.5 Verificar en el navegador

- `http://localhost:3000` → JSON de estado de la API.
- `http://localhost:3000/api/materiales` → lista 7 materiales.

💡 El servidor escucha en `0.0.0.0` y el middleware `cors` acepta origen dinámico con soporte de preflight `OPTIONS`, para permitir emulador, celulares y Flutter Web.

### 3. Permitir conexiones desde un celular físico

Solo necesario si pruebas en celular físico (el emulador no lo necesita).

#### 3.1 Abrir el puerto 3000 en el Firewall de Windows

PowerShell como administrador:

```powershell
New-NetFirewallRule -DisplayName "Node.js ReJuega API" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
```

#### 3.2 Conocer la IP de tu PC

```powershell
ipconfig
```

Copia la **Dirección IPv4** (ej. `192.168.100.106`).

#### 3.3 Configurar la app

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

### 4. Ejecutar la app Kotlin (Android Studio)

#### 4.1 Abrir el proyecto

Android Studio → Open → selecciona la carpeta raíz `ReJuega`.

Espera el Gradle Sync inicial (puede tardar varios minutos).

#### 4.2 ⚠️ FIX conocido: error de `jlink.exe`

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

#### 4.3 Firebase

`app/google-services.json` debe existir (en el repo o desde el zip del líder).

Si Android Studio lo pide, acepta actualizar los servicios de Google.

#### 4.4 Cloudinary (subida de imágenes)

Las constantes deben coincidir con la cuenta del equipo:

`app/.../data/remote/DonationRepository.kt` y `app/.../data/repository/CampaignGalleryRepository.kt`:

```kotlin
private const val CLOUD_NAME = "NOMBRE_DE_CLOUD_DEL_EQUIPO"
private const val UPLOAD_PRESET = "rejuega_preset"
```

📣 Pídele al líder el `CLOUD_NAME` si ves `TU_CLOUD_NAME`.

#### 4.5 Tráfico sin cifrar (HTTP local)

Verifica que `AndroidManifest.xml` contenga:

```xml
<application
    android:usesCleartextTraffic="true"
    ... >
```

#### 4.6 Ejecutar

**Orden de encendido:**

1. MySQL corriendo (servicio activo).
2. Servidor Node: `cd server` → `npm run dev`.
3. App Android: botón Run ▶ en Android Studio.

**Prueba rápida de integración:** Menú lateral (Admin/Gestor) → Pruebas del Servidor → Ejecutar todas las pruebas. Debes ver tarjetas con códigos 200, 201, 400 y 404.

### 5. Ejecutar la app Flutter

#### 5.1 Verificar instalación de Flutter

```bash
flutter doctor
```

Debe mostrar todo en verde (Android SDK, Android Studio, dispositivos conectados).

#### 5.2 Instalar dependencias

```bash
cd rejuega_flutter
flutter pub get
```

#### 5.3 Colocar el archivo de Firebase

Asegúrate de que `rejuega_flutter/android/app/google-services.json` exista. Pídelo por zip si falta.

#### 5.4 Configurar la URL del servidor

La URL es inyectable con `--dart-define=NODE_URL=...` (ver sección 16.4). Para desarrollo local basta el `defaultValue` de `api_config.dart` con tu IP.

Timeouts holgados para redes Wi-Fi lentas (evitan el banner "Sin conexión" falso):

```dart
static const int connectTimeoutSeconds = 15;
static const int receiveTimeoutSeconds = 20;
static const int sendTimeoutSeconds = 20;
```

#### 5.5 compileSdk y desugaring (requerido)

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

#### 5.6 Ejecutar en dispositivo

```bash
flutter run
```

O desde Android Studio: abrir la carpeta `rejuega_flutter` y hacer clic en ▶.

#### 5.7 Comandos útiles de Flutter

```bash
flutter clean                    # Limpia el build
flutter pub get                  # Reinstala dependencias
flutter analyze                  # Analiza el código
flutter test                     # Ejecuta pruebas unitarias, widget e integración
flutter test integration_test/   # Ejecuta pruebas E2E en dispositivo
flutter build apk                # Compila APK release
flutter build appbundle          # Compila AAB para Play Store
```

#### 5.8 Ejecutar en navegador (Flutter Web)

```bash
flutter create --platforms=web .   # solo la primera vez (crea web/)
flutter run -d chrome
```

**Ajustes ya aplicados para Web:**

| Punto | Estado |
|---|---|
| CORS en `server.js` | ✅ Origen dinámico + preflight `OPTIONS` + credenciales |
| `firebase_options.dart` | ✅ Constante `web` + `currentPlatform` con `kIsWeb` |
| FCM en Web | ✅ Omitido con `if (kIsWeb) return;` en `fcm_service.dart` |
| `dart:io` removido | ✅ Cloudinary usa `XFile` + `MultipartFile.fromBytes`; previews con `Image.memory(Uint8List)` |
| Geolocalización, flutter_map, PDF | ✅ Compatibles con Web (permisos del navegador / tiles HTTP / impresión nativa) |

⚠️ En Web, `nodeBaseUrl` apunta a `http://localhost:3000/` (servidor en la misma PC).

---

## 👥 Sistema de roles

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

## 🌐 Endpoints de la API

Base: `http://localhost:3000` (o tu IP local / URL pública de despliegue).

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
| PUT | `/api/users/:uid/rol` | Cambiar rol (**solo Administrador**, 403 si no) |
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
| DELETE | `/api/notifications/:id` | Eliminar notificación |

---

## 🔄 Sincronización y respaldo

| Comando | Dirección | Cuándo usarlo |
|---|---|---|
| (automático al arrancar) | Firestore → MySQL | Siempre: el servidor se auto-reconcilia al iniciar |
| `npm run sync:from-firebase` | Firestore → MySQL | Manual, tras una caída larga o para forzar reconciliación |
| `npm run seed:to-firebase` | MySQL → Firestore | Una vez, para sembrar el backup inicial desde MySQL |

**Notas:**

- Todos son idempotentes (`INSERT IGNORE` / `set()` por ID): correrlos varias veces no duplica datos.
- Requieren `firebase-service-account.json` en `server/` (ver sección 3).

---

## 🔐 Reglas de seguridad Firestore

Firebase Console → **Firestore Database → Reglas** → pega y publica. Estas mismas reglas viven en `firestore-tests/firestore.rules` y se validan automáticamente con el emulador (sección 15):

```javascript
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

## 🧪 Plan de pruebas

Organizado por tipo de prueba, de más simple a más complejo (pirámide de testing).

### Pirámide de pruebas

```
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

| # | Tipo | Qué valida | Herramienta | Automatizable |
|---|---|---|---|:---:|
| T1 | 🔵 Unitaria | Lógica pura aislada (sin red, sin UI) | `flutter_test` + `mocktail` | ✅ |
| T2 | 🟣 Widget | UI de un componente aislado | `flutter_test` + `WidgetTester` | ✅ |
| T3 | 🟠 Integración | Conexión entre capas (repo/NodeApi ↔ Node real) | `flutter_test` + servidor real | ⚠️ Semi |
| T4 | 🔴 E2E | Flujos completos de usuario en app real | `integration_test` | ✅ |
| T5 | 🟢 Regresión | Lo que ya funcionaba sigue funcionando | Re-ejecutar T1–T4 | ⚠️ Semi |
| T6 | 🟤 Seguridad | Reglas de Firestore por rol | Emulador local + `@firebase/rules-unit-testing` | ✅ |
| T7 | ⚪ Rendimiento | Tiempos de carga, memoria | DevTools | ⚠️ Semi |
| T8 | 📱 Compatibilidad | Funciona en distintos dispositivos | Manual | ❌ Manual |

### Estructura de carpetas de pruebas

```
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

## ✅ Cierre de desarrollo v1.0-dev

Al congelar el desarrollo (tag `v1.0-dev` en `flutter-migration`), el estado de QA es:

| Suite | Comando | Pruebas | Resultado | Evidencia |
|---|---|---|---|---|
| T1+T2+T3 (unit / widget / integración) | `flutter test` | ~60 | ✅ All tests passed | `docs/pruebas/cierre_t1_t3.log` |
| T4 E2E (login + drawer por rol) | `flutter test integration_test/` | 4 | ✅ All tests passed | `docs/pruebas/cierre_t4_e2e.log` |
| T6 Reglas Firestore (emulador) | `emulators:exec` + `node --test` | 12 | ✅ pass 12 / fail 0 | `docs/pruebas/cierre_t6_reglas.log` |
| **Total cerrado** | | **~76** | **✅ Verde** | `docs/pruebas/ACTA_CIERRE_V1.0-DEV.md` |

### Casos T6 validados (reglas por rol)

| # | Caso | Esperado |
|---|---|---|
| 1 | Donante lee su propio perfil | ✅ Permitido |
| 2 | Donante lee perfil ajeno | ❌ Denegado |
| 3 | Admin lee cualquier perfil | ✅ Permitido |
| 4 | Donante crea campaña | ❌ Denegado |
| 5 | Gestor crea campaña | ✅ Permitido |
| 6 | Admin crea campaña | ✅ Permitido |
| 7 | Donante edita su donación Pendiente | ✅ Permitido |
| 8 | Donante edita donación Aprobada | ❌ Denegado |
| 9 | Gestor cambia rol | ❌ Denegado |
| 10 | Admin cambia rol | ✅ Permitido |
| 11 | Sin sesión: cualquier acceso | ❌ Denegado |
| 12 | Donante marca su notificación leída | ✅ Permitido |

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

## 🚀 Despliegue en la nube

**Estado: ✅ OPERATIVO** — El servidor está desplegado y funcionando en la nube con base de datos gestionada.

### 16.1 Arquitectura de despliegue

```text
┌─────────────────────────────────────────────────────────────┐
│                     USUARIOS FINALES                        │
│              (APK instalado en dispositivos)                │
└────────────────────────┬────────────────────────────────────┘
                         │
                         │ HTTPS
                         │
┌────────────────────────▼────────────────────────────────────┐
│                    FLUTTER (App Android)                    │
│         (compilada con --dart-define=NODE_URL=...)          │
└────────────────────────┬────────────────────────────────────┘
                         │
                         │ HTTPS
                         │
┌────────────────────────▼────────────────────────────────────┐
│                    INFRAESTRUCTURA NUBE                      │
│                                                              │
│  ┌─────────────────┐         ┌──────────────────────┐      │
│  │   Render.com    │         │   TiDB Cloud         │      │
│  │   (Node.js API) │◄───────►│   Serverless         │      │
│  │   HTTPS         │  MySQL  │   (MySQL compatible) │      │
│  └────────┬────────┘  4000   └──────────────────────┘      │
│           │                                                │
│           │ firebase-admin (SSL)                           │
│           │                                                │
│  ┌────────▼──────────────────────────────────────────┐    │
│  │         Firebase (Google Cloud)                   │    │
│  │                                                   │    │
│  │  ┌──────────────┐  ┌────────────┐  ┌──────────┐ │    │
│  │  │   Auth       │  │ Firestore  │  │   FCM    │ │    │
│  │  │ (autenticar) │  │ (respaldo) │  │ (push)   │ │    │
│  │  └──────────────┘  └────────────┘  └──────────┘ │    │
│  └───────────────────────────────────────────────────┘    │
│                                                            │
│  ┌──────────────────────────────────────────────────────┐ │
│  │         Servicios externos                           │ │
│  │  • Cloudinary (imágenes)                             │ │
│  │  • Nominatim / OpenStreetMap (geocodificación)       │ │
│  │  • UptimeRobot (monitoreo keep-awake)                │ │
│  └──────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────┘
```

### 16.2 Variables de entorno en Render

| Variable | Valor | Descripción |
|---|---|---|
| `DB_HOST` | `gateway01.us-east-1.prod.aws.tidbcloud.com` | Host de TiDB Cloud |
| `DB_PORT` | `4000` | Puerto de TiDB Serverless |
| `DB_USER` | `2xxxxxxx.root` | Usuario de TiDB |
| `DB_PASSWORD` | `***` | Contraseña de TiDB |
| `DB_NAME` | `rejuega_db` | Nombre de la base de datos |
| `DB_SSL` | `true` | Habilitar SSL para TiDB |
| `FIREBASE_SERVICE_ACCOUNT_B64` | `eyJ0eXBlIjoic2VydmljZV9hY2NvdW50Iiw...` | Credencial Firebase en Base64 |
| `ALLOWED_ORIGINS` | `*` | Permitir todos los orígenes (CORS) |

### 16.3 Despliegue paso a paso

#### 1. Crear cuenta en TiDB Cloud

1. Ir a https://tidbcloud.com y registrarse (plan Serverless gratuito, 5 GB).
2. Crear cluster Serverless en región `us-east-1`.
3. Copiar credenciales: host, puerto (4000), usuario, contraseña.

#### 2. Configurar base de datos en TiDB

```bash
# Desde tu PC, conectar a TiDB con SSL
mysql -h gateway01.us-east-1.prod.aws.tidbcloud.com -P 4000 -u 2xxxxxxx.root -p --ssl-mode=REQUIRED

# Ejecutar esquema
USE rejuega_db;
SOURCE server/database/rejuega_schema.sql;
```

#### 3. Generar Base64 de credencial Firebase

```powershell
# En PowerShell (Windows)
[Convert]::ToBase64String([IO.File]::ReadAllBytes("server\firebase-service-account.json")) | Set-Clipboard
```

#### 4. Crear Web Service en Render

1. Ir a https://render.com → New → Web Service.
2. Conectar repo GitHub: `JoseReyesR/ReJuega`.
3. Branch: `DespliegueApp`.
4. Root Directory: `server`.
5. Build Command: `npm install`.
6. Start Command: `npm start`.
7. Plan: **Free**.
8. Agregar variables de entorno (tabla 16.2).
9. Deploy.

#### 5. Configurar UptimeRobot (keep-awake)

1. Ir a https://uptimerobot.com → Add New Monitor.
2. Tipo: HTTP(s).
3. URL: `https://rejuega.onrender.com/api/health`.
4. Intervalo: 5 minutos.

### 16.4 Compilar APK con URL pública

```powershell
cd rejuega_flutter

# APK para cualquier red (4G, otra Wi-Fi)
flutter build apk --split-per-abi --dart-define=NODE_URL=https://rejuega.onrender.com/
```

**Salidas:**
- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (celulares modernos)
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` (celulares antiguos)
- `build/app/outputs/flutter-apk/app-x86_64-release.apk` (emuladores)

### 16.5 Verificación del despliegue

```bash
# Health check
curl https://rejuega.onrender.com/api/health

# Esperado:
# {"ok":true,"db":true,"uptime":120}
```

### 16.6 Monitoreo

- **Render Dashboard:** Logs en tiempo real, métricas de CPU/memoria.
- **UptimeRobot:** Alertas si el servidor cae.
- **TiDB Cloud:** Query performance, conexiones activas.

---

## 🎬 Demostración Local ↔ Nube

Esta sección muestra cómo la misma app funciona tanto con el servidor local como con el servidor en la nube, demostrando la sincronización bidireccional mediante Firestore.

### Escena 1 — Modo nube

1. **Server local apagado** (no ejecutar `npm run dev`).
2. Compilar y ejecutar app con URL pública:

```bash
flutter run --dart-define=NODE_URL=https://rejuega.onrender.com/
```

3. Crear una donación "Oso Demo Nube" con foto.
4. Verificar en **Render logs** que el POST llegó al servidor:

```text
🔵 >>> HTTP POST https://rejuega.onrender.com/api/donations
🟢 <<< HTTP 201 https://rejuega.onrender.com/api/donations
```

5. La donación se guardó en **TiDB (MySQL)** + copia en **Firestore**.

### Escena 2 — Puente Firestore → local

1. Cerrar la app.
2. Levantar el server local (desde cualquier rama):

```bash
cd server
npm run dev
```

3. **Evidencia estrella:** en la consola aparece:

```text
✅ Conectado a MySQL: rejuega_db
🚀 Servidor corriendo en http://localhost:3000
🔄 Auto-reconciliación Firestore → MySQL iniciada...
✅ Reconciliación completada: 1 registros integrados a MySQL
```

4. El "Oso Demo Nube" ya está en tu **MySQL local** (puedes verificarlo en Workbench):

```sql
SELECT * FROM donations WHERE nombre = 'Oso Demo Nube';
```

5. Ejecutar app sin `--dart-define` (apunta a IP local):

```bash
flutter run
```

6. La donación aparece en "Mis Donaciones". 🎉

### Escena 3 — Puente local → nube

1. En modo local, crear la campaña "Campaña Demo Local".
2. En Render: **Manual Deploy → Deploy latest commit** (o esperar el despertar del sleep).
3. Los logs de Render muestran la reconciliación:

```text
🔄 Auto-reconciliación Firestore → MySQL iniciada...
✅ Reconciliación completada: 1 registros integrados a MySQL
```

4. Ejecutar app con `--dart-define`:

```bash
flutter run --dart-define=NODE_URL=https://rejuega.onrender.com/
```

5. La campaña aparece en el Home. 🎉

### Evidencias de despliegue

Todas las capturas y logs están en `docs/despliegue/`:

- `log_render.png` — Logs del servidor en Render mostrando auto-reconciliación.
- `Screenshot_*.jpg` — Capturas de instalación de APKs en dispositivos reales.
- `APKs/app-release.rar` — Binarios release comprimidos (arm64-v8a, armeabi-v7a, x86_64).
- `APKs/app-release.sha1` — Checksums de integridad.

---

## ⚠️ Limitaciones conocidas

| Limitación | Impacto | Workaround |
|---|---|---|
| Render plan free tiene cold-start de 30-60s | Primera petición tras inactividad es lenta | UptimeRobot hace ping cada 5 min para mantener despierto |
| TiDB Serverless requiere SSL | Conexiones sin `ssl: { minVersion: 'TLSv1.2' }` fallan | Configurado en `db.js` con `DB_SSL=true` |
| Firestore reglas no se pueden probar en Console sin facturación | No se puede usar el simulador web | Se usa emulador local (`firestore-tests/`) |
| Contraseñas E2E en texto plano | Riesgo de seguridad en repo público | Migrar a `--dart-define` en release |
| FCM no funciona en Flutter Web | Notificaciones push omitidas en navegador | Detectado con `kIsWeb`, no bloquea la app |
| Auto-reconciliación solo agrega, no actualiza | Ediciones en Firestore no se propagan a MySQL | Diseñado así para evitar sobrescrituras accidentales |

---

## 🗺️ Roadmap futuro

### Prioridad alta
- [ ] CI/CD con GitHub Actions (correr `flutter test` en cada push)
- [ ] Migrar contraseñas E2E a `--dart-define`
- [ ] Paridad de reportes en app Kotlin
- [ ] Tests unitarios del backend Node (jest/supertest)

### Prioridad media
- [ ] T7: Métricas de rendimiento con DevTools (FPS, memoria, tiempos de carga)
- [ ] T8: Matriz de compatibilidad (emuladores API 21-35, tablets, modo oscuro)
- [ ] T5: Script de regresión automatizado (`regresion.ps1`)
- [ ] Ícono personalizado de la app (flutter_launcher_icons)

### Prioridad baja
- [ ] Publicar en Google Play Store (AAB firmado)
- [ ] Modo offline completo (Room en Flutter, como la app Kotlin)
- [ ] Notificaciones programadas (recordatorios de campañas)
- [ ] Gamificación (badges por donaciones, rankings)

---

## 🤝 Contribución

Este es un proyecto académico desarrollado como parte del curso de **Aplicaciones Móviles**. El desarrollo de la versión Flutter está congelado en el tag `v1.0-dev` con todas las pruebas T1-T6 en verde.

Si deseas contribuir:

1. Fork el repositorio.
2. Crea una rama desde `DespliegueApp` (para cambios de despliegue) o `flutter-migration` (para bugs críticos).
3. Sigue el esquema de commits convencionales: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.
4. Ejecuta `flutter test` antes de hacer push.
5. Abre un Pull Request describiendo los cambios.

### Buenas prácticas Git

**Nunca subas:**
- `.env`, `firebase-service-account.json`, `node_modules`, `google-services.json`
- Contraseñas, claves privadas, tokens

**Archivos esenciales ignorados:** se comparten por .zip privado (sección 3), jamás por Git.

**Ramas:**
- `main` / `develop_server` → desarrollo estable de Kotlin y backend
- `flutter-migration` → desarrollo de la versión Flutter (congelada en `v1.0-dev`)
- `DespliegueApp` → rama de despliegue con servidor en la nube y APKs release

**Antes de hacer push:**
1. `npm run dev` y prueba 1 endpoint.
2. Build de Android Studio sin errores (Kotlin) o `flutter analyze` sin errores (Flutter).
3. `git status` para confirmar que no vas a subir ignorados esenciales.

---

## 📄 Licencia

Este proyecto fue desarrollado con fines académicos. No se ha seleccionado una licencia open-source específica. Para uso comercial o redistribución, contactar al equipo responsable.

---

## 📧 Contacto

| Área | Responsable | Contacto |
|---|---|---|
| Backend Node/MySQL | (nombre) | (correo) |
| App Android (Kotlin) | (nombre) | (correo) |
| App Android (Flutter) | (nombre) | (correo) |
| Firebase / Cloudinary | (nombre) | (correo) |
| Documentación | (nombre) | (correo) |

---

## 📊 Resumen ejecutivo

| Aspecto | Valor |
|---|---|
| **Plataformas** | Android (Kotlin + Flutter), Web (Flutter) |
| **Backend** | Node.js + Express + MySQL/TiDB |
| **Base de datos** | MySQL 8.0 (local) + TiDB Cloud Serverless (nube) + Firebase Firestore (respaldo) |
| **Autenticación** | Firebase Auth (email/password) |
| **Notificaciones** | Firebase Cloud Messaging (FCM) |
| **Imágenes** | Cloudinary (almacenamiento + CDN) |
| **Mapas** | OpenStreetMap + Nominatim (sin API key) |
| **Despliegue** | Render.com (API) + TiDB Cloud (BD) + UptimeRobot (monitoreo) |
| **Pruebas** | 76 pruebas automatizadas (T1-T4, T6) en verde |
| **Cobertura** | Unitarias + Widget + Integración + E2E + Seguridad |
| **Estado** | ✅ Desarrollo congelado en v1.0-dev, despliegue operativo |

---

**Última actualización:** diciembre 2026 — Proyecto ReJuega, curso de Aplicaciones Móviles. Desarrollo Flutter congelado en `v1.0-dev`; servidor desplegado en Render con TiDB Cloud.