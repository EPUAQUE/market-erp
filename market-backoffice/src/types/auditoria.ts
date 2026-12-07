/** Fila de `GET /api/v1/auditoria/...` (`AuditEventResponse` en el backend). */
export interface EventoAuditoria {
  id: number
  fecha: string
  actorId: number | null
  actorUsername: string | null
  tiendaId: number | null
  accion: string
  entidad: string
  entidadId: string | null
  resultado: 'EXITO' | 'FALLO'
  correlationId: string | null
  detalle: string | null
}

/** Acción con la que el backend registra una venta offline que la app descartó sin sincronizar. */
export const ACCION_VENTA_OFFLINE_DESCARTADA = 'VENTA_OFFLINE_DESCARTADA'
