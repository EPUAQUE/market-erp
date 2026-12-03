<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import { useProductoTiendas } from '@/composables/useProductoTiendas'
import { useFiltrosTabla, type FiltroColumna } from '@/composables/useFiltrosTabla'
import { usePermissionsStore } from '@/stores/permissions.store'
import { tiendasService } from '@/services/tiendas.service'
import { productosService } from '@/services/productos.service'
import { ApiClientError } from '@/services/http/ApiClient'
import { formatCurrency } from '@/utils/money'
import { resolverImagenUrl } from '@/utils/imagenUrl'
import ImagenZoom from '@/components/common/ImagenZoom.vue'
import EstadoBadge from '@/components/common/EstadoBadge.vue'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ActionIcon from '@/components/common/ActionIcon.vue'
import type { Producto, ProductoTienda } from '@/types/producto'
import type { Tienda } from '@/types/tienda'

const route = useRoute()
const productoId = Number(route.params.productoId)

const { items, listLoading, listError, saveLoading, saveError, cargar, asignar, actualizar, alternarEstado } =
  useProductoTiendas(productoId)
const permissions = usePermissionsStore()

const tiendas = ref<Tienda[]>([])
const producto = ref<Producto | null>(null)
const productoLoading = ref(false)
const productoError = ref<string | null>(null)

async function cargarProducto() {
  productoLoading.value = true
  productoError.value = null
  try {
    producto.value = await productosService.obtener(productoId)
  } catch (error) {
    productoError.value = error instanceof ApiClientError ? error.message : 'No se pudo cargar el producto.'
  } finally {
    productoLoading.value = false
  }
}

const showForm = ref(false)
const editingId = ref<number | null>(null)
const form = ref({
  tiendaId: '' as number | '',
  precioVenta: '',
  stockMinimo: '0',
  stockMaximo: '',
  permitirVenta: true,
  permitirIngreso: true,
})

const tiendasDisponibles = computed(() => {
  const asignadas = new Set(items.value.map((pt) => pt.tiendaId))
  return tiendas.value.filter((t) => !asignadas.has(t.id))
})

function nombreTienda(id: number) {
  return tiendas.value.find((t) => t.id === id)?.nombre ?? id
}

const COLUMNAS_FILTRO: FiltroColumna<ProductoTienda>[] = [
  { clave: 'tienda', tipo: 'texto', valor: (pt) => String(nombreTienda(pt.tiendaId)) },
  {
    clave: 'venta',
    tipo: 'opciones',
    valor: (pt) => (pt.permitirVenta ? 'true' : 'false'),
    opciones: [
      { valor: 'true', etiqueta: 'Sí' },
      { valor: 'false', etiqueta: 'No' },
    ],
  },
  {
    clave: 'ingreso',
    tipo: 'opciones',
    valor: (pt) => (pt.permitirIngreso ? 'true' : 'false'),
    opciones: [
      { valor: 'true', etiqueta: 'Sí' },
      { valor: 'false', etiqueta: 'No' },
    ],
  },
  {
    clave: 'estado',
    tipo: 'opciones',
    valor: (pt) => (pt.activo ? 'true' : 'false'),
    opciones: [
      { valor: 'true', etiqueta: 'Activo' },
      { valor: 'false', etiqueta: 'Inactivo' },
    ],
  },
]
const {
  busquedaGlobal,
  filtrosColumna,
  itemsFiltrados: filtrado,
  limpiarFiltros,
  hayFiltrosActivos,
} = useFiltrosTabla(items, COLUMNAS_FILTRO)

const modalTitle = computed(() => (editingId.value !== null ? 'Editar configuración' : 'Asignar a tienda'))

function abrirAsignar() {
  editingId.value = null
  form.value = {
    tiendaId: '',
    precioVenta: '',
    stockMinimo: '0',
    stockMaximo: '',
    permitirVenta: true,
    permitirIngreso: true,
  }
  showForm.value = true
}

function abrirEditar(pt: ProductoTienda) {
  editingId.value = pt.id
  form.value = {
    tiendaId: pt.tiendaId,
    precioVenta: pt.precioVenta,
    stockMinimo: pt.stockMinimo,
    stockMaximo: pt.stockMaximo,
    permitirVenta: pt.permitirVenta,
    permitirIngreso: pt.permitirIngreso,
  }
  showForm.value = true
}

async function onSubmit() {
  const datos = {
    precioVenta: form.value.precioVenta,
    stockMinimo: form.value.stockMinimo,
    stockMaximo: form.value.stockMaximo,
    permitirVenta: form.value.permitirVenta,
    permitirIngreso: form.value.permitirIngreso,
  }
  const ok = editingId.value
    ? await actualizar(editingId.value, datos)
    : await asignar(Number(form.value.tiendaId), datos)
  if (ok) showForm.value = false
}

onMounted(async () => {
  await Promise.all([cargar(), cargarProducto(), tiendasService.listar().then((r) => (tiendas.value = r))])
})

/** URLs de toda la galería del producto, para navegar con flechas en el visor. */
async function cargarGaleria() {
  if (!producto.value) return []
  const imagenes = await productosService.listarImagenes(producto.value.id)
  return imagenes.map((i) => resolverImagenUrl(i.url)).filter((u): u is string => !!u)
}
</script>

<template>
  <div class="mx-auto max-w-4xl space-y-6 p-6">
    <header class="space-y-1">
      <RouterLink to="/productos" class="text-sm text-mk-primary hover:underline">← Productos</RouterLink>
      <h1 class="text-xl font-semibold">Configuración por tienda</h1>
      <p class="text-sm text-mk-text/70">
        Precio, stock y si permite venta/ingreso de inventario en cada tienda.
      </p>
      <div v-if="productoLoading" class="text-sm text-mk-text/60">Cargando producto…</div>
      <p v-else-if="productoError" class="text-sm text-mk-danger" role="alert">{{ productoError }}</p>
      <div v-else-if="producto" class="mk-card mt-2 flex items-center gap-3 p-3">
        <ImagenZoom
          v-if="resolverImagenUrl(producto.imagenUrl)"
          :src="resolverImagenUrl(producto.imagenUrl)!"
          :titulo="producto.nombre"
          :cargar-galeria="cargarGaleria"
          img-class="h-12 w-12 rounded border border-mk-border object-cover"
        />
        <div>
          <p class="font-semibold">{{ producto.nombre }}</p>
          <p class="text-sm text-mk-text/70">Código: {{ producto.codigoInterno }}</p>
        </div>
      </div>
    </header>

    <div class="flex items-center justify-end">
      <button
        v-if="permissions.can('PRODUCTOS_EDITAR')"
        type="button"
        class="mk-btn mk-btn-primary rounded bg-mk-primary px-4 py-2 text-sm font-medium text-white"
        @click="abrirAsignar()"
      >
        Asignar a tienda
      </button>
    </div>

    <ModalDialog v-model="showForm" :title="modalTitle">
      <form class="space-y-3" @submit.prevent="onSubmit">
        <div class="grid gap-3 sm:grid-cols-2">
          <div class="space-y-1">
            <label class="text-sm font-medium">Tienda</label>
            <select
              v-model="form.tiendaId"
              required
              :disabled="editingId !== null"
              class="mk-input w-full rounded border border-mk-border bg-transparent px-3 py-2 disabled:opacity-50"
            >
              <option value="" disabled>Seleccione…</option>
              <option v-for="t in tiendasDisponibles" :key="t.id" :value="t.id">{{ t.nombre }}</option>
            </select>
          </div>
          <div class="space-y-1">
            <label class="text-sm font-medium">Precio de venta</label>
            <input
              v-model="form.precioVenta"
              type="text"
              inputmode="decimal"
              required
              class="mk-input w-full rounded border border-mk-border bg-transparent px-3 py-2"
            />
          </div>
          <div class="space-y-1">
            <label class="text-sm font-medium">Stock mínimo</label>
            <input
              v-model="form.stockMinimo"
              type="text"
              inputmode="decimal"
              required
              class="mk-input w-full rounded border border-mk-border bg-transparent px-3 py-2"
            />
          </div>
          <div class="space-y-1">
            <label class="text-sm font-medium">Stock máximo</label>
            <input
              v-model="form.stockMaximo"
              type="text"
              inputmode="decimal"
              required
              class="mk-input w-full rounded border border-mk-border bg-transparent px-3 py-2"
            />
          </div>
          <div class="flex items-center gap-2">
            <input id="permitirVenta" v-model="form.permitirVenta" type="checkbox" />
            <label for="permitirVenta" class="text-sm">Permite venta</label>
          </div>
          <div class="flex items-center gap-2">
            <input id="permitirIngreso" v-model="form.permitirIngreso" type="checkbox" />
            <label for="permitirIngreso" class="text-sm">Permite ingreso de inventario</label>
          </div>
        </div>
        <p v-if="saveError" class="text-sm text-mk-danger" role="alert">{{ saveError }}</p>
        <div class="flex justify-end gap-2">
          <button
            type="button"
            class="mk-btn mk-btn-ghost rounded px-4 py-2 text-sm"
            @click="showForm = false"
          >
            Cancelar
          </button>
          <button
            type="submit"
            :disabled="saveLoading"
            class="mk-btn mk-btn-primary rounded bg-mk-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
          >
            {{ saveLoading ? 'Guardando…' : editingId ? 'Guardar cambios' : 'Asignar' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <div class="flex items-center gap-2">
      <input
        v-model="busquedaGlobal"
        type="search"
        placeholder="Buscar en todas las columnas…"
        class="mk-input w-full max-w-xs rounded border border-mk-border bg-transparent px-3 py-2"
      />
      <button
        v-if="hayFiltrosActivos"
        type="button"
        class="text-sm text-mk-text/60 hover:underline"
        @click="limpiarFiltros"
      >
        Limpiar filtros
      </button>
    </div>

    <div class="mk-scroll-x overflow-x-auto rounded border border-mk-border">
      <table class="w-full text-left text-sm">
        <thead class="border-b border-mk-border bg-mk-surface">
          <tr>
            <th class="px-4 py-2 font-medium">Tienda</th>
            <th class="px-4 py-2 font-medium">Precio</th>
            <th class="px-4 py-2 font-medium">Stock (min/max)</th>
            <th class="px-4 py-2 font-medium">Venta</th>
            <th class="px-4 py-2 font-medium">Ingreso</th>
            <th class="px-4 py-2 font-medium">Estado</th>
            <th class="px-4 py-2 font-medium">Acciones</th>
          </tr>
          <tr class="border-b border-mk-border bg-mk-surface/50">
            <th class="px-4 py-1.5 font-normal">
              <input
                v-model="filtrosColumna.tienda"
                type="text"
                placeholder="Filtrar…"
                class="mk-input w-full rounded border border-mk-border bg-transparent px-2 py-1 text-xs"
              />
            </th>
            <th class="px-4 py-1.5"></th>
            <th class="px-4 py-1.5"></th>
            <th class="px-4 py-1.5 font-normal">
              <select
                v-model="filtrosColumna.venta"
                class="mk-input w-full rounded border border-mk-border bg-transparent px-2 py-1 text-xs"
              >
                <option value="">Todos</option>
                <option value="true">Sí</option>
                <option value="false">No</option>
              </select>
            </th>
            <th class="px-4 py-1.5 font-normal">
              <select
                v-model="filtrosColumna.ingreso"
                class="mk-input w-full rounded border border-mk-border bg-transparent px-2 py-1 text-xs"
              >
                <option value="">Todos</option>
                <option value="true">Sí</option>
                <option value="false">No</option>
              </select>
            </th>
            <th class="px-4 py-1.5 font-normal">
              <select
                v-model="filtrosColumna.estado"
                class="mk-input w-full rounded border border-mk-border bg-transparent px-2 py-1 text-xs"
              >
                <option value="">Todos</option>
                <option value="true">Activo</option>
                <option value="false">Inactivo</option>
              </select>
            </th>
            <th class="px-4 py-1.5"></th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="listLoading">
            <td colspan="7" class="px-4 py-6 text-center text-mk-text/60">Cargando…</td>
          </tr>
          <tr v-else-if="listError">
            <td colspan="7" class="px-4 py-6 text-center text-mk-danger">{{ listError }}</td>
          </tr>
          <tr v-else-if="filtrado.length === 0">
            <td colspan="7" class="px-4 py-6 text-center text-mk-text/60">Sin configuraciones aún.</td>
          </tr>
          <tr v-for="pt in filtrado" :key="pt.id" class="border-b border-mk-border last:border-0">
            <td class="px-4 py-2">{{ nombreTienda(pt.tiendaId) }}</td>
            <td class="px-4 py-2 fc-num">{{ formatCurrency(pt.precioVenta) }}</td>
            <td class="px-4 py-2 fc-num">{{ pt.stockMinimo }} / {{ pt.stockMaximo }}</td>
            <td class="px-4 py-2">{{ pt.permitirVenta ? 'Sí' : 'No' }}</td>
            <td class="px-4 py-2">{{ pt.permitirIngreso ? 'Sí' : 'No' }}</td>
            <td class="px-4 py-2">
              <EstadoBadge
                :variant="pt.activo ? 'success' : 'neutral'"
                :label="pt.activo ? 'Activo' : 'Inactivo'"
              />
            </td>
            <td class="px-4 py-2 whitespace-nowrap">
              <div class="mk-row-actions">
                <button
                  v-if="permissions.can('PRODUCTOS_EDITAR')"
                  type="button"
                  class="mk-row-btn"
                  title="Editar"
                  @click="abrirEditar(pt)"
                >
                  <ActionIcon name="edit" />
                </button>
                <button
                  v-if="permissions.can('PRODUCTOS_EDITAR')"
                  type="button"
                  class="mk-row-btn"
                  :class="pt.activo ? 'mk-row-btn-danger' : 'mk-row-btn-success'"
                  :title="pt.activo ? 'Desactivar' : 'Activar'"
                  @click="alternarEstado(pt)"
                >
                  <ActionIcon name="power" />
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>
