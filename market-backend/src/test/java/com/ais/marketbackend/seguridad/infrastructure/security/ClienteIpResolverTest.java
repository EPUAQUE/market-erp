package com.ais.marketbackend.seguridad.infrastructure.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;

class ClienteIpResolverTest {

    private static MockHttpServletRequest request(String remota, String xff) {
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setRemoteAddr(remota);
        if (xff != null) {
            request.addHeader("X-Forwarded-For", xff);
        }
        return request;
    }

    @Test
    void sinProxiesConfiguradosIgnoraLaCabecera() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of());
        assertThat(resolver.resolver(request("172.18.0.5", "200.1.1.1"))).isEqualTo("172.18.0.5");
    }

    @Test
    void detrasDeProxyConfiableUsaLaIpDelCliente() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("172.16.0.0/12"));
        assertThat(resolver.resolver(request("172.18.0.5", "200.1.1.1"))).isEqualTo("200.1.1.1");
    }

    @Test
    void clientesDistintosDetrasDelMismoProxyTienenIpsDistintas() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("172.16.0.0/12"));
        assertThat(resolver.resolver(request("172.18.0.5", "200.1.1.1")))
                .isNotEqualTo(resolver.resolver(request("172.18.0.5", "200.1.1.2")));
    }

    @Test
    void unaCabeceraFalsificadaPorElClienteNoReemplazaLaIpReal() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("172.16.0.0/12"));
        // El cliente mandó "1.2.3.4"; Caddy agregó la IP real a la derecha.
        assertThat(resolver.resolver(request("172.18.0.5", "1.2.3.4, 200.1.1.1"))).isEqualTo("200.1.1.1");
    }

    @Test
    void conexionDirectaDeUnaIpNoConfiableIgnoraLaCabecera() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("172.16.0.0/12"));
        assertThat(resolver.resolver(request("200.9.9.9", "1.2.3.4"))).isEqualTo("200.9.9.9");
    }

    @Test
    void saltaVariosProxiesConfiables() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("10.0.0.0/8", "172.18.0.5"));
        assertThat(resolver.resolver(request("172.18.0.5", "200.1.1.1, 10.1.2.3"))).isEqualTo("200.1.1.1");
    }

    @Test
    void sinCabeceraOConValorIlegibleUsaLaIpRemota() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("172.16.0.0/12"));
        assertThat(resolver.resolver(request("172.18.0.5", null))).isEqualTo("172.18.0.5");
        assertThat(resolver.resolver(request("172.18.0.5", "unknown"))).isEqualTo("172.18.0.5");
    }

    @Test
    void soportaIpv6() {
        ClienteIpResolver resolver = new ClienteIpResolver(List.of("fd00::/8"));
        assertThat(resolver.resolver(request("fd00::1", "2001:db8::7"))).isEqualTo("2001:db8::7");
    }

    @Test
    void rechazaConfiguracionInvalida() {
        assertThatThrownBy(() -> new ClienteIpResolver(List.of("proxy.local")))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> new ClienteIpResolver(List.of("10.0.0.0/40")))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
