package com.ais.marketbackend.productos.domain.model;

import java.util.Optional;
import java.util.regex.Pattern;

/**
 * Códigos de barras internos para productos que no traen uno (frutas,
 * verduras, pan, artículos sueltos). Usa el rango GS1 de "circulación
 * restringida" — EAN-13 con prefijo {@code 20} — que GS1 nunca asigna a un
 * fabricante: no puede chocar con el código de un producto real. Formato:
 * {@code 20} + consecutivo de 10 dígitos + dígito verificador.
 */
public final class CodigoBarrasInterno {

    public static final String PREFIJO = "20";
    private static final Pattern FORMATO = Pattern.compile("20\\d{11}");
    private static final long MAXIMO = 9_999_999_999L;

    private CodigoBarrasInterno() {
    }

    public static boolean esInterno(String codigo) {
        return codigo != null && FORMATO.matcher(codigo).matches();
    }

    /** Siguiente código libre a partir del mayor código interno existente (o el primero si no hay). */
    public static String siguiente(Optional<String> ultimoExistente) {
        long consecutivo = ultimoExistente
                .filter(CodigoBarrasInterno::esInterno)
                .map(c -> Long.parseLong(c.substring(2, 12)) + 1)
                .orElse(1L);
        if (consecutivo > MAXIMO) {
            throw new IllegalStateException("Se agotó el rango de códigos internos.");
        }
        String sinVerificador = PREFIJO + String.format("%010d", consecutivo);
        return sinVerificador + digitoVerificador(sinVerificador);
    }

    /** Dígito verificador EAN-13 de los primeros 12 dígitos (pesos 1 y 3 alternados). */
    public static int digitoVerificador(String doceDigitos) {
        if (doceDigitos.length() != 12 || !doceDigitos.chars().allMatch(Character::isDigit)) {
            throw new IllegalArgumentException("Se esperaban 12 dígitos: " + doceDigitos);
        }
        int suma = 0;
        for (int i = 0; i < 12; i++) {
            int digito = doceDigitos.charAt(i) - '0';
            suma += (i % 2 == 0) ? digito : digito * 3;
        }
        return (10 - suma % 10) % 10;
    }
}
