package com.ais.marketbackend.unidadesmedida.domain.model;

import java.util.Objects;

public class UnidadMedida {

    private final Long id;
    private String nombre;
    private String abreviacion;
    private EstadoUnidadMedida estado;
    /**
     * Si los productos con esta unidad se pueden vender, comprar, trasladar y
     * ajustar en cantidades fraccionarias (p. ej. Libra: 0.25 lb). Las unidades
     * que no lo permiten exigen cantidades enteras.
     */
    private boolean permiteFraccion;

    public UnidadMedida(
            Long id, String nombre, String abreviacion, EstadoUnidadMedida estado, boolean permiteFraccion) {
        this.id = id;
        this.nombre = Objects.requireNonNull(nombre, "nombre");
        this.abreviacion = Objects.requireNonNull(abreviacion, "abreviacion");
        this.estado = Objects.requireNonNull(estado, "estado");
        this.permiteFraccion = permiteFraccion;
    }

    public static UnidadMedida nueva(String nombre, String abreviacion, boolean permiteFraccion) {
        return new UnidadMedida(null, nombre, abreviacion, EstadoUnidadMedida.ACTIVA, permiteFraccion);
    }

    public void actualizar(String nombre, String abreviacion, boolean permiteFraccion) {
        this.nombre = Objects.requireNonNull(nombre, "nombre");
        this.abreviacion = Objects.requireNonNull(abreviacion, "abreviacion");
        this.permiteFraccion = permiteFraccion;
    }

    public void activar() {
        this.estado = EstadoUnidadMedida.ACTIVA;
    }

    public void desactivar() {
        this.estado = EstadoUnidadMedida.INACTIVA;
    }

    public Long getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }

    public String getAbreviacion() {
        return abreviacion;
    }

    public EstadoUnidadMedida getEstado() {
        return estado;
    }

    public boolean isPermiteFraccion() {
        return permiteFraccion;
    }
}
