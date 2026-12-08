export type EstadoCuentaPorCobrar = 'PENDIENTE' | 'COBRADA' | 'ANULADA'

/** Un cobro siempre entra por un solo canal (no hay CREDITO ni MIXTO aquí). */
export type MetodoPagoCobro = 'EFECTIVO' | 'TARJETA' | 'TRANSFERENCIA'

export interface Cobro {
  id: number
  fecha: string
  monto: string
  /** `null` en cobros anteriores a que se registrara el canal. */
  metodoPago: MetodoPagoCobro | null
}

export interface CuentaPorCobrar {
  id: number
  ventaId: number
  clienteId: number
  tiendaId: number
  fechaEmision: string
  fechaVencimiento: string
  montoOriginal: string
  saldoPendiente: string
  estado: EstadoCuentaPorCobrar
  cobros: Cobro[]
}
