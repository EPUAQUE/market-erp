import { describe, expect, it } from 'vitest'
import { SIN_ZOOM, ZOOM_MAX, zoomHaciaPunto } from './zoomImagen'

describe('zoomHaciaPunto', () => {
  it('acerca hacia el centro sin desplazar la imagen', () => {
    expect(zoomHaciaPunto(SIN_ZOOM, 2, { x: 0, y: 0 })).toEqual({ escala: 2, x: 0, y: 0 })
  })

  it('mantiene fijo el punto bajo el cursor', () => {
    // Punto de la imagen bajo el cursor = (pantalla - desplazamiento) / escala.
    const actual = { escala: 2, x: 30, y: -10 }
    const cursor = { x: 100, y: -40 }
    const antes = { x: (cursor.x - actual.x) / actual.escala, y: (cursor.y - actual.y) / actual.escala }

    const r = zoomHaciaPunto(actual, 4, cursor)

    expect(r.escala).toBe(4)
    expect((cursor.x - r.x) / r.escala).toBeCloseTo(antes.x)
    expect((cursor.y - r.y) / r.escala).toBeCloseTo(antes.y)
  })

  it('limita la escala máxima y vuelve al centro en 1', () => {
    expect(zoomHaciaPunto(SIN_ZOOM, 50, { x: 0, y: 0 }).escala).toBe(ZOOM_MAX)
    expect(zoomHaciaPunto({ escala: 3, x: 80, y: 20 }, 0.5, { x: 10, y: 10 })).toEqual(SIN_ZOOM)
  })
})
