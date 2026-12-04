# 🧊 ACTA DE CIERRE DE DESARROLLO — ReJuega Flutter v1.0-dev

- **Fecha:** 2026-12-01
- **Rama congelada:** `flutter-migration`
- **Tag:** `v1.0-dev`
- **Responsable:** José Reyes — Equipo ReJuega

## 1. Alcance funcional cerrado

| Módulo | Estado |
|---|---|
| Autenticación Firebase (login, registro, sesión persistente, guardias) | ✅ |
| 3 roles con UI segmentada (Donante / Gestor / Administrador) | ✅ |
| Donaciones con foto (Cloudinary) y trazabilidad de 5 estados | ✅ |
| Panel admin: campañas, donaciones, puntos GPS, eventos, galería, usuarios | ✅ |
| 7 reportes con exportación PDF branded | ✅ |
| Mapa flutter_map + geocoding Nominatim | ✅ |
| Notificaciones FCM (foreground/background) + centro de notificaciones | ✅ |
| Patrón Node primario → Firestore respaldo + banner offline | ✅ |
| Compatibilidad Flutter Web | ✅ |

## 2. Resultados de pruebas al congelar

| Suite | Comando | Pruebas | Resultado | Evidencia |
|---|---|---|---|---|
| T1+T2+T3 (unit/widget/integración) | `flutter test` | 71 | All tests passed | `cierre_t1_t3.log` |
| T4 E2E (login + drawer por rol) | `flutter test integration_test/` | 5 | All tests passed | `cierre_t4_e2e.log` |
| T6 Reglas Firestore (emulador) | `emulators:exec + node --test` | 12 | pass 12 / fail 0 | `cierre_t6_rules.log` |
| **Total** | | **88** | **✅ Verde** | |

## 3. Limitaciones conocidas

- FCM no disponible en Flutter Web (omitido con `kIsWeb`).
- Firestore de producción: **[✅ operativo / ❌ bloqueado por facturación → respaldo offline degradado]**
- Contraseñas de E2E en texto plano (entorno académico; se migrarán a `--dart-define` en release).

## 4. Ejecutar pruebas

### Terminal A: servidor Node encendido
cd server
npm run dev
### Terminal B: suites T1+T2+T3
cd C:\Users\joser\AndroidStudioProjects\ReJuega\rejuega_flutter
flutter test > ..\docs\pruebas\cierre_t1_t3.log 2>&1
### Terminal B: suite T4 E2E (celular conectado por USB)
flutter test integration_test/ > ..\docs\pruebas\cierre_t4_e2e.log 2>&1
### Terminal B: suite T6 reglas (emulador local)
cd ..\firestore-tests
npx firebase emulators:exec --only firestore --project rejuega-test-local "node --test rules.test.mjs" > ..\docs\pruebas\cierre_t6_reglas.log 2>&1

nota: se guarda dentro de docs pero de rejuega_flutter