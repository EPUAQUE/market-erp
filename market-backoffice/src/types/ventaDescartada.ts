/**
 * Venta hecha en la app sin conexión que alguien descartó sin sincronizar
 * (`GET /api/v1/ventas/tiendas/{id}/descartadas-offline`). Nunca existió como
 * venta en el backend: solo queda este registro.
 */
export interface VentaDescartada {
  id: number
  fecha: string
  usuario: string | null
  correlationId: string | null
  detalle: string | null
}
