import { describe, it, expect, vi, beforeEach } from 'vitest'
import type { CuentaPorCobrar } from '@/types/cuentaPorCobrar'

vi.mock('@/services/cuentasPorCobrar.service', () => ({
  cuentasPorCobrarService: {
    listarPorTienda: vi.fn(),
    registrarCobro: vi.fn(),
    anular: vi.fn(),
  },
}))

const { cuentasPorCobrarService } = await import('@/services/cuentasPorCobrar.service')
const { useCuentasPorCobrar } = await import('./useCuentasPorCobrar')

const cuenta: CuentaPorCobrar = {
  id: 9,
  ventaId: 3,
  clienteId: 2,
  tiendaId: 1,
  fechaEmision: '2026-01-01T00:00:00Z',
  fechaVencimiento: '2026-01-31T00:00:00Z',
  montoOriginal: '100.00',
  saldoPendiente: '100.00',
  estado: 'PENDIENTE',
  cobros: [],
}

describe('useCuentasPorCobrar', () => {
  beforeEach(() => {
    vi.mocked(cuentasPorCobrarService.registrarCobro).mockReset()
    vi.mocked(cuentasPorCobrarService.listarPorTienda).mockReset()
  })

  it('registrarCobro envía método y clave de idempotencia', async () => {
    vi.mocked(cuentasPorCobrarService.registrarCobro).mockResolvedValue(cuenta)
    const { registrarCobro } = useCuentasPorCobrar()

    const ok = await registrarCobro(1, cuenta, '30.00', 'TARJETA', 'k1')

    expect(ok).toBe(true)
    expect(cuentasPorCobrarService.registrarCobro).toHaveBeenCalledWith(1, 9, '30.00', 'TARJETA', 'k1')
  })

  it('un doble clic mientras el primer cobro sigue en curso no manda otro', async () => {
    let resolver: (c: CuentaPorCobrar) => void = () => {}
    vi.mocked(cuentasPorCobrarService.registrarCobro).mockReturnValue(
      new Promise((r) => {
        resolver = r
      }),
    )
    const { registrarCobro, enviando } = useCuentasPorCobrar()

    const primero = registrarCobro(1, cuenta, '30.00', 'EFECTIVO', 'k1')
    expect(enviando.value).toBe(true)
    const segundo = await registrarCobro(1, cuenta, '30.00', 'EFECTIVO', 'k1')
    resolver(cuenta)

    expect(segundo).toBe(false)
    expect(await primero).toBe(true)
    expect(cuentasPorCobrarService.registrarCobro).toHaveBeenCalledTimes(1)
    expect(enviando.value).toBe(false)
  })
})
