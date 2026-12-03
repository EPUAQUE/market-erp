<script setup lang="ts">
import { onBeforeUnmount, ref, watch } from 'vue'
import { SIN_ZOOM, zoomHaciaPunto, type EstadoZoom } from '@/utils/zoomImagen'

/**
 * Miniatura que, al hacer clic, abre la imagen en grande con zoom: rueda del
 * mouse para acercar hacia el cursor, clic para alternar 2.5x / tamaño
 * original, arrastrar para moverla con zoom, botones +/−/restablecer y Esc o
 * clic fuera de la imagen para cerrar. A diferencia de ModalDialog, cerrar
 * con el fondo o Esc es seguro aquí: no hay datos tecleados que perder.
 */
const props = withDefaults(
  defineProps<{
    src: string
    /** Clases Tailwind de la miniatura (tamaño, borde, object-cover). */
    imgClass?: string
    titulo?: string
    alt?: string
  }>(),
  { imgClass: '', titulo: '', alt: '' },
)

const ZOOM_CLIC = 2.5
const PASO_RUEDA = 1.2
const UMBRAL_ARRASTRE_PX = 4

const abierto = ref(false)
const zoom = ref<EstadoZoom>({ ...SIN_ZOOM })
const escenario = ref<HTMLElement | null>(null)
let arrastre: { inicioX: number; inicioY: number; x: number; y: number; movido: boolean } | null = null

function abrir() {
  zoom.value = { ...SIN_ZOOM }
  abierto.value = true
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
        <img
          :src="props.src"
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
