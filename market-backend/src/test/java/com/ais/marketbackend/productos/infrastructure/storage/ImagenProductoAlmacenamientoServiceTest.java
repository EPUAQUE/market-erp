package com.ais.marketbackend.productos.infrastructure.storage;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.ais.marketbackend.productos.domain.exception.ImagenInvalidaException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.mock.web.MockMultipartFile;

class ImagenProductoAlmacenamientoServiceTest {

    private static final byte[] JPEG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 0x10};
    private static final byte[] PNG = {(byte) 0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n', 0, 0};
    private static final byte[] WEBP = {'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'E', 'B', 'P', 'V', 'P'};

    @TempDir
    Path directorio;

    private ImagenProductoAlmacenamientoService servicio() {
        return new ImagenProductoAlmacenamientoService(directorio.toString(), 2_097_152);
    }

    @Test
    void guardaJpegPngYWebpSegunSuFirmaAunqueElNavegadorDeclareOtroTipo() throws Exception {
        String jpg = servicio().guardar(new MockMultipartFile("archivo", "a.png", "image/png", JPEG));
        String png = servicio().guardar(new MockMultipartFile("archivo", "b", "application/octet-stream", PNG));
        String webp = servicio().guardar(new MockMultipartFile("archivo", "c.jpg", "image/jpeg", WEBP));

        assertThat(jpg).endsWith(".jpg");
        assertThat(png).endsWith(".png");
        assertThat(webp).endsWith(".webp");
        try (var archivos = Files.list(directorio)) {
            assertThat(archivos.count()).isEqualTo(3);
        }
    }

    @Test
    void rechazaUnHtmlDeclaradoComoJpegSinGuardarlo() throws Exception {
        MockMultipartFile html = new MockMultipartFile("archivo", "foto.jpg", "image/jpeg",
                "<html><script>alert(1)</script></html>".getBytes(StandardCharsets.UTF_8));

        assertThatThrownBy(() -> servicio().guardar(html)).isInstanceOf(ImagenInvalidaException.class);
        try (var archivos = Files.list(directorio)) {
            assertThat(archivos.count()).isZero();
        }
    }

    @Test
    void rechazaUnArchivoMasCortoQueCualquierFirma() {
        MockMultipartFile corto = new MockMultipartFile("archivo", "x.jpg", "image/jpeg", new byte[] {(byte) 0xFF});

        assertThatThrownBy(() -> servicio().guardar(corto)).isInstanceOf(ImagenInvalidaException.class);
    }
}
