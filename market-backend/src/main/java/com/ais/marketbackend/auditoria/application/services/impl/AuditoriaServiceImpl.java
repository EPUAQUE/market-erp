package com.ais.marketbackend.auditoria.application.services.impl;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.auditoria.application.services.interfaces.AuditoriaService;
import com.ais.marketbackend.auditoria.domain.model.AuditEvent;
import com.ais.marketbackend.auditoria.domain.repository.AuditEventRepository;
import com.ais.marketbackend.auditoria.domain.service.AuditoriaRegistrador;
import com.ais.marketbackend.seguridad.application.services.interfaces.AutorizacionTiendaService;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Implementa tanto el puerto de aplicación ({@link AuditoriaService}, lectura
 * paginada — usado por {@code AuditoriaController}) como el puerto de dominio angosto
 * ({@link AuditoriaRegistrador}, escritura — usado por otros módulos vía inyección de
 * la interfaz de dominio, nunca de esta clase directo).
 */
@Service
public class AuditoriaServiceImpl implements AuditoriaService, AuditoriaRegistrador {

    private final AuditEventRepository auditEventRepository;
    private final AutorizacionTiendaService autorizacionTiendaService;

    public AuditoriaServiceImpl(
            AuditEventRepository auditEventRepository, AutorizacionTiendaService autorizacionTiendaService) {
        this.auditEventRepository = auditEventRepository;
        this.autorizacionTiendaService = autorizacionTiendaService;
    }

    @Override
    @Transactional
    public void registrar(AuditEvent evento) {
        auditEventRepository.save(evento);
    }

    @Override
    @Transactional(readOnly = true)
    public boolean yaRegistrado(String accion, Long tiendaId, String correlationId) {
        return auditEventRepository.existe(accion, tiendaId, correlationId);
    }

    @Override
    public Pagina<AuditEventResumen> listarTodo(String accion, int pagina, int tamano) {
        // Solo un usuario de alcance global ve todo, incluidos los eventos sin tienda
        // (login fallido, rate limit). Uno de tienda ve solo sus tiendas.
        Optional<Set<Long>> permitidas = autorizacionTiendaService.tiendaIdsPermitidas();
        if (permitidas.isEmpty()) {
            return auditEventRepository.listarTodo(accion, pagina, tamano).map(this::toResumen);
        }
        if (permitidas.get().isEmpty()) {
            return new Pagina<>(List.of(), pagina, tamano, 0, 0);
        }
        return auditEventRepository.listarPorTiendas(permitidas.get(), accion, pagina, tamano)
                .map(this::toResumen);
    }

    @Override
    public Pagina<AuditEventResumen> listarPorTienda(Long tiendaId, String accion, int pagina, int tamano) {
        autorizacionTiendaService.exigirAcceso(tiendaId);
        return auditEventRepository.listarPorTienda(tiendaId, accion, pagina, tamano).map(this::toResumen);
    }

    private AuditEventResumen toResumen(AuditEvent evento) {
        return new AuditEventResumen(
                evento.getId(), evento.getFecha(), evento.getActorId(), evento.getActorUsername(),
                evento.getTiendaId(), evento.getAccion(), evento.getEntidad(), evento.getEntidadId(),
                evento.getResultado(), evento.getCorrelationId(), evento.getDetalle());
    }
}
