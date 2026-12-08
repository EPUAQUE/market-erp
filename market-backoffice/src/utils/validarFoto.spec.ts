import { describe, expect, it } from 'vitest'
import { errorDeFoto, MAX_BYTES_FOTO } from './validarFoto'

describe('errorDeFoto', () => {
  it('acepta JPG, PNG y WEBP de hasta 2MB', () => {
    expect(errorDeFoto({ size: MAX_BYTES_FOTO, type: 'image/jpeg' })).toBeNull()
    expect(errorDeFoto({ size: 10, type: 'image/png' })).toBeNull()
    expect(errorDeFoto({ size: 10, type: 'image/webp' })).toBeNull()
  })

  it('rechaza otros formatos', () => {
    expect(errorDeFoto({ size: 10, type: 'image/gif' })).toMatch(/Formato no permitido/)
    expect(errorDeFoto({ size: 10, type: '' })).toMatch(/Formato no permitido/)
  })

  it('rechaza fotos de más de 2MB', () => {
    expect(errorDeFoto({ size: MAX_BYTES_FOTO + 1, type: 'image/jpeg' })).toMatch(/2MB/)
  })
})
