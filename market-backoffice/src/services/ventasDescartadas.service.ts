import { apiClient } from '@/services/http/ApiClient'
import { API_ENDPOINTS } from '@/config/endpoints'
import type { VentaDescartada } from '@/types/ventaDescartada'
import type { Pagina } from '@/types/pagina'

class VentasDescartadasService {
  listarPorTienda(tiendaId: number, pagina: number, tamano: number, signal?: AbortSignal) {
    return apiClient.get<Pagina<VentaDescartada>>(API_ENDPOINTS.ventasDescartadas.porTienda(tiendaId), {
      params: { page: pagina, size: tamano },
      signal,
    })
  }
}

export const ventasDescartadasService = new VentasDescartadasService()
