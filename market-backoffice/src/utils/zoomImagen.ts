/** Estado del zoom del visor: desplazamiento (px) y escala, con origen en el centro. */
export interface EstadoZoom {
  escala: number
  x: number
  y: number
}

export const ZOOM_MIN = 1
export const ZOOM_MAX = 5

export const SIN_ZOOM: EstadoZoom = { escala: 1, x: 0, y: 0 }

/**
 * Cambia la escala manteniendo fijo el punto de la imagen que está bajo
 * `punto` (coordenadas relativas al centro del visor) — así la rueda del
 * mouse o el clic acercan "hacia donde apunta" el usuario. La escala se
 * limita a [ZOOM_MIN, ZOOM_MAX]; en 1 vuelve siempre al centro.
 */
export function zoomHaciaPunto(
  actual: EstadoZoom,
  nuevaEscala: number,
  punto: { x: number; y: number },
): EstadoZoom {
  const escala = Math.min(ZOOM_MAX, Math.max(ZOOM_MIN, nuevaEscala))
  if (escala === ZOOM_MIN) return { ...SIN_ZOOM }
  const factor = escala / actual.escala
  return {
    escala,
    x: punto.x - (punto.x - actual.x) * factor,
    y: punto.y - (punto.y - actual.y) * factor,
  }
}
