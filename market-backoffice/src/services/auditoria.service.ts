import { apiClient } from '@/services/http/ApiClient'
import { API_ENDPOINTS } from '@/config/endpoints'
import type { EventoAuditoria } from '@/types/auditoria'
import type { Pagina } from '@/types/pagina'

class AuditoriaService {
  listarPorTienda(tiendaId: number, accion: string, pagina: number, tamano: number, signal?: AbortSignal) {
    return apiClient.get<Pagina<EventoAuditoria>>(API_ENDPOINTS.auditoria.porTienda(tiendaId), {
      params: { accion, page: pagina, size: tamano },
      signal,
    })
  }
}

export const auditoriaService = new AuditoriaService()
