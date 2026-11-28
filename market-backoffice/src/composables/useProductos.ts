import { ref } from 'vue'
import { productosService, type DatosProducto } from '@/services/productos.service'
import { ApiClientError } from '@/services/http/ApiClient'
import type { ImportacionProductosResultado, Producto } from '@/types/producto'

/**
 * `tamano` por defecto es grande a propósito: además de `ProductosView` (que
 * lo pisa con su propio selector 10/25/50/100), este composable lo usan
 * `VentasView`/`TrasladosView` solo como fuente de un `<select>` de producto —
 * necesitan el catálogo completo, no una página de 10.
 */
const TAMANO_CATALOGO_COMPLETO = 5000

export function useProductos() {
  const items = ref<Producto[]>([])
  const listLoading = ref(false)
  const listError = ref<string | null>(null)
  const saveLoading = ref(false)
  const saveError = ref<string | null>(null)
  const importarLoading = ref(false)
  const importarError = ref<string | null>(null)

  const pagina = ref(1)
  const tamano = ref(TAMANO_CATALOGO_COMPLETO)
  const totalElementos = ref(0)
  const totalPaginas = ref(1)

  let cargarController: AbortController | null = null

  async function cargar() {
    cargarController?.abort()
    const controller = new AbortController()
    cargarController = controller
    listLoading.value = true
    listError.value = null
    try {
      const resultado = await productosService.listar(pagina.value - 1, tamano.value, controller.signal)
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

  /** Devuelve el id del producto creado (o null si falló) — lo necesita ProductosView para subir la imagen justo después. */
  async function crear(codigoInterno: string, datos: DatosProducto): Promise<number | null> {
    saveLoading.value = true
    saveError.value = null
    try {
      const creado = await productosService.crear(codigoInterno, datos)
      await cargar()
      return creado.id
    } catch (error) {
      saveError.value = error instanceof ApiClientError ? error.message : 'No se pudo crear el producto.'
      return null
    } finally {
      saveLoading.value = false
    }
  }

  async function actualizar(id: number, datos: DatosProducto): Promise<boolean> {
    saveLoading.value = true
    saveError.value = null
    try {
      const actualizado = await productosService.actualizar(id, datos)
      items.value = items.value.map((p) => (p.id === id ? actualizado : p))
      return true
    } catch (error) {
      saveError.value = error instanceof ApiClientError ? error.message : 'No se pudo actualizar el producto.'
      return false
    } finally {
      saveLoading.value = false
    }
  }

  async function subirImagen(id: number, archivo: File): Promise<boolean> {
    saveLoading.value = true
    saveError.value = null
    try {
      const actualizado = await productosService.subirImagen(id, archivo)
      items.value = items.value.map((p) => (p.id === id ? actualizado : p))
      return true
    } catch (error) {
      saveError.value = error instanceof ApiClientError ? error.message : 'No se pudo subir la imagen.'
      return false
    } finally {
      saveLoading.value = false
    }
  }

  /** Devuelve el resultado (aunque haya errores fila a fila) o null si la petición completa falló. */
  async function importar(archivo: File): Promise<ImportacionProductosResultado | null> {
    importarLoading.value = true
    importarError.value = null
    try {
      const resultado = await productosService.importar(archivo)
      if (resultado.creados > 0) await cargar()
      return resultado
    } catch (error) {
      importarError.value =
        error instanceof ApiClientError ? error.message : 'No se pudo importar el archivo.'
      return null
    } finally {
      importarLoading.value = false
    }
  }

  async function alternarEstado(producto: Producto) {
    try {
      if (producto.activo) {
        await productosService.desactivar(producto.id)
        producto.activo = false
      } else {
        await productosService.activar(producto.id)
        producto.activo = true
      }
    } catch (error) {
      listError.value = error instanceof ApiClientError ? error.message : 'No se pudo cambiar el estado.'
    }
  }

  return {
    items,
    listLoading,
    listError,
    saveLoading,
    saveError,
    importarLoading,
    importarError,
    pagina,
    tamano,
    totalElementos,
    totalPaginas,
    cargar,
    crear,
    actualizar,
    subirImagen,
    importar,
    alternarEstado,
  }
}
