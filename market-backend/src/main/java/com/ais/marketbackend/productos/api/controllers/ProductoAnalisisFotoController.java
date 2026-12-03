package com.ais.marketbackend.productos.api.controllers;

import com.ais.marketbackend.productos.api.dtos.responses.AnalisisFotoResponse;
import com.ais.marketbackend.productos.api.dtos.responses.CapacidadesAltaRapidaResponse;
import com.ais.marketbackend.productos.application.dtos.AnalisisFotoProducto;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAnalisisFotoService;
import com.ais.marketbackend.productos.domain.exception.AnalisisFotoException;
import com.ais.marketbackend.seguridad.infrastructure.security.RequiresPermission;
import java.io.IOException;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * Identificación de productos por foto con IA (ChatGPT) para el alta rápida.
 * {@code PRODUCTOS_CREAR}: cada análisis cuesta dinero en la cuenta de OpenAI.
 */
@RestController
@RequestMapping("/api/v1/productos/alta-rapida")
@RequiredArgsConstructor
public class ProductoAnalisisFotoController {

    private final ProductoAnalisisFotoService analisisFotoService;

    /** La app lo consulta para decidir si muestra el botón "Llenar con IA". */
    @GetMapping("/capacidades")
    @RequiresPermission("PRODUCTOS_CREAR")
    public ResponseEntity<CapacidadesAltaRapidaResponse> capacidades() {
        return ResponseEntity.ok(new CapacidadesAltaRapidaResponse(analisisFotoService.disponible()));
    }

    @PostMapping(value = "/analizar-foto", consumes = "multipart/form-data")
    @RequiresPermission("PRODUCTOS_CREAR")
    public ResponseEntity<AnalisisFotoResponse> analizarFoto(@RequestParam("foto") MultipartFile foto) {
        byte[] bytes;
        try {
            bytes = foto.getBytes();
        } catch (IOException e) {
            throw AnalisisFotoException.imagenInvalida("No se pudo leer la foto enviada.");
        }
        AnalisisFotoProducto a = analisisFotoService.analizar(bytes, foto.getContentType());
        return ResponseEntity.ok(new AnalisisFotoResponse(
                a.nombre(), a.marca(), a.marcaId(), a.presentacion(), a.categoriaId(), a.categoriaNueva(),
                a.unidadMedidaId(), a.fuente()));
    }
}
