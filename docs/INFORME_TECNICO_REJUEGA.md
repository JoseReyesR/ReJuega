# 📱 Informe Técnico de Arquitectura — **ReJuega**

> **Plataforma de Donación y Trazabilidad de Juguetes**
> Análisis de software de extremo a extremo (Backend + App Kotlin + App Flutter)

---

| Campo                    | Valor                                                                                |
| ------------------------ | ------------------------------------------------------------------------------------ |
| **Documento**            | Informe Técnico de Arquitectura y Código                                             |
| **Proyecto**             | ReJuega                                                                              |
| **Repositorio**          | `github.com/JoseReyesR/ReJuega`                                                      |
| **Rama analizada**       | `DespliegueApp`                                                                      |
| **Commit**               | `4aa21ea`                                                                            |
| **Elaborado por**        | Ingeniería de Software — Especialista en Aplicaciones Móviles                        |
| **Fecha**                | 12/05/2026                                                                           |
| **Versión del software** | App Flutter `1.0.0+1` (congelada en tag `v1.0-dev`)                                  |
| **Alcance**              | Servidor Node.js · App Android Kotlin/Compose · App Flutter · Infraestructura cloud. |

---

## 📋 Índice

1. [Resumen ejecutivo](#1-resumen-ejecutivo)
2. [Visión del producto y dominio](#2-visión-del-producto-y-dominio)
3. [Arquitectura general](#3-arquitectura-general)
4. [Stack tecnológico](#4-stack-tecnológico)
5. [Componente 1 — Servidor Node.js (con fragmentos de código)](#5-componente-1--servidor-nodejs)
6. [Componente 2 — App Android en Kotlin (con fragmentos de código)](#6-componente-2--app-android-en-kotlin-compose)
7. [Componente 3 — App Flutter (versión estable, con fragmentos de código)](#7-componente-3--app-flutter-versión-estable)
8. [Modelo de datos](#8-modelo-de-datos)
9. [Seguridad](#9-seguridad)
10. [Estrategia de sincronización y respaldo](#10-estrategia-de-sincronización-y-respaldo)
11. [Calidad y pruebas (QA)](#11-calidad-y-pruebas-qa)
12. [Despliegue en la nube](#12-despliegue-en-la-nube)
13. [Métricas globales del repositorio](#13-métricas-globales-del-repositorio)
14. [Hallazgos, deuda técnica y recomendaciones](#14-hallazgos-deuda-técnica-y-recomendaciones)
15. [Conclusiones](#15-conclusiones)
16. [Glosario](#16-glosario)

---

## 1. Resumen ejecutivo

**ReJuega** es una plataforma móvil para la **gestión trazable de donaciones de juguetes usados**. Conecta donantes con beneficiarios mediante campañas organizadas, puntos de recojo físicos y eventos de recolección. El sistema garantiza la trazabilidad completa de cada donación, el cálculo del impacto ambiental (kg de CO₂ ahorrados) y la generación de reportes ejecutivos en PDF.

El sistema se compone de **un backend y dos clientes móviles que conviven en el repositorio**:

| Componente      | Tecnología                       | Rol                                          | Estado                     |
| --------------- | -------------------------------- | -------------------------------------------- | -------------------------- |
| **Servidor**    | Node.js + Express + MySQL/TiDB   | API REST (40+ endpoints) compartida          | ✅ Desplegado en Render    |
| **App Kotlin**  | Android + Jetpack Compose + Room | App nativa original (MVVM)                   | Desarrollo estable         |
| **App Flutter** | Flutter + Riverpod + go_router   | **Migración = versión de despliegue**        | ✅ Congelada en `v1.0-dev` |
| **Respaldo**    | Firebase Firestore               | Fuente secundaria + puente de reconciliación | Operativo                  |

**Estado global:** el desarrollo está **congelado en `v1.0-dev` con ~76 pruebas en verde (T1–T4, T6)** y el despliegue está **operativo** (Render + TiDB Cloud + UptimeRobot, con coste cero). La **app Flutter es la versión de despliegue** en la rama `DespliegueApp`.

---

## 2. Visión del producto y dominio

**Propósito:** gestionar el ciclo de vida completo de la donación de juguetes con trazabilidad verificable.

### 2.1 Flujo de negocio central

```
Donante registra juguete (foto → Cloudinary)
        │
        ▼
[Pendiente] ──avanza trazabilidad──► [Aprobado] ──► [Entregado]
        │
        └──(rechazo)──► [Rechazado]
        Cada cambio queda registrado en donation_history (inmutable)
        │
        ▼
Cálculo de impacto ambiental (kg CO₂) + Reportes PDF
```

### 2.2 Modelo de roles (3 niveles)

| Capacidad                                                                   | Donante | Gestor | Administrador |
| --------------------------------------------------------------------------- | :-----: | :----: | :-----------: |
| Ver campañas y donar juguetes                                               |   ✅    |   ✅   |      ✅       |
| Menú donante (mis donaciones, huella, mapa, impacto)                        |   ✅    |   ❌   |      ❌       |
| Panel de gestión (campañas, donaciones, puntos, eventos, galería, reportes) |   ❌    |   ✅   |      ✅       |
| Ver lista de usuarios                                                       |   ❌    |   ✅   |      ✅       |
| Cambiar el rol de un usuario                                                |   ❌    |   ❌   |      ✅       |
| Reporte "Usuarios y Roles"                                                  |   ❌    |   ❌   |      ✅       |
| Pruebas del Servidor (menú)                                                 |   ❌    |   ✅   |      ✅       |

### 2.3 Funcionalidades clave por rol

**Donante:** registro de donaciones con foto, trazabilidad de 5 estados, huella ecológica, mapa interactivo de puntos, notificaciones push, historial personal.

**Gestor/Admin:** CRUD de campañas, revisión y avance de trazabilidad, gestión de puntos fijos y eventos, galería de evidencias, cambio de roles (solo admin), 7 reportes con exportación a PDF.

---

## 3. Arquitectura general

```
                    ┌──────────────────────────────────┐
                    │          USUARIOS FINALES        │
                    │    (APK release instalado)       │
                    └────────────────┬─────────────────┘
                                     │ HTTPS
                    ┌────────────────▼─────────────────┐
                    │        APP FLUTTER (release)     │
                    │  Pantallas → Riverpod →          │
                    │  Repositorios → NodeApi (Dio)    │
                    └───────┬───────────────┬──────────┘
                            │ HTTPS         │ HTTPS (fallback)
            ┌───────────────▼───┐     ┌─────▼───────────────┐
            │   Render.com      │     │  Firebase           │
            │   (Node.js API)   │     │  Auth / Firestore   │
            │        │          │     │  / FCM              │
            │        ▼          │     └─────────────────────┘
            │   TiDB Cloud      │
            │   (MySQL 8)       │     ┌─────────────────────┐
            └────────┬──────────┘     │  Servicios externos │
                     │ firebase-admin   │  Cloudinary (img)   │
                     └────► Firestore  │  Nominatim / OSM    │
                                      │  UptimeRobot        │
                                      └─────────────────────┘
```

### 3.1 Patrón de acceso a datos (decisión de diseño clave)

- **Lectura:** App → API Node → MySQL (TiDB). Si falla → **Firestore (respaldo)**. Si ambos fallan → banner "Sin conexión".
- **Escritura:** App → API Node → MySQL + copia _best-effort_ a Firestore (logs `✅ OK` / `❌ FAIL`).
- **Auto-reconciliación:** al arrancar el servidor, un job idempotente (`INSERT IGNORE`) integra lo que quedó en Firestore durante caídas (Firestore → MySQL). **Solo agrega, nunca actualiza** (decisión intencional para evitar sobrescrituras accidentales).

> **Por qué importa (visión de ingeniería móvil):** MySQL/TiDB es la _fuente de verdad_ y Firestore actúa como un _respaldo tolerante a fallos_. Esto permite que la app siga siendo útil (junto con el caché local de Room en Kotlin) incluso si el backend esté caído, y que al recuperarse los datos se reconverjan sin duplicar registros.

### 3.2 Por qué dos clientes

El proyecto nació como app **nativa Android (Kotlin + Compose)** y luego se **migró a Flutter** para obtener: una sola base de código multiplataforma (Android + Web), rendimiento de UI declarativa consistente y menor coste de mantenimiento futuro. La versión Flutter es la **versión de despliegue** (rama `DespliegueApp`).

---

## 4. Stack tecnológico

### 4.1 Frontend Flutter (versión estable)

- **Framework:** Flutter 3.x + Dart 3.x (SDK `^3.14.0`)
- **Estado:** Riverpod 2/3 (`flutter_riverpod`) con codegen
- **Navegación:** `go_router` (URLs declarativas + guards de sesión)
- **HTTP:** `dio` (cliente con timeouts configurables)
- **Firebase:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`
- **Mapas:** `flutter_map` + `latlong2` (OpenStreetMap, sin API key)
- **Imágenes:** `image_picker`, `cached_network_image`
- **PDF:** `pdf` + `printing` (generación nativa, sin backend)
- **Gráficas:** `fl_chart` · **Geo:** `geolocator` + `geocoding`

### 4.2 App Android Kotlin

- Kotlin + Jetpack Compose (Material 3) · AGP 9.4.1 · Kotlin 2.2.10
- **Room** (persistencia local / caché offline) · **Retrofit + Gson + OkHttp**
- **Firebase** (Auth, Firestore, Messaging) · **Coil** · **osmdroid** (mapa sin API key)

### 4.3 Backend

- **Runtime:** Node.js v18+ (probado en v24.16.0)
- **Framework:** Express (`^5.3.0`)
- **BD:** MySQL 8.0 (local) / TiDB Cloud Serverless (nube) vía `mysql2/promise` con SSL
- **Firebase Admin:** `firebase-admin` (API modular v14+)
- **Otros:** `cors`, `dotenv`, `uuid`, `nodemon` (dev)

### 4.4 Infraestructura

- **API:** Render.com (plan free, HTTPS automático)
- **BD gestionada:** TiDB Cloud Serverless (5 GB gratis, protocolo MySQL 8)
- **Monitoreo:** UptimeRobot (ping cada 5 min → evita cold-start)
- **Imágenes:** Cloudinary · **Mapas:** OpenStreetMap + Nominatim · **Push:** FCM

---

## 5. Componente 1 — Servidor Node.js

### 5.1 Estructura

```
server/
├── server.js            # Entrada: CORS, /api/health, registro de rutas, auto-reconciliación
├── db.js                # Pool MySQL + inicialización defensiva de Firebase Admin
├── src/
│   ├── routes/          # 8 archivos de rutas REST
│   ├── controllers/     # 8 controladores (lógica de negocio + códigos HTTP)
│   └── models/          # 8 modelos (consultas SQL)
├── scripts/             # seed-to-firebase.js · sync-from-firebase.js · test-cloud-db.js
└── database/rejuega_schema.sql   # 9 tablas + datos semilla
```

### 5.2 Inicialización defensiva de credenciales Firebase (`db.js`)

**Qué hace:** carga la credencial de servicio de Firebase priorizando variables de entorno (para cloud) y cayendo a un archivo local (para desarrollo). Además configura SSL robusto para TiDB.

```js
// 1. SSL robusto para BD gestionada (TiDB Cloud / PlanetScale)
const useSSL = process.env.DB_SSL === "true" || process.env.DB_SSL === true;
const sslOptions = useSSL
  ? {
      ssl: { minVersion: "TLSv1.2", rejectUnauthorized: true },
    }
  : {};

// 2. Pool de conexiones MySQL
const pool = mysql.createPool({
  host: process.env.DB_HOST || "localhost",
  port: parseInt(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER || "root",
  password: process.env.DB_PASSWORD || "",
  database: process.env.DB_NAME || "rejuega_db",
  connectionLimit: 10,
  decimalNumbers: true,
  ...sslOptions, // se esparce solo si aplica
});

// 3. Carga defensiva de credenciales Firebase (Base64 env → JSON env → archivo local)
let serviceAccount = null;
if (process.env.FIREBASE_SERVICE_ACCOUNT_B64) {
  const json = Buffer.from(
    process.env.FIREBASE_SERVICE_ACCOUNT_B64,
    "base64",
  ).toString("utf8");
  serviceAccount = JSON.parse(json);
} else if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
} else {
  serviceAccount = require("./firebase-service-account.json"); // dev local
}
```

**Explicación:** el patrón "ENV Base64 → ENV JSON → archivo" permite desplegar en la nube **sin subir secretos al repo** (Render inyecta `FIREBASE_SERVICE_ACCOUNT_B64`), mientras un desarrollador local usa el `.json` ignorado por Git. El `connectionLimit: 10` evita agotar conexiones en TiDB Serverless.

### 5.3 Servidor Express + auto-reconciliación (`server.js`)

**Qué hace:** levanta el servidor en `0.0.0.0`, expone el health-check para UptimeRobot y, 2.5 s después de arrancar, dispara la reconciliación Firestore → MySQL.

```js
const app = express();
const PORT = process.env.PORT || 3000;

// CORS permisivo (origen dinámico) para emulador, celular y Flutter Web
app.use(
  cors({
    origin: (origin, callback) => callback(null, true), // ⚠️ acepta cualquier origen
    methods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization"],
    credentials: true,
  }),
);
app.use(express.json());

// Health check: usado por UptimeRobot para mantener despierto el plan free
app.get("/api/health", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({ ok: true, db: true, uptime: Math.round(process.uptime()) });
  } catch (e) {
    res.status(500).json({ ok: false, db: false, error: e.message });
  }
});

app.listen(PORT, "0.0.0.0", () => {
  // 0.0.0.0 permite celulares en la LAN
  console.log(`🚀 Servidor corriendo en puerto ${PORT}`);

  // Auto-reconciliación Firestore → MySQL (idempotente, no bloquea el arranque)
  setTimeout(() => {
    reconcileFromFirebase()
      .then((n) =>
        console.log(`✅ Auto-reconciliación completada: ${n} registros`),
      )
      .catch((err) =>
        console.error(
          "⚠️ Auto-reconciliación falló (no crítico):",
          err.message,
        ),
      );
  }, 2500);
});
```

**Explicación:** el `setTimeout` desacopla la reconciliación del arranque (el servidor responde de inmediato aunque la reconciliación tarde); los errores se capturan y **no tumban** el proceso. _(Ver Hallazgo H1 sobre el CORS abierto.)_

### 5.4 Cambio de rol con validación de privilegios (`userController.js`)

**Qué hace:** permite cambiar el rol de un usuario validando que quien lo solicita sea Administrador y evitando que un admin se degrade a sí mismo.

```js
updateRol: async (req, res) => {
  const { uid } = req.params;
  const { rol, solicitanteUid } = req.body;

  const rolesValidos = ["Donante", "Gestor", "Administrador"];
  if (!rolesValidos.includes(rol))
    return res.status(400).json({ success: false, error: "Rol no válido" });

  const solicitante = await UserModel.getByUid(solicitanteUid);
  if (!solicitante || solicitante.rol !== "Administrador")
    return res
      .status(403)
      .json({
        success: false,
        error: "Solo un Administrador puede cambiar roles",
      });

  if (uid === solicitanteUid && rol !== "Administrador")
    return res
      .status(400)
      .json({
        success: false,
        error: "No puedes quitarte el rol de Administrador a ti mismo",
      });

  await UserModel.updateRol(uid, rol); // 1) MySQL
  await firestore.collection("users").doc(uid).update({ rol }); // 2) Firestore
  res.status(200).json({ success: true, message: `Rol actualizado a ${rol}` });
};
```

**Explicación:** la doble escritura (MySQL + Firestore) mantiene sincronizados la fuente primaria y el respaldo; si Firestore falla, no se rompe el request porque MySQL ya quedó actualizado. _(Ver Hallazgo H2: `solicitanteUid` llega del cliente y no está criptográficamente verificado.)_

### 5.5 Normalización de fechas a milisegundos UTC (`donationController.js`)

**Qué hace:** convierte cualquier formato de fecha de MySQL a milisegundos UTC para evitar bugs de zona horaria entre el servidor y el cliente móvil.

```js
function aMillis(valor) {
  if (valor == null) return null;
  if (typeof valor === "number") return valor;
  if (valor instanceof Date) return valor.getTime();
  if (typeof valor === "string") {
    const iso = valor.replace(" ", "T"); // "2026-01-05 10:00:00" → ISO
    const t = new Date(iso).getTime();
    return isNaN(t) ? null : t;
  }
  return null;
}
// Uso: se aplica a fecha_registro antes de responder
const data = donations.map((d) => ({
  ...d,
  fecha_registro: aMillis(d.fecha_registro),
}));
```

**Explicación:** enviar fechas como **epoch (ms)** elimina la ambigüedad de zonas horarias, un error clásico al conectar un backend SQL con apps móviles en distintas regiones.

---

## 6. Componente 2 — App Android en Kotlin (Compose)

### 6.1 Arquitectura y estructura

**Patrón:** MVVM (Model-View-ViewModel) con **inyección de dependencias manual** mediante un contenedor (`AppContainer`) creado en la clase `Application`.

```
app/src/main/java/pe/rejuega/app/
├── data/
│   ├── local/       # Room (entidades + DAOs + ReJuegaDatabase)
│   ├── remote/      # Firebase, Retrofit (NodeApiService), Cloudinary, DTOs
│   └── repository/  # Repositorios (Firestore, Room, sync)
├── di/              # AppContainer (contenedor de dependencias)
├── domain/model/    # Modelos de dominio (Usuario, etc.)
├── viewmodel/       # ~20 ViewModels (MVVM)
├── ui/
│   ├── screens/     # 22 pantallas Compose
│   ├── components/  # Menú lateral, tarjetas
│   └── navigation/  # AppNavigation + Routes
├── utils/           # RefreshTrigger, fechas, imágenes, UiState
└── service/         # Servicio FCM
```

| Métrica               | Valor   |
| --------------------- | ------- |
| Archivos `.kt` (main) | 106     |
| Líneas de código      | ~11,358 |
| Pantallas Compose     | 22      |
| ViewModels            | ~20     |
| minSdk / targetSdk    | 24 / 37 |

### 6.2 Contenedor de dependencias (`ReJuegaApp.kt`)

**Qué hace:** inicializa Firebase, Room, y construye todos los repositorios UNA sola vez, inyectándolos en un `AppContainer` que el resto de la app consume.

```kotlin
class ReJuegaApp : Application() {
    lateinit var container: AppContainer

    override fun onCreate() {
        super.onCreate()
        // Configuración de osmdroid (mapas OpenStreetMap): User-Agent + caché de tiles
        org.osmdroid.config.Configuration.getInstance().apply {
            userAgentValue = packageName
            osmdroidBasePath = File(cacheDir, "osmdroid")
            osmdroidTileCache = File(File(cacheDir, "osmdroid"), "tiles")
        }

        FirebaseApp.initializeApp(this)                 // inicializa Firebase
        val database = ReJuegaDatabase.getDatabase(this) // inicializa Room

        val campaignRepository = CampaignRepository(database.campaignDao())
        val authRepository = AuthRepository(FirebaseAuth.getInstance(), FirebaseFirestore.getInstance())
        val donationRepository = DonationRepository(FirebaseFirestore.getInstance(), database.jugueteDao())
        // ... más repositorios ...

        container = AppContainer(
            campaignRepository = campaignRepository,
            authRepository = authRepository,
            donationRepository = donationRepository,
            // ...
        )
    }
}
```

**Explicación:** es el patrón clásico de **Service Locator / DI manual** en Android. Centraliza la creación de dependencias en el `Application` para que las pantallas no instancien repositorios directamente, facilitando testabilidad y evitando coste de reconstrucción.

### 6.3 Base de datos local con Room (`ReJuegaDatabase.kt`)

**Qué hace:** define la base SQLite local (offline-first) con sus entidades y DAOs, en modo singleton seguro para hilos.

```kotlin
@Database(
    entities = [Campaign::class, Juguete::class, PuntoEntrega::class,
                MaterialEco::class, PickupEvent::class],
    version = 6,
    exportSchema = false
)
abstract class ReJuegaDatabase : RoomDatabase() {
    abstract fun campaignDao(): CampaignDao
    abstract fun jugueteDao(): JugueteDao
    abstract fun puntoEntregaDao(): PuntoEntregaDao
    abstract fun materialEcoDao(): MaterialEcoDao
    abstract fun pickupEventDao(): PickupEventDao

    companion object {
        @Volatile private var INSTANCE: ReJuegaDatabase? = null

        fun getDatabase(context: Context): ReJuegaDatabase =
            INSTANCE ?: synchronized(this) {               // doble check + lock
                Room.databaseBuilder(
                    context.applicationContext,
                    ReJuegaDatabase::class.java,
                    "rejuega_database"
                ).fallbackToDestructiveMigration().build().also { INSTANCE = it }
            }
    }
}
```

**Explicación:** Room abstrae SQLite con seguridad de tipos. El patrón `@Volatile` + `synchronized` garantiza una **única instancia** de la BD. `fallbackToDestructiveMigration()` recrea el esquema al subir la versión (cómodo en desarrollo). Esta capa es lo que le permite a la app Kotlin **funcionar sin conexión**, algo que la versión Flutter aún no replica.

### 6.4 ViewModel con estado reactivo (`CampaignViewModel.kt`)

**Qué hace:** expone el estado de la UI mediante `StateFlow`, aplica filtrado en memoria y gestiona la sincronización offline.

```kotlin
class CampaignViewModel(
    private val campaignSyncRepository: CampaignSyncRepository
) : ViewModel() {

    // Estado de la lista: Loading / Error / Empty / Success (UiState sellado)
    private val _uiState = MutableStateFlow<UiState<List<Campaign>>>(UiState.Loading)
    val uiState: StateFlow<UiState<List<Campaign>>> = _uiState.asStateFlow()

    // Bandera para mostrar el aviso de "modo offline"
    private val _estaSincronizado = MutableStateFlow(true)
    val estaSincronizado: StateFlow<Boolean> = _estaSincronizado.asStateFlow()

    init { cargarCampaigns() }

    fun refrescar() {
        viewModelScope.launch {                 // corrutina atada al ciclo de vida del VM
            try {
                campaignSyncRepository.sincronizar()  // intenta red
                _estaSincronizado.value = true
            } catch (e: Exception) {
                _estaSincronizado.value = false        // sin conexión → modo offline
            }
        }
    }
}
```

**Explicación:** el patrón `StateFlow` + `viewModelScope` es idiomático en Android moderno: el ViewModel **sobrevive a rotaciones**, lanza las operaciones en corrutinas que se **cancelan automáticamente** al destruirse, y la UI observa el `StateFlow` (reactividad unidireccional). `UiState` como clase sellada fuerza a la UI a manejar los 4 estados (loading/error/empty/success).

### 6.5 Contrato REST con Retrofit (`NodeApiService.kt`)

**Qué hace:** declara la API del backend Node como una interfaz tipada; Retrofit genera la implementación HTTP en compilación.

```kotlin
interface NodeApiService {

    @GET("api/campaigns")
    suspend fun obtenerCampaigns(): Response<ApiListResponse<CampaignNodeDto>>

    @POST("api/donations")
    suspend fun crearDonacion(@Body body: DonationNodeDto): Response<ApiCreateResponse>

    @PUT("api/donations/{id}/estado")
    suspend fun cambiarEstadoDonacion(
        @Path("id") id: String,
        @Body body: Map<String, String>      // {"estado_trazabilidad": "...", "cambiado_por": "..."}
    ): Response<ApiCreateResponse>

    @PUT("api/users/{uid}/rol")
    suspend fun cambiarRol(@Path("uid") uid: String, @Body body: Map<String, String>)
        : Response<ApiCreateResponse>
}
```

**Explicación:** Retrofit convierte anotaciones (`@GET`, `@POST`, `@Path`, `@Body`) en llamadas HTTP reales. Los métodos son `suspend` → se integran de forma natural con corrutinas. Se usa `Response<T>` (en lugar de `T` directo) para poder leer el **código HTTP** (200/201/400/404) y manejar errores con precisión.

### 6.6 Navegación con control de acceso por rol

En `AppNavigation.kt`, cada ruta protegida valida el rol antes de componer la pantalla:

```kotlin
composable(Routes.PANEL_ADMIN) {
    if (!sessionViewModel.esGestorOAdmin()) {
        // redirige o bloquea el acceso
    }
    PanelAdminScreen(...)
}
```

**Explicación:** seguridad en el cliente (defensa en profundidad) que complementa las reglas de Firestore y la validación del servidor. El `SessionViewModel` observa el rol en vivo desde Firestore, así un cambio de rol se refleja sin reiniciar la app.

---

## 7. Componente 3 — App Flutter (versión estable)

### 7.1 Arquitectura y estructura

**Patrón:** arquitectura por capas (UI → Providers → Repositorios → Datos) con **gestión de estado reactiva por Riverpod** y **navegación declarativa con go_router**.

```
rejuega_flutter/lib/
├── app.dart                 # MaterialApp.router + ProviderScope
├── main.dart                # Bootstrap: Firebase + runApp
├── firebase_options.dart    # Config FlutterFire (android + web)
├── data/
│   ├── remote/api/          # api_config, http_client, node_api, cloudinary, geocoding
│   ├── remote/firebase/     # auth_service, fcm_service
│   ├── remote/model/        # node_dtos, parse_utils
│   └── repository/          # 8 repositorios (patrón Node-first con respaldo)
├── model/                   # app_models, user_model (dominio)
├── util/                    # report_service, report_pdf_service, utils
├── view/                    # layouts, router, theme, widgets, screens/*
└── viewmodel/               # providers Riverpod (auth, campaign, data)
```

| Métrica                   | Valor      |
| ------------------------- | ---------- |
| Archivos `.dart` (`lib/`) | **69**     |
| Líneas de código (`lib/`) | **~8,132** |
| Pantallas                 | ~35        |
| Repositorios              | 8          |
| Reportes PDF              | 7          |
| Rutas declaradas          | ~30        |

### 7.2 Punto de entrada (`main.dart`)

**Qué hace:** inicializa el binding de Flutter, arranca Firebase y monta la app dentro de un `ProviderScope` (contexto de Riverpod).

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();       // habilita plugins antes de runApp
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, // android / web
  );
  runApp(const ProviderScope(child: ReJuegaApp())); // ProviderScope = "raíz" de Riverpod
}
```

**Explicación:** `ensureInitialized()` es obligatorio cuando se usan plugins nativos antes de mostrar UI. `ProviderScope` inyecta el contenedor de providers a todo el árbol de widgets (equivalente conceptual al `AppContainer` de Kotlin, pero reactivo).

### 7.3 URL del servidor inyectable (`api_config.dart`)

**Qué hace:** define la URL del backend que puede cambiarse **en tiempo de compilación** sin tocar el código (local vs. nube).

```dart
class ApiConfig {
  // Se lee en build; si no se pasa, usa la IP local por defecto
  static const String _urlDefinida = String.fromEnvironment(
    'NODE_URL',
    defaultValue: 'http://192.168.100.106:3000/',
  );

  // Web siempre apunta a localhost; móvil usa lo inyectado
  static String get nodeBaseUrl => kIsWeb ? 'http://localhost:3000/' : _urlDefinida;

  // Timeouts ampliados por el cold-start (30–60 s) del plan free de Render
  static const int connectTimeoutSeconds = 30;
  static const int receiveTimeoutSeconds = 45;
  static const int sendTimeoutSeconds  = 30;

  static const String cloudName = 'eg8sugwt';
  static const String uploadPreset = 'rejuega_preset';
}
```

**Explicación:** `String.fromEnvironment` permite compilar distinto según el entorno:
`flutter build apk --dart-define=NODE_URL=https://rejuega.onrender.com/`. Es la forma canónica en Flutter de externalizar configuración **sin hardcodear** ni usar archivos de secretos. Los timeouts largos son una decisión deliberada para tolerar el arranque en frío de Render.

### 7.4 Cliente HTTP con interceptor de logging (`http_client.dart`)

**Qué hace:** configura Dio como cliente único (singleton) con timeouts e interceptores que loguean cada petición.

```dart
class HttpClient {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: Duration(seconds: ApiConfig.connectTimeoutSeconds),
    receiveTimeout: Duration(seconds: ApiConfig.receiveTimeoutSeconds),
    headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
  ))..interceptors.add(_LoggingInterceptor());

  // baseUrl se actualiza en cada acceso (refleja ApiConfig.nodeBaseUrl)
  static Dio get instance {
    _dio.options.baseUrl = ApiConfig.nodeBaseUrl;
    return _dio;
  }
}
```

**Explicación:** centralizar el cliente HTTP evita duplicar configuración y permite instrumentar **todas** las llamadas (logging, futuros headers de auth, reintentos) desde un único punto. El getter `instance` mantiene la `baseUrl` sincronizada con la configuración.

### 7.5 Patrón de resiliencia Node-first (`repo_utils.dart`)

**Qué hace:** helper genérico que intenta leer del backend Node y, si falla, cae al respaldo (Firestore). Es el corazón del patrón de resiliencia.

```dart
Future<T> nodeFirst<T>({
  required Future<T> Function() node,
  required Future<T> Function() respaldo,
  String tag = '',
}) async {
  try {
    return await node();                                  // 1) intenta Node → MySQL
  } catch (e) {
    AppLogger.w('>>> $tag: Node falló ($e) → uso respaldo');
    return await respaldo();                              // 2) fallback → Firestore
  }
}
```

**Explicación:** un único helper **genérico** evita repetir try/catch en los 8 repositorios. Al tiparlo con `<T>` funciona para listas, objetos o `void`. Este es un buen ejemplo de **abstracción de la resiliencia** en vez de duplicarla.

### 7.6 Repositorio de donaciones (uso del patrón) (`donation_repository.dart`)

**Qué hace:** implementa operaciones de donaciones usando `nodeFirst`, mapeando DTOs del backend a modelos de dominio y viceversa.

```dart
class DonationRepository {
  final NodeApi _api = NodeApi();
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  Future<List<DonationModel>> obtenerPorUsuario(String uid) => nodeFirst(
        tag: 'DONATIONS',
        node: () async =>
            (await _api.getDonations(userId: uid)).map(DonationModel.fromDto).toList(),
        respaldo: () async {                       // si Node falla → Firestore
          final snap = await _fs.collection('donations')
                              .where('uid', isEqualTo: uid).get();
          return snap.docs.map(DonationModel.fromFirestore).toList();
        },
      );

  Future<void> _writeFirestore(String id, Map<String, dynamic> data) async {
    await _fs.collection('donations').doc(id).set(data, SetOptions(merge: true));
    AppLogger.i('>>> DONATION FIRESTORE OK: $id');
  }
}
```

**Explicación:** separa **DTOs** (forma de la API) de **modelos de dominio** (forma de la app). `SetOptions(merge: true)` hace escrituras idempotentes parciales (no borra campos no incluidos). Los logs `OK/FAIL` permiten depurar la doble escritura en tiempo real.

### 7.7 Autenticación + sincronización de perfil (`auth_service.dart`)

**Qué hace:** envuelve Firebase Auth, crea/lee el perfil en Firestore y sincroniza el usuario al backend Node.

```dart
Future<UserModel> signIn({required String correo, required String password}) async {
  final credential = await _auth.signInWithEmailAndPassword(
    email: correo.trim(), password: password,
  );
  final user = credential.user!;

  final profile = await loadOrCreateProfile(user);   // perfil en Firestore
  syncToNode(profile);                               // best-effort a MySQL
  return profile;
}

Stream<UserModel?> profileStream(String uid) =>
    _firestore.collection('users').doc(uid).snapshots().map((doc) =>
        doc.exists ? UserModel.fromFirestore(doc) : null);
```

**Explicación:** el **registro/login** siembra el perfil en Firestore con rol por defecto `Donante`. `profileStream` es un **stream reactivo**: cuando el rol del usuario cambia (p. ej. un admin lo asciende), la UI del drawer/menú **se actualiza sola** sin recargar. `syncToNode` es "fire and forget" (no bloquea el login si el servidor está caído).

### 7.8 Providers de sesión con Riverpod (`auth_providers.dart`)

**Qué hace:** expone el estado de autenticación y el perfil del usuario como providers observables, e incluye un notifier que notifica cambios de sesión al router.

```dart
final authStateProvider = StreamProvider<User?>((ref) =>
    ref.watch(authServiceProvider).authStateChanges);

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.isLoading || auth.value == null) return Stream.value(null);
  return ref.watch(authServiceProvider).profileStream(auth.value!.uid);
});

// Notifica al router para que re-evalúe las guardias al cambiar la sesión
class AuthRefreshNotifier extends ChangeNotifier {
  bool _disposed = false;                 // (protección contra dispose — fix de tests E2E)
  @override
  void dispose() { _disposed = true; _subscription.cancel(); super.dispose(); }
}
```

**Explicación:** `StreamProvider` convierte streams de Firebase en **estado reactivo global**. La protección `_disposed` evita el error "used after dispose" cuando el stream emite tras cerrar sesión (bug típico en Flutter con streams de larga vida).

### 7.9 Guardias de navegación (`app_router.dart`)

**Qué hace:** redirige automáticamente a login si no hay sesión y a home si ya la hay (no se puede ver la app sin autenticarse).

```dart
final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(authRefreshProvider);   // re-evalúa al cambiar sesión

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = FirebaseAuth.instance.currentUser;
      final loc = state.matchedLocation;
      const publicRoutes = {AppRoutes.login, AppRoutes.register};

      if (user == null)                               // sin sesión
        return publicRoutes.contains(loc) ? null : AppRoutes.login;
      if (loc == AppRoutes.splash || publicRoutes.contains(loc))
        return AppRoutes.home;                        // con sesión → fuera de login
      return null;                                    // ruta permitida
    },
    routes: [
      ShellRoute(                                     // layout persistente (drawer/toolbar)
        builder: (context, state, child) => ShellLayout(child: child),
        routes: [ /* home, donaciones, admin, reportes, ... */ ],
      ),
    ],
  );
});
```

**Explicación:** `redirect` centraliza el control de acceso a nivel de router (no disperso en pantallas). `refreshListenable` re-dispara `redirect` cuando cambia la sesión. `ShellRoute` mantiene el layout (drawer/toolbar) montado entre navegaciones.

### 7.10 Notificaciones push (`fcm_service.dart`)

**Qué hace:** pide permisos, obtiene el token FCM, lo guarda en el backend y maneja mensajes; incluye guardas para Web y para evitar doble inicialización.

```dart
Future<void> inicializar(String uid) async {
  if (kIsWeb) return;                        // FCM nativo no aplica en Web
  if (_isInitializing) return;               // evita inicialización duplicada (tests E2E)
  _isInitializing = true;

  final settings = await _messaging.requestPermission(alert: true, badge: true, sound: true);
  final token = await _messaging.getToken();
  if (token != null) await _guardarToken(token);

  _messaging.onTokenRefresh.listen(_guardarToken);   // rota el token cuando expira
}

Future<void> _guardarToken(String token) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  await HttpClient.instance.put('/api/users/$uid', data: {'fcm_token': token});
}
```

**Explicación:** el token se persiste en MySQL (vía Node) para que el servidor pueda enviar push a ese dispositivo. `onTokenRefresh` mantiene el token vigente (FCM los rota periódicamente). Las guardas `kIsWeb`/`_isInitializing` resuelven limitaciones reales del navegador y de los tests.

### 7.11 Subida de imágenes a Cloudinary (`cloudinary_service.dart`)

**Qué hace:** sube una imagen desde móvil o web a Cloudinary usando multipart (compatible con Web, sin `dart:io`).

```dart
class CloudinaryService {
  static Future<String> subirImagen(XFile file) async {
    final bytes = await file.readAsBytes();          // XFile funciona en móvil Y web
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
      'upload_preset': ApiConfig.uploadPreset,        // preset "unsigned"
    });

    final resp = await Dio().post(
      'https://api.cloudinary.com/v1_1/${ApiConfig.cloudName}/image/upload',
      data: formData,
    );
    return resp.data['secure_url'] as String;         // URL HTTPS en CDN
  }
}
```

**Explicación:** usar `XFile` + `MultipartFile.fromBytes` (en lugar de `dart:io`) es lo que hace la subida **compatible con Flutter Web**. Cloudinary devuelve una URL de CDN (`secure_url`) que se guarda en la donación/campaña.

### 7.12 Capa de API y mapeo de modelos

**`node_api.dart`** — equivalente a `NodeApiService.kt` pero con Dio. Ejemplo representativo:

```dart
Future<List<DonationNodeDto>> getDonations({String? userId, String? campaignId}) async {
  final r = await HttpClient.instance.get('/api/donations', queryParameters: {
    if (userId != null) 'user_id': userId,
    if (campaignId != null) 'campaign_id': campaignId,
  });
  _check(r.statusCode);                                  // lanza si no es 2xx
  return ApiListResponse.fromJson(
    Map<String, dynamic>.from(r.data), DonationNodeDto.fromJson).data;
}
```

**`app_models.dart`** — cada modelo de dominio sabe construirse desde un DTO (Node) y desde un documento de Firestore:

```dart
class CampaignModel {
  final String id, titulo, descripcion, fechaInicio, fechaFin, estado;
  // ...

  // Construcción desde el DTO que devuelve el backend Node
  factory CampaignModel.fromDto(CampaignNodeDto d) => CampaignModel(
        id: d.id, titulo: d.titulo, descripcion: d.descripcion,
        fechaInicio: d.fechaInicio, fechaFin: d.fechaFin, estado: d.estado,
      );

  // Construcción desde un documento de Firestore (respaldo)
  factory CampaignModel.fromFirestore(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>? ?? {};
    return CampaignModel(
      id: doc.id, titulo: parseStr(j['titulo']),
      // parseFechaDate / parseStr normalizan tipos heterogéneos
    );
  }
}
```

**Explicación:** el modelo de dominio actúa como **capa anticorrupción**: con dos fuentes (Node y Firestore) con formatos distintos, los `factory fromDto/fromFirestore` aíslan esa diferencia. Las funciones `parseStr`/`parseFechaDate`/`parseInt` toleran nulos/formatos, aumentando la robustez.

### 7.13 Generación de reportes PDF (`report_pdf_service.dart`)

**Qué hace:** genera los 7 reportes como PDF en el propio dispositivo (sin backend) y los envía a imprimir/compartir.

Se apoya en `pdf` + `printing`; un detalle importante es la normalización Unicode:

```dart
// Normaliza texto para evitar glifos rotos (tildes/emoji) en la fuente base de PDF
String _safe(String s) => s
    .replaceAll('á','a').replaceAll('é','e').replaceAll('í','i')
    .replaceAll('ó','o').replaceAll('ú','u').replaceAll('ñ','n');
```

**Explicación:** las fuentes por defecto de `pdf` no traen todos los glifos Latin-1/emoji; normalizar el texto garantiza que el reporte se renderice correctamente en cualquier dispositivo. Generar en el cliente **ahorra coste de backend** y funciona offline.

---

## 8. Modelo de datos

### 8.1 Base de datos MySQL (9 tablas)

```
users ──< campaigns ──< donations ──< donation_history
  │          │             │
  │          └──< pickup_events
  │
  ├──< delivery_points      (puntos fijos de recojo)
  ├──< notifications        (destinatario = uidDestinatario)
  └──< donations (user_id)
campaigns ──< campaign_gallery (evidencias fotográficas)
```

| Tabla              | Propósito                                 | Notas                                   |
| ------------------ | ----------------------------------------- | --------------------------------------- |
| `users`            | Perfiles (auth real en Firebase)          | PK = `firebase_uid`, rol ENUM           |
| `materials`        | Catálogo de materiales (huella ecológica) | `co2_ahorrado_kg`                       |
| `campaigns`        | Campañas de donación                      | FK `creado_por` → users                 |
| `donations`        | Donaciones de juguetes                    | FK user + campaign, estado_trazabilidad |
| `donation_history` | Historial de estados                      | **Inmutable** (auditoría)               |
| `delivery_points`  | Puntos fijos de recojo                    | lat/long                                |
| `pickup_events`    | Eventos de recojo masivo                  | FK campaign                             |
| `campaign_gallery` | Evidencias fotográficas                   | FK campaign                             |
| `notifications`    | Notificaciones por usuario                | uidDestinatario                         |

**Relaciones:** FKs con `ON DELETE CASCADE` (donaciones/eventos/galería dependen de campaña/usuario) y `ON DELETE SET NULL` (campos `creado_por`) para no perder el registro histórico.

### 8.2 Colecciones de Firestore (respaldo)

`users`, `donations`, `campaigns`, `deliveryPoints`, `pickupEvents`, `campaignGallery`, `notifications`. Cada documento espeja la entidad SQL para permitir la lectura de respaldo y la reconciliación inversa.

---

## 9. Seguridad

### 9.1 Reglas de Firestore (validación por rol en el servidor de Firebase)

Reglas declarativas que actúan como **única fuente de verdad** para el acceso a Firestore:

```javascript
function esAdministrador() {
  return estaAutenticado() && existeUsuario(request.auth.uid)
    && rolUsuario(request.auth.uid) == "Administrador";
}
function esPropietario(uid) {
  return estaAutenticado() && request.auth.uid == uid;
}

match /users/{userId} {
  allow read:   if esPropietario(userId) || esAdministrador();
  allow create: if esPropietario(userId) && request.resource.data.rol == "Donante";
  allow update: if esPropietario(userId) || esAdministrador();
  allow delete: if false;                                   // nunca se borran usuarios
}
match /donations/{docId} {
  allow create: if estaAutenticado() && request.resource.data.uid == request.auth.uid;
  allow update: if esAdministrador()
    || (esPropietario(resource.data.uid)
        && resource.data.estadoTrazabilidad == "Pendiente");   // solo si está Pendiente
}
match /{document=**} { allow read, write: if false; }          // default deny
```

**Explicación:** el **default-deny** final es una buena práctica: cualquier ruta no listada queda bloqueada. Las reglas garantizan que un donante solo edite **sus** donaciones y **solo** mientras estén `Pendiente`. Se validan con el **emulador local** (12 casos T6).

### 9.2 Defensa en profundidad (3 capas)

| Capa          | Mecanismo                                                                                                      |
| ------------- | -------------------------------------------------------------------------------------------------------------- |
| **Cliente**   | Guards de go_router (Flutter) + validación de rol en `AppNavigation` (Kotlin) + drawer/menú segmentado por rol |
| **Firestore** | Reglas por rol (default-deny)                                                                                  |
| **Servidor**  | Validación de privilegios en `PUT /api/users/:uid/rol` (403 si no es Admin)                                    |

### 9.3 Nota de seguridad (ver Hallazgos)

La API REST **no** verifica el ID token de Firebase; el cambio de rol confía en `solicitanteUid` enviado por el cliente. Además, CORS está abierto a cualquier origen. Estos puntos se detallan y priorizan en la sección 14.

---

## 10. Estrategia de sincronización y respaldo

### 10.1 Comandos

| Comando                      | Dirección         | Cuándo              | Idempotente        |
| ---------------------------- | ----------------- | ------------------- | ------------------ |
| (automático al arrancar)     | Firestore → MySQL | Siempre             | ✅ `INSERT IGNORE` |
| `npm run sync:from-firebase` | Firestore → MySQL | Manual / tras caída | ✅                 |
| `npm run seed:to-firebase`   | MySQL → Firestore | Sembrado inicial    | ✅ `set()` por ID  |

### 10.2 Principios del diseño

1. **MySQL/TiDB es la fuente primaria**; Firestore es respaldo y puente de demo.
2. **Idempotencia:** reconectar/repetir no duplica (`INSERT IGNORE`, `set()` por ID).
3. **Solo agrega, nunca sobrescribe:** evita pérdida accidental de datos ante ediciones.
4. **No bloqueante:** la reconciliación corre después del arranque y sus errores no detienen el servidor.
5. **Asegura FKs** antes de insertar (crea usuario/campaña "placeholder" si falta) para no violar integridad referencial.

---

## 11. Calidad y pruebas (QA)

### 11.1 Pirámide de testing implementada

```
                    /\
                   /  \     T4  E2E (login + flujo de donación)
                  /____\
                 /      \   T3  Integración (repo ↔ Node real)
                /________\
               /          \ T6  Seguridad (reglas Firestore)
              /____________\
             /              \ T1/T2 Unit + Widget (base)
            /________________\
```

### 11.2 Resultados del cierre `v1.0-dev`

| Suite     | Tipo                         | Pruebas | Resultado           | Evidencia                          |
| --------- | ---------------------------- | ------- | ------------------- | ---------------------------------- |
| T1/T2/T3  | Unit + Widget + Integración  | ~60     | ✅ All tests passed | `docs/pruebas/cierre_t1_t3.log`    |
| T4        | E2E (login + drawer por rol) | 4       | ✅ All tests passed | `docs/pruebas/cierre_t4_e2e.log`   |
| T6        | Reglas Firestore (emulador)  | 12      | ✅ pass 12 / fail 0 | `docs/pruebas/cierre_t6_rules.log` |
| **Total** |                              | **~76** | **✅ Verde**        | `docs/pruebas/ACTA_CIERRE_V1.0.md` |

### 11.3 Estructura de pruebas (Flutter)

```
rejuega_flutter/
├── test/
│   ├── unit/          # T1: date_utils, logger, models, parse_utils, report_service
│   ├── widget/        # T2: app_drawer por rol, bar_row, kpi_card
│   └── integration/   # T3: node_api, donation/campaign/user repo, error_handling (10 archivos)
├── integration_test/  # T4: login_flow_test, donation_flow_test
└── firestore-tests/   # T6: rules.test.mjs (12 casos) + emulador local
```

### 11.4 Casos T6 validados (seguridad por rol)

Donante lee su perfil ✅ / perfil ajeno ❌ · Admin lee cualquiera ✅ · Donante crea campaña ❌ · Gestor/Admin crea campaña ✅ · Donante edita donación Pendiente ✅ pero Aprobada ❌ · Gestor cambia rol ❌ / Admin ✅ · sin sesión ❌ · Donante marca su notificación leída ✅.

### 11.5 Pendiente (roadmap de QA)

T5 (regresión en CI), T7 (rendimiento con DevTools), T8 (matriz multi-dispositivo) y **tests del backend Node** (jest/supertest).

---

## 12. Despliegue en la nube

**Estado: ✅ OPERATIVO** con coste cero.

| Componente             | Servicio                       | Notas                                         |
| ---------------------- | ------------------------------ | --------------------------------------------- |
| API Node.js            | **Render.com** (plan free)     | HTTPS automático; cold-start 30–60 s          |
| Base de datos          | **TiDB Cloud Serverless**      | MySQL 8, SSL obligatorio, puerto 4000         |
| Monitoreo              | **UptimeRobot**                | Ping cada 5 min a `/api/health` → evita sleep |
| Auth / Respaldo / Push | **Firebase** (`rejuega-a7705`) | Auth + Firestore + FCM                        |
| Imágenes               | **Cloudinary**                 | CDN                                           |

### 12.1 Variables de entorno en Render

`DB_HOST`, `DB_PORT=4000`, `DB_USER`, `DB_PASSWORD`, `DB_NAME=rejuega_db`, `DB_SSL=true`, `FIREBASE_SERVICE_ACCOUNT_B64`, `ALLOWED_ORIGINS=*`.

### 12.2 Compilación del APK de release

```powershell
cd rejuega_flutter
flutter build apk --split-per-abi --dart-define=NODE_URL=https://rejuega.onrender.com/
```

Salidas: `app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk` (+ checksums `.sha1`), almacenadas en `docs/despliegue/APKs/`.

### 12.3 Verificación

```bash
curl https://rejuega.onrender.com/api/health
# {"ok":true,"db":true,"uptime":120}
```

---

## 13. Métricas globales del repositorio

| Componente                     | Archivos           | Líneas (aprox.)     |
| ------------------------------ | ------------------ | ------------------- |
| App Kotlin (`.kt`, main)       | 106                | ~11,358             |
| App Flutter (`.dart`, lib)     | 69                 | ~8,132              |
| Tests Flutter (T1–T4)          | 21                 | —                   |
| Backend Node (`.js`, src)      | 24                 | ~1,655              |
| Scripts de sync/seed           | 3                  | —                   |
| Reglas Firestore probadas      | 1 suite (12 casos) | —                   |
| **Total código de producción** | **~199 archivos**  | **~21,000+ líneas** |

**Ramas:** `master/main`, `develop_server`, `flutter-migration` (tag `v1.0-dev`), `Pruebas`, `DespliegueApp` (despliegue). Uso de **commits convencionales** (`feat`, `fix`, `docs`, `test`, `chore`).

---

## 14. Hallazgos, deuda técnica y recomendaciones

Estos puntos surgen de contrastar el **código real vs. la documentación**, ordenados por relevancia.

| #       | Hallazgo                                                                                                                             | Evidencia                                                                                                        | Impacto                                                    | Severidad |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------- | --------- |
| **H1**  | **CORS abierto a cualquier origen** con credenciales. `ALLOWED_ORIGINS` está documentado pero **no se usa** en el código.            | `server.js:25-30`; `ALLOWED_ORIGINS` solo existe en el README                                                    | Cualquier sitio puede llamar la API con credenciales       | 🔴 Alta   |
| **H2**  | **Sin verificación de ID token (JWT) en la API.** El cambio de rol confía en `solicitanteUid` enviado por el cliente (falsificable). | No hay `verifyIdToken`; `userController.js:211,225-228`                                                          | Suplantación de Gestor/Admin                               | 🔴 Alta   |
| **H3**  | **Credenciales de prueba en texto plano** y visibles en la UI.                                                                       | `LoginScreen.kt:207-208`; tests E2E                                                                              | Fuga de credenciales                                       | 🟠 Media  |
| **H4**  | **Incoherencia de estados de trazabilidad** entre README y el esquema real.                                                          | README: "Recibido/Clasificado/En reparación"; SQL ENUM: `Pendiente, En Revision, Aprobado, Entregado, Rechazado` | Confusión funcional y en pruebas                           | 🟠 Media  |
| **H5**  | **Documentación vs. código:** README dice "Express 4.x"; `package.json` usa Express `^5.3.0`.                                        | `server/package.json:20`                                                                                         | Inexactitud documental                                     | 🟡 Baja   |
| **H6**  | **`usesCleartextTraffic="true"`** (para HTTP local).                                                                                 | `AndroidManifest.xml:24`                                                                                         | Si viaja a release sin revisar, permite tráfico sin cifrar | 🟠 Media  |
| **H7**  | **`updateDonation` con firma dinámica dual** (`dynamic arg1, [arg2]`): tipado débil.                                                 | `node_api.dart:95-103`                                                                                           | Mantenibilidad / errores en runtime                        | 🟡 Baja   |
| **H8**  | **`print()` en producción** en `node_api.dart` en lugar de `AppLogger`.                                                              | `node_api.dart:22-49`                                                                                            | Ruido en logs / rendimiento                                | 🟡 Baja   |
| **H9**  | **Dos clientes mantenidos en paralelo** → lógica duplicada. Flutter **no** tiene modo offline (Room) que sí tiene Kotlin.            | `app/data/local/` vs `rejuega_flutter/lib/data/local/`                                                           | Doble coste; brecha de features                            | 🟠 Media  |
| **H10** | **Reconciliación solo inserta, no actualiza** (documentado, pero limita consistencia).                                               | `sync-from-firebase.js` (`INSERT IGNORE`)                                                                        | Ediciones en Firestore no se propagan                      | 🟡 Baja   |
| **H11** | **Sin CI/CD**: las pruebas se ejecutan manualmente.                                                                                  | Roadmap sin implementar                                                                                          | Regresiones no detectadas automáticamente                  | 🟠 Media  |
| **H12** | **Archivos sensibles presentes en el working dir** (`server/.env`, `firebase-service-account.json`). Verificar gitignore.            | `server/.env`, `server/firebase-service-account.json`                                                            | Riesgo de commit accidental de secretos                    | 🟠 Media  |

### 14.1 Recomendaciones priorizadas

**Prioridad ALTA (seguridad / correctitud)**

1. **Middleware de autenticación** en Express: validar `Authorization: Bearer <idToken>` con `firebase-admin` (`verifyIdToken`) y **derivar el rol en el servidor** (resuelve H1/H2).
2. **Whitelist de CORS** usando realmente `ALLOWED_ORIGINS` (H1).
3. **Externalizar credenciales de prueba** a `--dart-define`/variables de entorno y **rotarlas** (H3).
4. **Unificar el vocabulario de estados** entre README, ENUM SQL, reglas y modelos (H4).

**Prioridad MEDIA** 5. **CI/CD con GitHub Actions**: `flutter test`, `flutter analyze` y `node --test` en cada push (H11). 6. **Tests del backend Node** (jest/supertest) y **T5** formalizado (script `regresion.ps1`). 7. Revisar `cleartextTraffic` solo para debug; forzar HTTPS en release (H6). 8. Evaluar **consolidar en una sola app cliente** (Flutter) o cerrar la paridad de features (H9).

**Prioridad BAJA (calidad de código / producto)** 9. Reemplazar `print()` por `AppLogger` y tipar bien `updateDonation` (H7/H8). 10. Dividir el README (56 KB) en `docs/` por tema (mantenibilidad). 11. Publicar en Play Store (AAB firmado); ícono definitivo; notificaciones programadas; gamificación.

---

## 15. Conclusiones

**ReJuega** es un proyecto **maduro y bien arquitecturado** para su contexto académico:

- Backend REST coherente, esquema relacional sólido y **patrón de resiliencia** (Node-first + Firestore + reconciliación idempotente).
- **Pirámide de pruebas real (~76 en verde)** que incluye validación de seguridad por rol con emulador.
- **App Flutter** (versión de despliegue, congelada en `v1.0-dev`) que sustituye funcionalmente a la app Kotlin original, aunque esta última aporta **modo offline (Room)** que Flutter aún no replica.
- **Despliegue operativo con coste cero** (Render + TiDB Serverless + OpenStreetMap/Nominatim) y monitoreo keep-awake.

Desde la óptica de un **ingeniero de software senior en móviles**, los focos de mejora no son funcionales sino de **robustez de seguridad** (CORS abierto y ausencia de verificación de tokens) y de **consistencia** entre los dos clientes. Abordando los puntos **H1–H4**, el sistema pasaría de "proyecto académico funcional" a **producto con postura de seguridad de nivel producción**.

**Muy destacable:** la combinación `--dart-define` para configuración, la separación DTO ↔ dominio con capa anticorrupción, y el helper genérico `nodeFirst` son patrones que se ven en equipos profesionales y no siempre en proyectos estudiantiles.

---

## 16. Glosario

| Término                 | Significado                                                                  |
| ----------------------- | ---------------------------------------------------------------------------- |
| **MVVM**                | Model-View-ViewModel: patrón de arquitectura de UI (usado en la app Kotlin). |
| **Riverpod**            | Librería de gestión de estado reactiva para Flutter.                         |
| **go_router**           | Sistema de navegación declarativa para Flutter (URLs + guards).              |
| **Room**                | Librería de persistencia SQLite sobre Android (offline-first).               |
| **Retrofit / Dio**      | Clientes HTTP (Kotlin / Flutter respectivamente).                            |
| **nodeFirst**           | Helper que lee del backend Node y cae a Firestore si falla.                  |
| **Auto-reconciliación** | Job idempotente que integra Firestore → MySQL al arrancar el servidor.       |
| **Idempotente**         | Operación que puede ejecutarse varias veces sin duplicar efectos.            |
| **Cold-start**          | Retardo del primer request tras dormir un servicio free (Render).            |
| **DTO**                 | Data Transfer Object: estructura que representa la data en tránsito.         |
| **Capa anticorrupción** | Aislar el modelo de dominio de los formatos de las fuentes externas.         |
| **Default-deny**        | Política de seguridad que bloquea todo lo no permitido explícitamente.       |

---

### Anexos — Fuentes consultadas

- `README.md` · `docs/despliegue/resumen_despliegue.md` · `docs/pruebas/ACTA_CIERRE_V1.0.md` y logs T1–T6.
- Servidor: `server/server.js`, `db.js`, `src/{routes,controllers,models}`, `scripts/`, `database/rejuega_schema.sql`.
- Flutter: `pubspec.yaml`, `lib/**`, `test/**`, `integration_test/**`, `firestore-tests/**`.
- Kotlin: `app/build.gradle.kts`, `AndroidManifest.xml`, `app/src/main/java/pe/rejuega/app/**`.

---

_Informe generado como análisis estático del repositorio. Todas las métricas y fragmentos provienen del código en la rama `DespliegueApp` (commit `4aa21ea`)._
