import type { Producto } from '@/types/producto'

/**
 * Venta por peso: solo los productos cuya unidad permite fracción (p. ej. Libra)
 * aceptan cantidades con decimales, hasta 4 (1 oz = 0.0625 lb). El backend
 * rechaza decimales en el resto (CANTIDAD_FRACCIONARIA_NO_PERMITIDA); estos
 * helpers hacen que el input nativo ya lo impida antes de enviar.
 */
type ProductoConUnidad = Pick<Producto, 'permiteFraccion' | 'unidadAbreviacion'> | null | undefined

/** `step` del input de cantidad. */
export function stepCantidad(producto: ProductoConUnidad): string {
  return producto?.permiteFraccion ? '0.0001' : '1'
}

/** `min` del input de cantidad (siempre mayor que cero). */
export function minCantidad(producto: ProductoConUnidad): string {
  return producto?.permiteFraccion ? '0.0001' : '1'
}

/**
 * Cantidad legible: sin ceros sobrantes ("2.5000" → "2.5") y, si el producto se
 * vende por peso, con su unidad ("0.25 lb").
 */
export function formatCantidad(
  cantidad: string | number | null | undefined,
  producto?: ProductoConUnidad,
): string {
  if (cantidad === null || cantidad === undefined || cantidad === '') return '—'
  const numero = Number(cantidad)
  if (Number.isNaN(numero)) return String(cantidad)
  const texto = String(Number(numero.toFixed(4)))
  return producto?.permiteFraccion && producto.unidadAbreviacion
    ? `${texto} ${producto.unidadAbreviacion}`
    : texto
}

/** Placeholder del input de cantidad: "Cantidad (lb)" para productos por peso. */
export function placeholderCantidad(producto: ProductoConUnidad): string {
  return producto?.permiteFraccion && producto.unidadAbreviacion
    ? `Cantidad (${producto.unidadAbreviacion})`
    : 'Cantidad'
}
