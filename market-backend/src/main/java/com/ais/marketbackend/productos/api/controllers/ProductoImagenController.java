package com.ais.marketbackend.productos.api.controllers;

import com.ais.marketbackend.productos.api.dtos.responses.ImagenProductoResponse;
import com.ais.marketbackend.productos.application.dtos.ImagenProducto;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoImagenService;
import com.ais.marketbackend.productos.infrastructure.storage.ImagenProductoAlmacenamientoService;
import com.ais.marketbackend.seguridad.infrastructure.security.RequiresPermission;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * Galería de fotos del producto (principal + adicionales). Cada operación
 * devuelve la galería completa resultante. {@code POST /productos/{id}/imagen}
 * (ProductoController) sigue existiendo y solo reemplaza la principal.
 */
@RestController
@RequestMapping("/api/v1/productos/{productoId}/imagenes")
@RequiredArgsConstructor
public class ProductoImagenController {

    private final ProductoImagenService imagenService;
    private final ImagenProductoAlmacenamientoService almacenamiento;

    @GetMapping
    @RequiresPermission("PRODUCTOS_VER")
    public ResponseEntity<List<ImagenProductoResponse>> listar(@PathVariable Long productoId) {
        return ResponseEntity.ok(aResponse(imagenService.listar(productoId)));
    }

    @PostMapping(consumes = "multipart/form-data")
    @RequiresPermission("PRODUCTOS_EDITAR")
    public ResponseEntity<List<ImagenProductoResponse>> agregar(
            @PathVariable Long productoId, @RequestParam("archivo") MultipartFile archivo) {
        imagenService.validarCupo(productoId); // antes de escribir el archivo
        String url = almacenamiento.guardar(archivo);
        try {
            return ResponseEntity.ok(aResponse(imagenService.agregar(productoId, url)));
        } catch (RuntimeException e) {
            almacenamiento.eliminar(url); // carrera con otra subida: no dejar huérfano
            throw e;
        }
    }

    @DeleteMapping("/principal")
    @RequiresPermission("PRODUCTOS_EDITAR")
    public ResponseEntity<List<ImagenProductoResponse>> eliminarPrincipal(@PathVariable Long productoId) {
        ProductoImagenService.Resultado r = imagenService.eliminarPrincipal(productoId);
        almacenamiento.eliminar(r.urlEliminada());
        return ResponseEntity.ok(aResponse(r.imagenes()));
    }

    @DeleteMapping("/{imagenId}")
    @RequiresPermission("PRODUCTOS_EDITAR")
    public ResponseEntity<List<ImagenProductoResponse>> eliminar(
            @PathVariable Long productoId, @PathVariable Long imagenId) {
        ProductoImagenService.Resultado r = imagenService.eliminar(productoId, imagenId);
        almacenamiento.eliminar(r.urlEliminada());
        return ResponseEntity.ok(aResponse(r.imagenes()));
    }

    @PostMapping("/{imagenId}/principal")
    @RequiresPermission("PRODUCTOS_EDITAR")
    public ResponseEntity<List<ImagenProductoResponse>> hacerPrincipal(
            @PathVariable Long productoId, @PathVariable Long imagenId) {
        return ResponseEntity.ok(aResponse(imagenService.hacerPrincipal(productoId, imagenId)));
    }

    private static List<ImagenProductoResponse> aResponse(List<ImagenProducto> imagenes) {
        return imagenes.stream()
                .map(i -> new ImagenProductoResponse(i.id(), i.url(), i.principal()))
                .toList();
    }
}
