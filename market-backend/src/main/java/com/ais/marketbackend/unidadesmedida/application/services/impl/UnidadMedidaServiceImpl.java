package com.ais.marketbackend.unidadesmedida.application.services.impl;

import com.ais.marketbackend.shared.exceptions.ResourceNotFoundException;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import com.ais.marketbackend.unidadesmedida.domain.exception.UnidadMedidaDuplicadaException;
import com.ais.marketbackend.unidadesmedida.domain.model.UnidadMedida;
import com.ais.marketbackend.unidadesmedida.domain.repository.UnidadMedidaRepository;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UnidadMedidaServiceImpl implements UnidadMedidaService {

    private final UnidadMedidaRepository unidadMedidaRepository;

    public UnidadMedidaServiceImpl(UnidadMedidaRepository unidadMedidaRepository) {
        this.unidadMedidaRepository = unidadMedidaRepository;
    }

    @Override
    @Transactional
    public UnidadMedidaResumen crear(String nombre, String abreviacion, boolean permiteFraccion) {
        if (unidadMedidaRepository.existsByNombre(nombre)) {
            throw new UnidadMedidaDuplicadaException(nombre);
        }
        UnidadMedida guardada = unidadMedidaRepository.save(UnidadMedida.nueva(nombre, abreviacion, permiteFraccion));
        return toResumen(guardada);
    }

    @Override
    @Transactional
    public UnidadMedidaResumen actualizar(Long id, String nombre, String abreviacion, Boolean permiteFraccion) {
        UnidadMedida unidadMedida = obtenerORequerida(id);
        boolean fraccion = permiteFraccion != null ? permiteFraccion : unidadMedida.isPermiteFraccion();
        unidadMedida.actualizar(nombre, abreviacion, fraccion);
        return toResumen(unidadMedidaRepository.save(unidadMedida));
    }

    @Override
    public UnidadMedidaResumen obtener(Long id) {
        return toResumen(obtenerORequerida(id));
    }

    @Override
    @Transactional
    public void activar(Long id) {
        UnidadMedida unidadMedida = obtenerORequerida(id);
        unidadMedida.activar();
        unidadMedidaRepository.save(unidadMedida);
    }

    @Override
    @Transactional
    public void desactivar(Long id) {
        UnidadMedida unidadMedida = obtenerORequerida(id);
        unidadMedida.desactivar();
        unidadMedidaRepository.save(unidadMedida);
    }

    @Override
    public List<UnidadMedidaResumen> listar() {
        return unidadMedidaRepository.findAll().stream().map(this::toResumen).toList();
    }

    private UnidadMedida obtenerORequerida(Long id) {
        return unidadMedidaRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Unidad de medida no encontrada: " + id));
    }

    private UnidadMedidaResumen toResumen(UnidadMedida unidadMedida) {
        return new UnidadMedidaResumen(
                unidadMedida.getId(), unidadMedida.getNombre(), unidadMedida.getAbreviacion(),
                unidadMedida.getEstado(), unidadMedida.isPermiteFraccion());
    }
}
