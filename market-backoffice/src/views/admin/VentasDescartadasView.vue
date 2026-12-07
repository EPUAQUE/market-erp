<script setup lang="ts">
import { onMounted, ref, watch } from 'vue'
import { useVentasDescartadas } from '@/composables/useVentasDescartadas'
import { useTiendas } from '@/composables/useTiendas'
import { formatFechaHora } from '@/utils/fecha'
import PaginacionTabla from '@/components/common/PaginacionTabla.vue'

const { items, listLoading, listError, pagina, tamano, totalElementos, totalPaginas, cargar } =
  useVentasDescartadas()
const { items: tiendas, cargar: cargarTiendas } = useTiendas()

const tiendaId = ref<number | null>(null)

watch(tiendaId, (id) => {
  pagina.value = 1
  if (id !== null) cargar(id)
})
watch(tamano, () => {
  pagina.value = 1
})
watch([pagina, tamano], () => {
  if (tiendaId.value !== null) cargar(tiendaId.value)
})

onMounted(async () => {
  await cargarTiendas()
  if (tiendas.value.length > 0) tiendaId.value = tiendas.value[0].id
})
</script>

<template>
  <div class="w-full space-y-6 p-6">
    <header class="space-y-1">
      <h1 class="text-xl font-semibold">Ventas descartadas</h1>
      <p class="text-sm text-mk-text/70">
        Ventas hechas en la app sin conexión que no se pudieron sincronizar y alguien descartó. No llegaron a
        registrarse: no descontaron inventario ni entraron a caja.
      </p>
    </header>

    <select
      v-model="tiendaId"
      class="mk-input rounded border border-mk-border bg-transparent px-3 py-2 text-sm"
    >
      <option v-for="tienda in tiendas" :key="tienda.id" :value="tienda.id">{{ tienda.nombre }}</option>
    </select>

    <div class="mk-scroll-x overflow-x-auto rounded border border-mk-border">
      <table class="w-full text-left text-sm">
        <thead class="border-b border-mk-border bg-mk-surface">
          <tr>
            <th class="px-4 py-2 font-medium">Registrada</th>
            <th class="px-4 py-2 font-medium">Usuario</th>
            <th class="px-4 py-2 font-medium">Detalle</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="listLoading">
            <td colspan="3" class="px-4 py-6 text-center text-mk-text/60">Cargando…</td>
          </tr>
          <tr v-else-if="listError">
            <td colspan="3" class="px-4 py-6 text-center text-mk-danger">{{ listError }}</td>
          </tr>
          <tr v-else-if="items.length === 0">
            <td colspan="3" class="px-4 py-6 text-center text-mk-text/60">Sin ventas descartadas.</td>
          </tr>
          <tr
            v-for="evento in items"
            :key="evento.id"
            class="border-b border-mk-border align-top last:border-0"
          >
            <td class="whitespace-nowrap px-4 py-2">{{ formatFechaHora(evento.fecha) }}</td>
            <td class="whitespace-nowrap px-4 py-2">{{ evento.actorUsername ?? '—' }}</td>
            <td class="px-4 py-2">{{ evento.detalle }}</td>
          </tr>
        </tbody>
      </table>
    </div>

    <div class="flex items-center justify-between text-sm text-mk-text/70">
      <select v-model.number="tamano" class="rounded border border-mk-border bg-transparent px-2 py-1">
        <option :value="10">10 / página</option>
        <option :value="25">25 / página</option>
        <option :value="50">50 / página</option>
        <option :value="100">100 / página</option>
      </select>
      <div class="flex items-center gap-3">
        <span>{{ totalElementos }} en total</span>
        <PaginacionTabla v-model:pagina="pagina" :total-paginas="totalPaginas" />
      </div>
    </div>
  </div>
</template>
