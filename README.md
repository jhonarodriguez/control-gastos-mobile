# Control Gastos Mobile

App Flutter (Android/iOS) enfocada en funcionalidad actual del sistema, consumiendo el server Python existente.

## Endpoints usados

- `GET /api/config`
- `POST /api/config`
- `POST /api/sync-drive`
- `GET /api/bot/health`
- `POST /api/bot/message`

## Configuracion de API

Por defecto la app usa:

- Android emulador: `http://10.0.2.2:8080`
- Resto de plataformas: `http://localhost:8080`

Puedes cambiarla con:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Notas:

- En Android emulador usa `10.0.2.2`.
- En dispositivo fisico usa la IP local de tu PC.

## Estado de esta fase

- Prioridad: funcionalidad actual.
- Tests: aplazados para la siguiente fase.

## Pantallas implementadas

- Dashboard
- Mi Sueldo + Ingresos extra
- Saldo bancario
- Gastos fijos
- Deudas
- Categorias
- Retiros y MOVII
- Cierre y creacion de mes
- Sincronizacion
- Bot de gastos (chat)

## Como ejecutar (cuando Flutter SDK este instalado)

```bash
cd control-gastos-mobile
flutter create .
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

Si usas Android emulador:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```
