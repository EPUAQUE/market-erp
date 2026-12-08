export type EstadoUnidadMedida = 'ACTIVA' | 'INACTIVA'

export interface UnidadMedida {
  id: number
  nombre: string
  abreviacion: string
  estado: EstadoUnidadMedida
  /**
   * Si los productos con esta unidad se venden por peso y admiten cantidades
   * con decimales (p. ej. Libra: 0.25 lb). Opcional mientras haya backends sin
   * el campo: ausente equivale a `false`.
   */
  permiteFraccion?: boolean
}
