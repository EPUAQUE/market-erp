package com.ais.marketbackend.productos.infrastructure.storage;

import com.ais.marketbackend.productos.domain.exception.ImagenInvalidaException;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.Map;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

/**
 * Guarda imágenes de producto en disco (volumen Docker en prod, ver
 * docker-compose.yml) y devuelve una URL relativa servida por
 * {@link ImagenesWebConfig} bajo {@code /api/v1/productos/imagenes/**} — nunca el
 * nombre original del archivo, para no depender de la entrada del cliente al armar
 * la ruta.
 */
@Service
public class ImagenProductoAlmacenamientoService {

    private static final Logger log = LoggerFactory.getLogger(ImagenProductoAlmacenamientoService.class);

    private static final String RUTA_PUBLICA = "/api/v1/productos/imagenes/";
    private static final Map<String, String> EXTENSIONES_PERMITIDAS = Map.of(
            "image/jpeg", "jpg",
            "image/png", "png",
            "image/webp", "webp");

    private final Path directorio;
    private final long maxBytes;

    public ImagenProductoAlmacenamientoService(
            @Value("${app.storage.productos-imagenes-dir}") String directorioConfigurado,
            // Fase 11 (PLAN_MEJORAS.md): antes solo existía el límite genérico de
            // spring.servlet.multipart.max-file-size (5MB, para toda la app). Una
            // imagen de catálogo no necesita 5MB — un límite propio más chico evita
            // que una foto sin comprimir infle el volumen de imágenes sin motivo.
            @Value("${app.storage.productos-imagenes-max-bytes:2097152}") long maxBytes) {
        this.directorio = Path.of(directorioConfigurado).toAbsolutePath().normalize();
        this.maxBytes = maxBytes;
    }

    public String guardar(MultipartFile archivo) {
        if (archivo == null || archivo.isEmpty()) {
            throw new ImagenInvalidaException("El archivo de imagen está vacío.");
        }
        if (archivo.getSize() > maxBytes) {
            throw new ImagenInvalidaException(
                    "La imagen supera el tamaño máximo permitido (" + (maxBytes / 1024 / 1024) + "MB).");
        }
        // El tipo se decide por los primeros bytes del archivo, no por el Content-Type
        // que declara el navegador (lo controla quien sube): así un HTML o un SVG con
        // script renombrado a .jpg no se guarda ni se sirve como imagen.
        String tipo = tipoReal(archivo);
        String extension = tipo == null ? null : EXTENSIONES_PERMITIDAS.get(tipo);
        if (extension == null) {
            throw new ImagenInvalidaException("Formato no permitido — use JPG, PNG o WEBP.");
        }
        try {
            Files.createDirectories(directorio);
            String nombreArchivo = UUID.randomUUID() + "." + extension;
            archivo.transferTo(directorio.resolve(nombreArchivo));
            return RUTA_PUBLICA + nombreArchivo;
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo guardar la imagen del producto.", e);
        }
    }

    /** JPEG, PNG o WEBP según la firma del archivo; {@code null} si no es ninguno. */
    static String tipoReal(MultipartFile archivo) {
        byte[] cabecera = new byte[12];
        int leidos;
        try (InputStream entrada = archivo.getInputStream()) {
            leidos = entrada.readNBytes(cabecera, 0, cabecera.length);
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo leer la imagen del producto.", e);
        }
        if (leidos >= 3 && (cabecera[0] & 0xFF) == 0xFF && (cabecera[1] & 0xFF) == 0xD8 && (cabecera[2] & 0xFF) == 0xFF) {
            return "image/jpeg";
        }
        if (leidos >= 8 && Arrays.equals(Arrays.copyOf(cabecera, 8),
                new byte[] {(byte) 0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n'})) {
            return "image/png";
        }
        if (leidos >= 12 && new String(cabecera, 0, 4, StandardCharsets.US_ASCII).equals("RIFF")
                && new String(cabecera, 8, 4, StandardCharsets.US_ASCII).equals("WEBP")) {
            return "image/webp";
        }
        return null;
    }

    /**
     * Borra del disco una imagen que ya nadie usa. Solo actúa sobre URLs
     * propias ({@code /api/v1/productos/imagenes/<archivo>}) — las externas
     * (Open Food Facts) se ignoran. Mejor esfuerzo: un fallo solo deja un
     * archivo huérfano, nunca rompe la operación del usuario.
     */
    public void eliminar(String url) {
        if (url == null || !url.startsWith(RUTA_PUBLICA)) {
            return;
        }
        String nombreArchivo = url.substring(RUTA_PUBLICA.length());
        if (nombreArchivo.isEmpty() || nombreArchivo.contains("/") || nombreArchivo.contains("\\")
                || nombreArchivo.contains("..")) {
            return;
        }
        Path archivo = directorio.resolve(nombreArchivo).normalize();
        if (!archivo.startsWith(directorio)) {
            return;
        }
        try {
            Files.deleteIfExists(archivo);
        } catch (IOException e) {
            log.warn("No se pudo borrar la imagen {}: {}", nombreArchivo, e.getMessage());
        }
    }
}
