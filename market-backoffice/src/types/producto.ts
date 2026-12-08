export interface Producto {
  id: number
  codigoInterno: string
  codigoBarras: string | null
  nombre: string
  descripcion: string | null
  descripcionCorta: string | null
  categoriaId: number
  marcaId: number
  unidadMedidaId: number
  imagenUrl: string | null
  activo: boolean
  /** Abreviación de la unidad de medida (p. ej. "lb"); ausente en backends viejos. */
  unidadAbreviacion?: string | null
  /** Si el producto se vende por peso y admite cantidades con decimales. */
  permiteFraccion?: boolean
}

/**
 * Foto de la galería del producto. La principal (= `Producto.imagenUrl`) va
 * primero con `principal: true` e `id: null`; las adicionales traen su id.
 */
export interface ImagenProducto {
  id: number | null
  url: string
  principal: boolean
}

/** Máximo de fotos por producto, principal incluida (igual que el backend). */
export const MAX_FOTOS_POR_PRODUCTO = 6

export interface ImportacionProductosFilaError {
  fila: number
  codigoInterno: string
  motivo: string
}

export interface ImportacionProductosResultado {
  totalFilas: number
  creados: number
  omitidos: number
  errores: ImportacionProductosFilaError[]
}

export interface ProductoTienda {
  id: number
  productoId: number
  tiendaId: number
  precioVenta: string
  stockMinimo: string
  stockMaximo: string
  permitirVenta: boolean
  permitirIngreso: boolean
  activo: boolean
}
