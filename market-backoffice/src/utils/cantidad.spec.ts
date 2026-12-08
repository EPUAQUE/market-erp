import { describe, it, expect } from 'vitest'
import { formatCantidad, minCantidad, stepCantidad } from './cantidad'

const libra = { permiteFraccion: true, unidadAbreviacion: 'lb' }
const unidad = { permiteFraccion: false, unidadAbreviacion: 'u' }

describe('stepCantidad / minCantidad', () => {
  it('permite 4 decimales en productos por peso', () => {
    expect(stepCantidad(libra)).toBe('0.0001')
    expect(minCantidad(libra)).toBe('0.0001')
  })

  it('exige enteros en productos por unidad o sin datos de unidad', () => {
    expect(stepCantidad(unidad)).toBe('1')
    expect(minCantidad(unidad)).toBe('1')
    expect(stepCantidad(undefined)).toBe('1')
  })
})

describe('formatCantidad', () => {
  it('quita ceros sobrantes y agrega la unidad de peso', () => {
    expect(formatCantidad('0.2500', libra)).toBe('0.25 lb')
    expect(formatCantidad('0.0625', libra)).toBe('0.0625 lb')
  })

  it('muestra enteros sin unidad para productos por unidad', () => {
    expect(formatCantidad('2', unidad)).toBe('2')
    expect(formatCantidad('3.0000')).toBe('3')
  })

  it('devuelve — para vacíos', () => {
    expect(formatCantidad(null)).toBe('—')
    expect(formatCantidad('')).toBe('—')
  })
})
