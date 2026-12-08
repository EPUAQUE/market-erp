import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/auth/biometric_service.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../application/auth_notifier.dart';
import '../data/biometria_prefs.dart';
import 'auth_brand_mark.dart';
import 'auth_pill_decoration.dart';

/// Misma clave lógica que `USUARIO_RECORDADO_KEY` en `LoginView.vue` del
/// backoffice — solo recuerda el usuario tecleado, nunca la contraseña ni la
/// sesión (esa persistencia ya la maneja la cookie de refresh, aparte).
const _usuarioRecordadoKey = 'inven365-usuario-recordado';

/// Login con dos modos:
///
/// - **Huella** (hay credencial guardada en este dispositivo): "Hola, usuario"
///   y el lector de huella se abre solo al arrancar la app — la huella
///   sustituye a la contraseña. "Ingresar con contraseña" y "Usar otra
///   cuenta" quedan como salidas.
/// - **Formulario** (usuario/contraseña): tras un login exitoso, si el
///   dispositivo tiene huella y este usuario aún no la activó, se ofrece con
///   el diálogo biométrico nativo ("Confirma tu huella…"); cancelarlo no
///   afecta el login.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// El lector se abre solo UNA vez por arranque de la app — no después de
  /// un "Salir" explícito dentro de la misma ejecución (sería molesto).
  static bool _autoHuellaHecha = false;

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;
  String? _errorDetalle;
  bool _recordarme = false;
  bool _biometriaDisponible = false;

  /// Usuario con huella activada en este dispositivo, o `null`.
  String? _usuarioHuella;

  /// En modo huella, el formulario queda oculto hasta que se pida.
  bool _mostrarFormulario = true;

  bool get _modoHuella => _usuarioHuella != null && !_mostrarFormulario;

  @override
  void initState() {
    super.initState();
    _cargarUsuarioRecordado();
    _inicializarBiometria();
  }

  Future<void> _cargarUsuarioRecordado() async {
    final prefs = await SharedPreferences.getInstance();
    final recordado = prefs.getString(_usuarioRecordadoKey);
    if (recordado != null && mounted) {
      setState(() {
        if (_usernameController.text.isEmpty) {
          _usernameController.text = recordado;
        }
        _recordarme = true;
      });
    }
  }

  Future<void> _inicializarBiometria() async {
    final disponible = await BiometricService.instance.disponible();
    final habilitada = disponible && await leerHuellaHabilitada();
    // Solo el usuario (sin huella): la contraseña se descifra al tocar.
    final usuario = habilitada ? await credencialesHuella.leerUsuario() : null;
    if (!mounted) return;
    setState(() {
      _biometriaDisponible = disponible;
      _usuarioHuella = usuario;
      _mostrarFormulario = usuario == null;
    });
    if (usuario != null && !_autoHuellaHecha) {
      _autoHuellaHecha = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onHuellaTap();
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Ingrese usuario y contraseña.';
        _errorDetalle = null;
      });
      return;
    }
    setState(() {
      _errorMessage = null;
      _errorDetalle = null;
    });
    await ref.read(authNotifierProvider.notifier).login(username, password);
    final state = ref.read(authNotifierProvider);
    if (state.hasError) {
      _mostrarErrorLogin(state.error);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (_recordarme) {
      await prefs.setString(_usuarioRecordadoKey, username);
    } else {
      await prefs.remove(_usuarioRecordadoKey);
    }
    // Ojo: tras un login exitoso el router ya está navegando al POS y esta
    // pantalla puede desmontarse — `_ofrecerHuella` no usa `context` ni
    // `setState`, solo el diálogo biométrico nativo y el almacén seguro.
    await _ofrecerHuella(username, password);
  }

  /// - Mismo usuario ya con huella → no hace nada. Antes actualizaba la
  ///   contraseña en silencio; ahora guardarla pide la huella, y molestaría en
  ///   cada "Ingresar con contraseña". Si la contraseña cambió, el próximo
  ///   ingreso con huella recibe 401, la borra y vuelve a ofrecerla.
  /// - Si no → ofrece activarla. El diálogo de huella es el que cifra la
  ///   contraseña: evita que alguien con el celular desbloqueado active
  ///   "entrar solo con huella" en nombre de otra persona.
  Future<void> _ofrecerHuella(String username, String password) async {
    if (!_biometriaDisponible) return;
    final habilitada = await leerHuellaHabilitada();
    if (habilitada && await credencialesHuella.leerUsuario() == username) {
      return;
    }
    try {
      await credencialesHuella.guardar(username, password);
    } on HuellaCancelada {
      return;
    } catch (_) {
      // Fallo del Keystore: el login ya funcionó, solo no queda la huella.
      return;
    }
    await guardarHuellaHabilitada(true);
  }

  /// Mensaje para el usuario + detalle técnico (tipo de error, excepción de
  /// socket/TLS, HTTP status) para diagnosticar en campo sin cables. 401 sigue
  /// siendo genérico a propósito: distinguir "usuario no existe" de
  /// "contraseña incorrecta" filtraría qué usuarios son válidos.
  void _mostrarErrorLogin(Object? error) {
    String mensaje;
    String? detalle;
    if (error is ApiException) {
      detalle = error.detalle;
      if (error.isNetworkError) {
        mensaje = 'No se pudo conectar con el servidor. Verifica tu conexión.';
      } else if (error.status == 401 || error.status == 400) {
        mensaje = 'Usuario o contraseña incorrectos.';
        detalle = null;
      } else if (error.status == 429) {
        mensaje = error.message;
        detalle = null;
      } else if (error.message == ApiException.mensajeServidorNoDisponible) {
        mensaje = error.message;
      } else {
        mensaje = 'No se pudo iniciar sesión.';
      }
    } else {
      mensaje = 'No se pudo iniciar sesión.';
      detalle = error == null ? null : '${error.runtimeType}: $error';
    }
    setState(() {
      _errorMessage = mensaje;
      _errorDetalle = detalle;
    });
  }

  Future<void> _onHuellaTap() async {
    setState(() {
      _errorMessage = null;
      _errorDetalle = null;
    });
    // Descifrar la contraseña ES la verificación: sin huella válida no hay
    // credencial ni sesión.
    CredencialHuella? credencial;
    try {
      credencial = await credencialesHuella.leer();
    } on HuellaCancelada {
      return;
    } catch (_) {
      credencial = null;
    }
    if (!mounted) return;
    if (credencial == null) {
      // Se registró una huella nueva en el celular (el sistema invalida la
      // llave) o el Keystore falló: hay que volver a activarla.
      await credencialesHuella.borrar();
      await guardarHuellaHabilitada(false);
      if (!mounted) return;
      setState(() {
        _usernameController.text = _usuarioHuella ?? _usernameController.text;
        _usuarioHuella = null;
        _mostrarFormulario = true;
        _errorMessage =
            'Las huellas de este celular cambiaron. Ingresa con tu contraseña '
            'y vuelve a activar la huella.';
        _errorDetalle = null;
      });
      return;
    }
    final ok = await ref
        .read(authNotifierProvider.notifier)
        .reanudarConHuella(credencial);
    if (!mounted || ok) return;
    final error = ref.read(authNotifierProvider).error;
    if (error is ApiException && error.isNetworkError) {
      // Sin red: la credencial guardada se conserva (ver reanudarConHuella),
      // el botón de huella sigue disponible para reintentar.
      _mostrarErrorLogin(error);
      return;
    }
    if (error is ApiException &&
        error.message == ApiException.mensajeServidorNoDisponible) {
      _mostrarErrorLogin(error);
      return;
    }
    // La contraseña guardada ya no sirve (la cambiaron, usuario bloqueado…):
    // reanudarConHuella ya la borró. Al entrar con la contraseña nueva se
    // vuelve a ofrecer la huella.
    setState(() {
      _usernameController.text = _usuarioHuella ?? _usernameController.text;
      _usuarioHuella = null;
      _mostrarFormulario = true;
      _errorMessage =
          'Tu contraseña guardada ya no es válida (¿la cambiaste?). '
          'Ingresa con tu contraseña y vuelve a activar la huella.';
      _errorDetalle = null;
    });
  }

  void _ingresarConContrasena() {
    setState(() {
      _mostrarFormulario = true;
      _usernameController.text = _usuarioHuella ?? '';
      _errorMessage = null;
      _errorDetalle = null;
    });
  }

  /// Quita la huella guardada de ESTE dispositivo (no toca el servidor).
  Future<void> _usarOtraCuenta() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Usar otra cuenta?'),
        content: Text(
          'Se quitará el ingreso con huella de "${_usuarioHuella ?? ''}" en '
          'este celular. Podrá volver a activarlo entrando con su contraseña.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar huella'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await credencialesHuella.borrar();
    await guardarHuellaHabilitada(false);
    if (!mounted) return;
    setState(() {
      _usuarioHuella = null;
      _mostrarFormulario = true;
      _usernameController.clear();
      _passwordController.clear();
      _errorMessage = null;
      _errorDetalle = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authNotifierProvider).isLoading;
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AuthBrandMark(),
                        const SizedBox(height: 18),
                        Text(
                          _modoHuella
                              ? 'Hola, $_usuarioHuella'
                              : 'Bienvenido de nuevo',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'POS · Punto de Venta',
                          style: TextStyle(color: colors.textMuted),
                        ),
                        const SizedBox(height: 28),
                        if (_modoHuella)
                          ..._vistaHuella(colors, loading)
                        else
                          ..._formulario(context, colors, loading),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _vistaHuella(AppColors colors, bool loading) {
    return [
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: loading ? null : _onHuellaTap,
          icon: loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.fingerprint, size: 28),
          label: const Text('Ingresar con huella'),
          style: FilledButton.styleFrom(
            backgroundColor: colors.primary,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
      ..._cajaError(colors),
      const SizedBox(height: 18),
      TextButton(
        onPressed: loading ? null : _ingresarConContrasena,
        child: Text(
          'Ingresar con contraseña',
          style: TextStyle(color: colors.primary),
        ),
      ),
      TextButton(
        onPressed: loading ? null : _usarOtraCuenta,
        child: Text(
          'Usar otra cuenta',
          style: TextStyle(color: colors.textMuted),
        ),
      ),
    ];
  }

  List<Widget> _formulario(
    BuildContext context,
    AppColors colors,
    bool loading,
  ) {
    return [
      if (_usuarioHuella != null) ...[
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: loading
                ? null
                : () => setState(() => _mostrarFormulario = false),
            icon: const Icon(Icons.fingerprint),
            label: Text('Volver a ingresar con huella ($_usuarioHuella)'),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.primary),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
      TextField(
        controller: _usernameController,
        decoration: authPillDecoration(context, 'Usuario'),
        style: TextStyle(color: colors.text),
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _passwordController,
        decoration: authPillDecoration(context, 'Contraseña'),
        style: TextStyle(color: colors.text),
        obscureText: true,
        onSubmitted: (_) => _onSubmit(),
      ),
      const SizedBox(height: 4),
      // `Wrap` en vez de `Row`: a este ancho (tarjeta de login, max 360px)
      // "Recordarme" + "¿Olvidaste tu contraseña?" casi no caben en una sola
      // línea — un `Row` con spaceBetween desborda (RenderFlex overflowed),
      // y `WrapAlignment.spaceBetween` sin `spacing` los deja pegados (cero
      // aire entre textos) cuando el espacio libre es casi nulo. `spacing`
      // fijo garantiza un separador mínimo siempre, y sigue bajando de línea
      // sin romper si algún día no cabe.
      Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          GestureDetector(
            onTap: () => setState(() => _recordarme = !_recordarme),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _recordarme,
                    activeColor: colors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) =>
                        setState(() => _recordarme = value ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                Text('Recordarme', style: TextStyle(color: colors.textMuted)),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => context.push('/olvide-password'),
            child: Text(
              '¿Olvidaste tu contraseña?',
              style: TextStyle(color: colors.primary),
            ),
          ),
        ],
      ),
      if (_biometriaDisponible && _usuarioHuella == null) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.fingerprint, size: 18, color: colors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Al ingresar podrás activar tu huella para no escribir la '
                'contraseña la próxima vez.',
                style: TextStyle(color: colors.textMuted, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
      ..._cajaError(colors),
      const SizedBox(height: 22),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: loading ? null : _onSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: colors.primary,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Ingresar'),
        ),
      ),
    ];
  }

  List<Widget> _cajaError(AppColors colors) {
    if (_errorMessage == null) return const [];
    return [
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: colors.danger.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _errorMessage!,
              style: TextStyle(
                color: colors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_errorDetalle != null) ...[
              const SizedBox(height: 6),
              // Seleccionable para poder copiarlo y mandarlo a soporte.
              SelectableText(
                'Detalle: $_errorDetalle',
                style: TextStyle(color: colors.textMuted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
