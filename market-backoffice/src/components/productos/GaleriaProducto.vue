<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import ImagenZoom from '@/components/common/ImagenZoom.vue'
import { productosService } from '@/services/productos.service'
import { resolverImagenUrl } from '@/utils/imagenUrl'
import { errorDeFoto } from '@/utils/validarFoto'
import { MAX_FOTOS_POR_PRODUCTO, type ImagenProducto } from '@/types/producto'

/**
 * Administra las fotos de un producto YA guardado: ver (con zoom y flechas),
 * agregar, quitar y elegir la principal. Cada acción se aplica al instante en
 * el backend (no espera al "Guardar" del formulario) y avisa con `cambio` la
 * nueva URL principal — el formulario la reenvía en `imagenUrl` al guardar, o
 * el PUT de producto pisaría la principal con la anterior.
 */
const props = defineProps<{
  productoId: number
  titulo: string
  puedeEditar: boolean
}>()

const emit = defineEmits<{
  (e: 'cambio', principalUrl: string | null): void
  /** true mientras una acción de la galería está en curso: el formulario no debe guardar. */
  (e: 'ocupada', ocupada: boolean): void
}>()

const imagenes = ref<ImagenProducto[]>([])
const cargando = ref(false)
const trabajando = ref(false)
// Mientras la galería cambia la principal, un "Guardar" del formulario mandaría la
// URL vieja en imagenUrl y pisaría la nueva: el formulario se bloquea hasta que termine.
watch(trabajando, (valor) => emit('ocupada', valor))
const error = ref<string | null>(null)
/** Índice de la foto con "¿Quitar?" abierto (confirmación en línea). */
const confirmandoQuitar = ref<number | null>(null)

const hayCupo = computed(() => imagenes.value.length < MAX_FOTOS_POR_PRODUCTO)
const urlsResueltas = computed(() =>
  imagenes.value.map((i) => resolverImagenUrl(i.url)).filter((u): u is string => !!u),
)

/** Para el visor: navegar entre las fotos ya cargadas, sin otra petición. */
function galeriaActual() {
  return Promise.resolve(urlsResueltas.value)
}

function mensajeError(e: unknown, porDefecto: string) {
  return e instanceof Error && e.message ? e.message : porDefecto
}

async function ejecutar(accion: () => Promise<ImagenProducto[]>, porDefecto: string) {
  trabajando.value = true
  error.value = null
  confirmandoQuitar.value = null
  try {
    imagenes.value = await accion()
    emit('cambio', imagenes.value[0]?.url ?? null)
  } catch (e) {
    error.value = mensajeError(e, porDefecto)
  } finally {
    trabajando.value = false
  }
}

function onArchivo(event: Event) {
  const input = event.target as HTMLInputElement
  const archivo = input.files?.[0]
  input.value = ''
  if (!archivo) return
  const invalida = errorDeFoto(archivo)
  if (invalida) {
    error.value = invalida
    return
  }
  void ejecutar(
    () => productosService.agregarImagen(props.productoId, archivo),
    'No se pudo agregar la foto.',
  )
}

function quitar(imagen: ImagenProducto) {
  void ejecutar(() => productosService.eliminarImagen(props.productoId, imagen), 'No se pudo quitar la foto.')
}

function hacerPrincipal(imagen: ImagenProducto) {
  if (imagen.id === null) return
  const imagenId = imagen.id
  void ejecutar(
    () => productosService.hacerImagenPrincipal(props.productoId, imagenId),
    'No se pudo cambiar la foto principal.',
  )
}

onMounted(async () => {
  cargando.value = true
  try {
    imagenes.value = await productosService.listarImagenes(props.productoId)
  } catch (e) {
    error.value = mensajeError(e, 'No se pudieron cargar las fotos.')
  } finally {
    cargando.value = false
  }
})
</script>

<template>
  <div class="space-y-2">
    <div class="flex items-center justify-between">
      <label class="text-sm font-medium">Fotos</label>
      <span class="text-xs text-mk-text/60">{{ imagenes.length }} de {{ MAX_FOTOS_POR_PRODUCTO }}</span>
    </div>
    <p v-if="cargando" class="text-sm text-mk-text/60">Cargando fotos…</p>
    <p v-else-if="imagenes.length === 0" class="text-sm text-mk-text/60">Este producto no tiene fotos.</p>
    <div v-else class="flex flex-wrap gap-3">
      <div
        v-for="(imagen, i) in imagenes"
        :key="imagen.id ?? 'principal'"
        class="flex w-24 flex-col items-center gap-1"
      >
        <ImagenZoom
          v-if="resolverImagenUrl(imagen.url)"
          :src="resolverImagenUrl(imagen.url)!"
          :titulo="props.titulo"
          :cargar-galeria="galeriaActual"
          img-class="h-20 w-20 rounded border border-mk-border object-cover"
        />
        <span v-if="imagen.principal" class="mk-badge mk-badge-success text-[10px]">Principal</span>
        <template v-if="props.puedeEditar">
          <button
            v-if="!imagen.principal"
            type="button"
            class="text-xs text-mk-primary hover:underline disabled:opacity-50"
            :disabled="trabajando"
            @click="hacerPrincipal(imagen)"
          >
            Hacer principal
          </button>
          <div v-if="confirmandoQuitar === i" class="flex gap-2 text-xs">
            <button
              type="button"
              class="font-semibold text-mk-danger hover:underline"
              :disabled="trabajando"
              @click="quitar(imagen)"
            >
              Quitar
            </button>
            <button type="button" class="hover:underline" @click="confirmandoQuitar = null">No</button>
          </div>
          <button
            v-else
            type="button"
            class="text-xs text-mk-text/60 hover:text-mk-danger hover:underline disabled:opacity-50"
            :disabled="trabajando"
            @click="confirmandoQuitar = i"
          >
            Quitar…
          </button>
        </template>
      </div>
    </div>
    <div v-if="props.puedeEditar && hayCupo" class="space-y-1">
      <input
        type="file"
        accept="image/jpeg,image/png,image/webp"
        class="mk-input w-full rounded border border-mk-border bg-transparent px-3 py-2 text-sm"
        :disabled="trabajando"
        aria-label="Agregar foto"
        @change="onArchivo"
      />
      <p class="text-xs text-mk-text/60">
        Agregar foto: JPG, PNG o WEBP — máximo 2MB. Se guarda al instante; la primera es la que se ve en el
        POS.
      </p>
    </div>
    <p v-if="trabajando" class="text-xs text-mk-text/60">Guardando…</p>
    <p v-if="error" class="text-sm text-mk-danger" role="alert">{{ error }}</p>
  </div>
</template>
