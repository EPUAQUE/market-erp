import { apiClient } from '@/services/http/ApiClient'
import { API_ENDPOINTS } from '@/config/endpoints'
import type { Compra } from '@/types/compra'
import type { Pagina } from '@/types/pagina'

export interface DatosLineaCompra {
  productoId: number
  cantidad: string
  costoUnitario: string
}

class ComprasService {
  listarPorTienda(tiendaId: number, pagina: number, tamano: number, signal?: AbortSignal) {
    return apiClient.get<Pagina<Compra>>(API_ENDPOINTS.compras.porTienda(tiendaId), {
      params: { page: pagina, size: tamano },
      signal,
    })
  }

  crear(tiendaId: number, proveedorId: number, lineas: DatosLineaCompra[], correlationId: string) {
    return apiClient.post<Compra>(API_ENDPOINTS.compras.porTienda(tiendaId), {
      proveedorId,
      lineas,
      correlationId,
    })
  }

  recibir(tiendaId: number, id: number) {
    return apiClient.post<Compra>(API_ENDPOINTS.compras.recibir(tiendaId, id))
  }

  anular(tiendaId: number, id: number) {
    return apiClient.post<Compra>(API_ENDPOINTS.compras.anular(tiendaId, id))
  }
}

export const comprasService = new ComprasService()
