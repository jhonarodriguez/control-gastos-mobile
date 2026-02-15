# Compatibilidad API Python

La app mobile consume exactamente estos endpoints del server actual:

1. `GET /api/config`
   - Carga toda la configuracion vigente.
2. `POST /api/config`
   - Persiste la configuracion completa.
3. `POST /api/sync-drive`
   - Ejecuta sync integral con Google Drive y devuelve estado.

## Estrategia usada

- La app trabaja sobre un `config` completo (mismo contrato JSON de la web actual).
- Cada modulo modifica su segmento del `config`.
- Al guardar, se envia nuevamente el documento completo por `POST /api/config`.
- El modulo de sincronizacion dispara `POST /api/sync-drive`.

## Campos clave mantenidos

- `sueldo.valor_fijo`
- `presupuesto_variables`
- `gastos_fijos`
- `deudas_fijas`
- `categorias_gastos`
- `saldo_bancario`
- `historial_saldos.saldos_mensuales[YYYY-MM]`
- `flujos_efectivo.retiro_efectivo_items`
- `flujos_efectivo.movii_items`
