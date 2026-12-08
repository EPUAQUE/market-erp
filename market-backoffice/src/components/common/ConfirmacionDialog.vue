<script setup lang="ts">
import { computed } from 'vue'
import ModalDialog from '@/components/common/ModalDialog.vue'
import type { AccionPorConfirmar } from '@/composables/useConfirmacion'

const props = defineProps<{
  accion: AccionPorConfirmar | null
  ejecutando: boolean
}>()

const emit = defineEmits<{ (e: 'confirmar'): void; (e: 'cancelar'): void }>()

const abierto = computed({
  get: () => props.accion !== null,
  set: (valor: boolean) => {
    if (!valor) emit('cancelar')
  },
})
</script>

<template>
  <ModalDialog v-model="abierto" :title="accion?.titulo ?? ''">
    <p class="text-sm text-mk-text">{{ accion?.mensaje }}</p>
    <div class="mt-5 flex justify-end gap-2">
      <button
        type="button"
        class="mk-btn rounded border border-mk-border px-4 py-2 text-sm"
        :disabled="ejecutando"
        @click="emit('cancelar')"
      >
        Cancelar
      </button>
      <button
        type="button"
        class="mk-btn mk-btn-primary rounded bg-mk-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-60"
        :disabled="ejecutando"
        @click="emit('confirmar')"
      >
        {{ ejecutando ? 'Procesando…' : accion?.textoConfirmar }}
      </button>
    </div>
  </ModalDialog>
</template>
