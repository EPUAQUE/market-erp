import { ref } from 'vue'
import { auditoriaService } from '@/services/auditoria.service'
import { ApiClientError } from '@/services/http/ApiClient'
import { ACCION_VENTA_OFFLINE_DESCARTADA, type EventoAuditoria } from '@/types/auditoria'

/**
 * Ventas creadas sin conexión en la app que alguien descartó sin llegar a
 * sincronizarlas. Nunca existieron en el backend: solo quedan como evento de
 * auditoría (por eso exige `AUDITORIA_VER`, no `VENTAS_VER`).
 */
export function useVentasDescartadas() {
  const items = ref<EventoAuditoria[]>([])
  const listLoading = ref(false)
  const listError = ref<string | null>(null)

  const pagina = ref(1)
  const tamano = ref(25)
  const totalElementos = ref(0)
  const totalPaginas = ref(1)

  let cargarController: AbortController | null = null

  async function cargar(tiendaId: number) {
    cargarController?.abort()
    const controller = new AbortController()
    cargarController = controller
    listLoading.value = true
    listError.value = null
    try {
      const resultado = await auditoriaService.listarPorTienda(
        tiendaId,
        ACCION_VENTA_OFFLINE_DESCARTADA,
        pagina.value - 1,
        tamano.value,
        controller.signal,
      )
      if (controller.signal.aborted) return
      items.value = resultado.contenido
      totalElementos.value = resultado.totalElementos
      totalPaginas.value = resultado.totalPaginas
    } catch (error) {
      if (error instanceof ApiClientError && error.isCanceled) return
      listError.value = error instanceof ApiClientError ? error.message : 'No se pudo cargar la lista.'
    } finally {
      if (cargarController === controller) listLoading.value = false
    }
  }

  return { items, listLoading, listError, pagina, tamano, totalElementos, totalPaginas, cargar }
}
