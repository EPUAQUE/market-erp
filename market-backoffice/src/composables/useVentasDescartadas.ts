import { ref } from 'vue'
import { ventasDescartadasService } from '@/services/ventasDescartadas.service'
import { ApiClientError } from '@/services/http/ApiClient'
import type { VentaDescartada } from '@/types/ventaDescartada'

/**
 * Ventas creadas sin conexión en la app que alguien descartó sin llegar a
 * sincronizarlas. Nunca existieron en el backend: solo queda su registro
 * (permiso `VENTAS_DESCARTADAS_VER`, que también tienen los encargados).
 */
export function useVentasDescartadas() {
  const items = ref<VentaDescartada[]>([])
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
      const resultado = await ventasDescartadasService.listarPorTienda(
        tiendaId,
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
