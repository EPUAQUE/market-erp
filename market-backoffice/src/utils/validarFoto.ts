/** Igual que `app.storage.productos-imagenes-max-bytes` del backend (2MB). */
export const MAX_BYTES_FOTO = 2 * 1024 * 1024

const TIPOS_FOTO = ['image/jpeg', 'image/png', 'image/webp']

/**
 * Revisa la foto antes de subirla, para avisar sin gastar la subida. El backend
 * vuelve a validar (y decide el tipo por el contenido del archivo, no por esto).
 * Devuelve el mensaje de error, o null si la foto se puede subir.
 */
export function errorDeFoto(archivo: { size: number; type: string }): string | null {
  if (!TIPOS_FOTO.includes(archivo.type)) {
    return 'Formato no permitido — use JPG, PNG o WEBP.'
  }
  if (archivo.size > MAX_BYTES_FOTO) {
    return 'La foto pesa más de 2MB — redúzcala antes de subirla.'
  }
  return null
}
