# Despliegue ReJuega v1.0.0

## Infraestructura
| Componente | Servicio | URL |
|---|---|---|
| API Node.js | Render | https://rejuega.onrender.com |
| Base de datos | TiDB Cloud Serverless | (privada) |
| Autenticación | Firebase Auth | rejuega-a7705 |
| Respaldo offline | Firebase Firestore | rejuega-a7705 |
| Imágenes | Cloudinary | (privado) |
| Notificaciones | FCM | rejuega-a7705 |

## Artefacto entregado
- APK: `app-arm64-v8a-release.apk` (~25 MB)
- Rama de release: `DespliegueApp`
- Tag: `v1.0.0` (pendiente de crear)

## Validación en campo (4G)
- [x] Login exitoso
- [x] Carga de campañas
- [x] Donación con foto
- [x] Aprobación de donación
- [x] Reportes PDF
- [x] Push notifications
- [x] Mapa de puntos