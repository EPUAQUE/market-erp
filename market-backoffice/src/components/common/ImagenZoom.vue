<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { SIN_ZOOM, zoomHaciaPunto, type EstadoZoom } from '@/utils/zoomImagen'

/**
 * Miniatura que, al hacer clic, abre la imagen en grande con zoom: rueda del
 * mouse para acercar hacia el cursor, clic para alternar 2.5x / tamaño
 * original, arrastrar para moverla con zoom, botones +/−/restablecer y Esc o
 * clic fuera de la imagen para cerrar. A diferencia de ModalDialog, cerrar
 * con el fondo o Esc es seguro aquí: no hay datos tecleados que perder.
 *
 * Galería: con `cargarGaleria`, abre al instante con `src` y luego trae las
 * demás fotos del producto; se navega con las flechas (botones o teclado).
 */
const props = withDefaults(
  defineProps<{
    src: string
    /** Clases Tailwind de la miniatura (tamaño, borde, object-cover). */
    imgClass?: string
    titulo?: string
    alt?: string
    /** URLs (ya resueltas) de toda la galería; si falla, se queda con `src`. */
    cargarGaleria?: () => Promise<string[]>
  }>(),
  { imgClass: '', titulo: '', alt: '', cargarGaleria: undefined },
)

const ZOOM_CLIC = 2.5
const PASO_RUEDA = 1.2
const UMBRAL_ARRASTRE_PX = 4

const abierto = ref(false)
const zoom = ref<EstadoZoom>({ ...SIN_ZOOM })
const escenario = ref<HTMLElement | null>(null)
const fotos = ref<string[]>([])
const indice = ref(0)
const fotoActual = computed(() => fotos.value[indice.value] ?? props.src)
let arrastre: { inicioX: number; inicioY: number; x: number; y: number; movido: boolean } | null = null
/** Cuenta las aperturas: la galería que llega tarde de una apertura anterior se descarta. */
let apertura = 0

function abrir() {
  const estaApertura = ++apertura
  zoom.value = { ...SIN_ZOOM }
  fotos.value = [props.src]
  indice.value = 0
  abierto.value = true
  props
    .cargarGaleria?.()
    .then((galeria) => {
      if (!abierto.value || estaApertura !== apertura || galeria.length === 0) return
      fotos.value = galeria
      indice.value = Math.max(0, galeria.indexOf(props.src))
    })
    .catch(() => {
      // Sin galería (error de red, sin permiso): se queda con la principal.
    })
}

function irA(delta: number) {
  const total = fotos.value.length
  if (total < 2) return
  indice.value = (indice.value + delta + total) % total
  zoom.value = { ...SIN_ZOOM }
}

function cerrar() {
  abierto.value = false
  arrastre = null
}

/** Punto del evento relativo al centro del escenario (origen del transform). */
function puntoRelativo(evento: { clientX: number; clientY: number }) {
  const rect = escenario.value?.getBoundingClientRect()
  if (!rect) return { x: 0, y: 0 }
  return { x: evento.clientX - rect.left - rect.width / 2, y: evento.clientY - rect.top - rect.height / 2 }
}

function zoomEn(escala: number, punto = { x: 0, y: 0 }) {
  zoom.value = zoomHaciaPunto(zoom.value, escala, punto)
}

function alRodar(evento: WheelEvent) {
  const factor = evento.deltaY < 0 ? PASO_RUEDA : 1 / PASO_RUEDA
  zoomEn(zoom.value.escala * factor, puntoRelativo(evento))
}

function alPresionar(evento: PointerEvent) {
  arrastre = {
    inicioX: evento.clientX,
    inicioY: evento.clientY,
    x: zoom.value.x,
    y: zoom.value.y,
    movido: false,
  }
  ;(evento.currentTarget as HTMLElement).setPointerCapture(evento.pointerId)
}

function alMover(evento: PointerEvent) {
  if (!arrastre) return
  const dx = evento.clientX - arrastre.inicioX
  const dy = evento.clientY - arrastre.inicioY
  if (!arrastre.movido && Math.hypot(dx, dy) < UMBRAL_ARRASTRE_PX) return
  arrastre.movido = true
  if (zoom.value.escala > 1) {
    zoom.value = { ...zoom.value, x: arrastre.x + dx, y: arrastre.y + dy }
  }
}

function alSoltar(evento: PointerEvent) {
  const fueClic = arrastre !== null && !arrastre.movido
  arrastre = null
  if (!fueClic) return
  if (zoom.value.escala > 1) zoomEn(1)
  else zoomEn(ZOOM_CLIC, puntoRelativo(evento))
}

function cancelarArrastre() {
  arrastre = null
}

function alTeclear(evento: KeyboardEvent) {
  if (evento.key === 'Escape') cerrar()
  else if (evento.key === 'ArrowRight') irA(1)
  else if (evento.key === 'ArrowLeft') irA(-1)
}

watch(abierto, (valor) => {
  if (valor) window.addEventListener('keydown', alTeclear)
  else window.removeEventListener('keydown', alTeclear)
})

onBeforeUnmount(() => window.removeEventListener('keydown', alTeclear))
</script>

<template>
  <button
    type="button"
    class="group relative inline-block shrink-0 cursor-zoom-in"
    title="Ver en grande"
    aria-label="Ver imagen en grande"
    @click="abrir"
  >
    <img :src="props.src" :alt="props.alt" :class="props.imgClass" />
    <span
      class="pointer-events-none absolute bottom-0.5 right-0.5 rounded bg-black/55 p-0.5 text-white opacity-80 group-hover:opacity-100"
      aria-hidden="true"
    >
      <svg class="h-3 w-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
        <circle cx="11" cy="11" r="7" />
        <path d="m20 20-3.5-3.5M11 8v6M8 11h6" stroke-linecap="round" />
      </svg>
    </span>
  </button>

  <Teleport to="body">
    <div
      v-if="abierto"
      class="fixed inset-0 z-[60] flex flex-col bg-black/90"
      role="dialog"
      aria-modal="true"
      :aria-label="props.titulo || 'Imagen ampliada'"
    >
      <div class="flex items-center gap-2 px-4 py-3 text-white">
        <p class="min-w-0 flex-1 truncate text-sm font-semibold">{{ props.titulo }}</p>
        <span v-if="fotos.length > 1" class="mk-num text-xs">{{ indice + 1 }} / {{ fotos.length }}</span>
        <button
          type="button"
          class="rounded-md px-2 py-1 hover:bg-white/15"
          aria-label="Alejar"
          title="Alejar"
          @click="zoomEn(zoom.escala / PASO_RUEDA)"
        >
          −
        </button>
        <span class="mk-num w-12 text-center text-xs">{{ Math.round(zoom.escala * 100) }}%</span>
        <button
          type="button"
          class="rounded-md px-2 py-1 hover:bg-white/15"
          aria-label="Acercar"
          title="Acercar"
          @click="zoomEn(zoom.escala * PASO_RUEDA)"
        >
          +
        </button>
        <button
          type="button"
          class="rounded-md px-2 py-1 text-xs hover:bg-white/15"
          title="Tamaño original"
          @click="zoomEn(1)"
        >
          Restablecer
        </button>
        <button
          type="button"
          class="rounded-md p-1 hover:bg-white/15"
          aria-label="Cerrar"
          title="Cerrar (Esc)"
          @click="cerrar"
        >
          <svg class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="m6 6 12 12M18 6 6 18" stroke-linecap="round" />
          </svg>
        </button>
      </div>
      <div
        ref="escenario"
        class="relative flex min-h-0 flex-1 items-center justify-center overflow-hidden"
        @click.self="cerrar"
        @wheel.prevent="alRodar"
      >
        <button
          v-if="fotos.length > 1"
          type="button"
          class="absolute left-3 top-1/2 z-10 -translate-y-1/2 rounded-full bg-black/50 p-2 text-white hover:bg-black/70"
          aria-label="Foto anterior"
          title="Anterior (←)"
          @click="irA(-1)"
        >
          <svg class="h-6 w-6" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="m15 18-6-6 6-6" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </button>
        <button
          v-if="fotos.length > 1"
          type="button"
          class="absolute right-3 top-1/2 z-10 -translate-y-1/2 rounded-full bg-black/50 p-2 text-white hover:bg-black/70"
          aria-label="Foto siguiente"
          title="Siguiente (→)"
          @click="irA(1)"
        >
          <svg class="h-6 w-6" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="m9 18 6-6-6-6" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </button>
        <img
          :key="fotoActual"
          :src="fotoActual"
          :alt="props.alt"
          draggable="false"
          class="max-h-full max-w-full select-none object-contain"
          :class="zoom.escala > 1 ? 'cursor-grab active:cursor-grabbing' : 'cursor-zoom-in'"
          :style="{
            transform: `translate(${zoom.x}px, ${zoom.y}px) scale(${zoom.escala})`,
            transition: arrastre ? 'none' : 'transform 120ms ease-out',
          }"
          @pointerdown="alPresionar"
          @pointermove="alMover"
          @pointerup="alSoltar"
          @pointercancel="cancelarArrastre"
        />
      </div>
    </div>
  </Teleport>
</template>
