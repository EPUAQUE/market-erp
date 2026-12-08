package com.ais.marketbackend.auditoria.application;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import com.ais.marketbackend.auditoria.application.services.impl.AuditoriaServiceImpl;
import com.ais.marketbackend.auditoria.domain.repository.AuditEventRepository;
import com.ais.marketbackend.seguridad.application.services.interfaces.AutorizacionTiendaService;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.access.AccessDeniedException;

class AuditoriaServiceImplTest {

    private AuditEventRepository repository;
    private AutorizacionTiendaService autorizacion;
    private AuditoriaServiceImpl service;

    @BeforeEach
    void setUp() {
        repository = mock(AuditEventRepository.class);
        autorizacion = mock(AutorizacionTiendaService.class);
        service = new AuditoriaServiceImpl(repository, autorizacion);
    }

    @Test
    void alcanceGlobalVeTodoIncluidoSinTienda() {
        when(autorizacion.tiendaIdsPermitidas()).thenReturn(Optional.empty());
        when(repository.listarTodo(null, 0, 20)).thenReturn(new Pagina<>(List.of(), 0, 20, 0, 0));

        service.listarTodo(null, 0, 20);

        verify(repository).listarTodo(null, 0, 20);
        verify(repository, never()).listarPorTiendas(any(), any(), anyInt(), anyInt());
    }

    @Test
    void usuarioDeTiendaSoloVeSusTiendas() {
        when(autorizacion.tiendaIdsPermitidas()).thenReturn(Optional.of(Set.of(3L)));
        when(repository.listarPorTiendas(Set.of(3L), null, 0, 20)).thenReturn(new Pagina<>(List.of(), 0, 20, 0, 0));

        service.listarTodo(null, 0, 20);

        verify(repository).listarPorTiendas(Set.of(3L), null, 0, 20);
        verify(repository, never()).listarTodo(any(), anyInt(), anyInt());
    }

    @Test
    void usuarioSinTiendasNoVeNada() {
        when(autorizacion.tiendaIdsPermitidas()).thenReturn(Optional.of(Set.of()));

        assertThat(service.listarTodo(null, 0, 20).contenido()).isEmpty();
        verifyNoInteractions(repository);
    }

    @Test
    void listarPorTiendaFueraDeAlcanceSeRechaza() {
        doThrow(new AccessDeniedException("fuera")).when(autorizacion).exigirAcceso(9L);

        assertThatThrownBy(() -> service.listarPorTienda(9L, null, 0, 20)).isInstanceOf(AccessDeniedException.class);
        verify(repository, never()).listarPorTienda(anyLong(), any(), anyInt(), anyInt());
    }
}
