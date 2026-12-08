import { ref } from 'vue'

export interface AccionPorConfirmar {
  titulo: string
  mensaje: string
  textoConfirmar: string
  ejecutar: () => Promise<unknown>
}

/**
 * Confirmación para acciones de un clic que no se pueden deshacer (anular venta,
 * recibir compra, anular cuenta). Mientras la acción corre, `ejecutando` queda en
 * true y el diálogo sigue abierto con el botón deshabilitado: así un doble clic
 * no la manda dos veces. Se usa junto con `ConfirmacionDialog.vue`.
 */
export function useConfirmacion() {
  const pendiente = ref<AccionPorConfirmar | null>(null)
  const ejecutando = ref(false)

  function pedir(accion: AccionPorConfirmar) {
    if (ejecutando.value) return
    pendiente.value = accion
  }

  function cancelar() {
    if (ejecutando.value) return
    pendiente.value = null
  }

  async function confirmar() {
    const accion = pendiente.value
    if (!accion || ejecutando.value) return
    ejecutando.value = true
    try {
      await accion.ejecutar()
    } finally {
      ejecutando.value = false
      pendiente.value = null
    }
  }

  return { pendiente, ejecutando, pedir, cancelar, confirmar }
}
