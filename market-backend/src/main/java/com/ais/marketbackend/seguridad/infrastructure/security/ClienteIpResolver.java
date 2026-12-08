package com.ais.marketbackend.seguridad.infrastructure.security;

import jakarta.servlet.http.HttpServletRequest;
import java.net.InetAddress;
import java.net.UnknownHostException;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

/**
 * IP real del cliente para el rate limit de login. Detrás de Caddy,
 * {@code getRemoteAddr()} es siempre la IP del proxy: sin esto todos los usuarios
 * compartían un único bucket "ip:" y cinco intentos fallidos de cualquiera
 * bloqueaban el login de todos.
 *
 * <p>Solo se lee {@code X-Forwarded-For} si la conexión viene de un proxy de
 * {@code app.security.network.trusted-proxies} (IPs o CIDR). Se recorre de derecha a
 * izquierda saltando proxies de confianza; la primera IP que no lo es se toma como
 * cliente. Así un cliente no puede falsificar su IP mandando su propio
 * {@code X-Forwarded-For}: lo que agrega a la izquierda nunca se alcanza mientras
 * el proxy de confianza agregue la IP real a la derecha. Sin proxies configurados
 * se usa {@code getRemoteAddr()} tal cual.
 */
@Component
public class ClienteIpResolver {

    private static final String X_FORWARDED_FOR = "X-Forwarded-For";
    private static final Pattern IP_LITERAL = Pattern.compile(
            "^(\\d{1,3}(\\.\\d{1,3}){3}|[0-9a-fA-F:.]*:[0-9a-fA-F:.]*)$");

    private final List<Rango> proxiesConfiables;

    @Autowired
    public ClienteIpResolver(SeguridadProperties properties) {
        this(properties.network() == null ? List.of() : properties.network().trustedProxies());
    }

    ClienteIpResolver(List<String> proxies) {
        List<Rango> rangos = new ArrayList<>();
        if (proxies != null) {
            for (String proxy : proxies) {
                if (proxy != null && !proxy.isBlank()) {
                    rangos.add(Rango.parsear(proxy.trim()));
                }
            }
        }
        this.proxiesConfiables = List.copyOf(rangos);
    }

    public String resolver(HttpServletRequest request) {
        String remota = request.getRemoteAddr();
        if (proxiesConfiables.isEmpty() || !esConfiable(remota)) {
            return remota;
        }
        String cabecera = request.getHeader(X_FORWARDED_FOR);
        if (cabecera == null || cabecera.isBlank()) {
            return remota;
        }
        String[] saltos = cabecera.split(",");
        for (int i = saltos.length - 1; i >= 0; i--) {
            String ip = saltos[i].trim();
            if (ip.isEmpty() || !IP_LITERAL.matcher(ip).matches()) {
                // Valor ilegible: no se puede seguir confiando en lo que hay a su izquierda.
                return remota;
            }
            if (!esConfiable(ip)) {
                return ip;
            }
        }
        return remota;
    }

    private boolean esConfiable(String ip) {
        byte[] bytes = aBytes(ip);
        if (bytes == null) {
            return false;
        }
        for (Rango rango : proxiesConfiables) {
            if (rango.contiene(bytes)) {
                return true;
            }
        }
        return false;
    }

    /** Solo literales IP: nunca resuelve nombres por DNS. */
    private static byte[] aBytes(String ip) {
        if (ip == null || !IP_LITERAL.matcher(ip).matches()) {
            return null;
        }
        try {
            return InetAddress.getByName(ip).getAddress();
        } catch (UnknownHostException e) {
            return null;
        }
    }

    private record Rango(byte[] red, int prefijo) {

        static Rango parsear(String texto) {
            String[] partes = texto.split("/", 2);
            byte[] red = aBytes(partes[0]);
            if (red == null) {
                throw new IllegalArgumentException("trusted-proxies: IP inválida '" + texto + "'");
            }
            int prefijo = red.length * 8;
            if (partes.length == 2) {
                try {
                    prefijo = Integer.parseInt(partes[1]);
                } catch (NumberFormatException e) {
                    throw new IllegalArgumentException("trusted-proxies: prefijo inválido '" + texto + "'");
                }
                if (prefijo < 0 || prefijo > red.length * 8) {
                    throw new IllegalArgumentException("trusted-proxies: prefijo inválido '" + texto + "'");
                }
            }
            return new Rango(red, prefijo);
        }

        boolean contiene(byte[] ip) {
            if (ip.length != red.length) {
                return false;
            }
            int bytesCompletos = prefijo / 8;
            for (int i = 0; i < bytesCompletos; i++) {
                if (ip[i] != red[i]) {
                    return false;
                }
            }
            int bitsRestantes = prefijo % 8;
            if (bitsRestantes == 0) {
                return true;
            }
            int mascara = (0xFF << (8 - bitsRestantes)) & 0xFF;
            return (ip[bytesCompletos] & mascara) == (red[bytesCompletos] & mascara);
        }
    }
}
