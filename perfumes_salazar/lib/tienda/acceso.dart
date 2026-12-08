import 'idioma.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/firebase_auth/google_auth.dart' show googleSignInFunc;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'tienda.dart' show editorial, suave, crema;

class Acceso extends StatefulWidget {
  const Acceso(this.modo, {super.key});
  final String modo;
  @override
  State<Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<Acceso> {
  final form = GlobalKey<FormState>();
  final correo = TextEditingController(), clave = TextEditingController();
  bool ocupado = false, ocultar = true;
  final nombre = TextEditingController(), telefono = TextEditingController();
  User? perfilPendiente;
  bool acepta = false;
  String mensaje = '';
  @override
  void dispose() {
    nombre.dispose();
    telefono.dispose();
    correo.dispose();
    clave.dispose();
    super.dispose();
  }

  Future<void> enviar({bool google = false}) async {
    if (ocupado || (!google && !form.currentState!.validate())) return;
    setState(() {
      ocupado = true;
      mensaje = '';
    });
    try {
      final auth = FirebaseAuth.instance;
      await auth.setLanguageCode(idiomaApp.value.languageCode);
      if (widget.modo == 'Recuperar contraseña' && !google) {
        await auth.sendPasswordResetEmail(email: correo.text.trim());
        if (mounted)
          setState(
            () => mensaje =
                'Si tienes una cuenta, recibirás un enlace para restablecer tu contraseña.',
          );
        return;
      }
      final registro = widget.modo == 'Crear cuenta';
      if (kIsWeb && perfilPendiente == null) {
        await auth.setPersistence(Persistence.LOCAL);
      }
      User? usuario = perfilPendiente;
      if (usuario == null) {
        final cred = google
            ? await googleSignInFunc()
            : registro
                ? await auth.createUserWithEmailAndPassword(
                    email: correo.text.trim(), password: clave.text)
                : await auth.signInWithEmailAndPassword(
                    email: correo.text.trim(), password: clave.text);
        usuario = cred?.user;
        if (usuario == null) return;
      }
      final user = usuario;
      if (registro && !google) perfilPendiente = user;
      final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final listo = await FirebaseFirestore.instance.runTransaction((tx) async {
        final existente = await tx.get(ref);
        if (existente.exists) return true;
        if ((!registro || google) && perfilPendiente == null) return false;
        tx.set(ref, {
          'uid': user.uid,
          'email': user.email,
          'display_name': nombre.text.trim(),
          'phone_number': telefono.text.trim(),
          'role': 'cliente',
          'created_time': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (!listo && mounted) {
        setState(() {
          perfilPendiente = user;
          if (nombre.text.isEmpty) nombre.text = user.displayName ?? '';
        });
        return;
      }
      if (mounted) context.go('/inicio');
    } on FirebaseAuthException catch (e) {
      if (mounted)
        setState(
          () => mensaje = switch (e.code) {
            'email-already-in-use' => 'Este correo ya tiene una cuenta',
            'weak-password' => 'La contraseña es demasiado corta.',
            'popup-closed-by-user' => 'Se cerró el acceso con Google.',
            'network-request-failed' => 'Revisa tu conexión a Internet.',
            _ =>
              'No se pudo iniciar la operación. Revisa los datos e inténtalo de nuevo.',
          },
        );
    } catch (_) {
      if (mounted)
        setState(
          () => mensaje =
              'No se pudo cargar el perfil. Comprueba la conexión y los permisos.',
        );
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registro = widget.modo == 'Crear cuenta',
        recuperar = widget.modo == 'Recuperar contraseña';
    final completar = perfilPendiente != null;
    return Scaffold(
      backgroundColor: crema,
      appBar: AppBar(
          leading: IconButton(
              tooltip: traducir(context, 'Volver'),
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go('/bienvenida'))),
      body: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Etiqueta(
                    completar
                        ? 'Completar perfil'
                        : widget.modo == 'Iniciar sesión'
                            ? 'Bienvenido de nuevo'
                            : widget.modo,
                    style: editorial(30),
                  ),
                  if (!recuperar)
                    Etiqueta(
                        registro || completar
                            ? 'Regístrate para guardar favoritos y enviar tus solicitudes de pedido.'
                            : 'Inicia sesión para ver tus favoritos, tu carrito y tus pedidos.',
                        style: const TextStyle(color: suave, height: 1.45)),
                  if (registro || completar) ...[
                    TextFormField(
                      controller: nombre,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(
                          labelText: traducir(context, 'Nombre')),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? traducir(context, 'Ingresa tu nombre.')
                          : null,
                    ),
                    TextFormField(
                      controller: telefono,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: InputDecoration(
                          labelText: traducir(context, 'Teléfono')),
                      validator: (v) => RegExp(r'^\+?[0-9]{8,15}$').hasMatch(
                              (v ?? '').replaceAll(RegExp(r'[\s()-]'), ''))
                          ? null
                          : traducir(context, 'Ingresa un teléfono válido.'),
                    ),
                  ],
                  if (!completar)
                    TextFormField(
                      controller: correo,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Correo electrónico'),
                      ),
                      validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch((v ?? '').trim())
                          ? null
                          : traducir(context, 'Ingresa un correo válido.'),
                    ),
                  if (!recuperar && !completar)
                    TextFormField(
                      controller: clave,
                      obscureText: ocultar,
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Contraseña'),
                        suffixIcon: IconButton(
                          icon: Icon(
                            ocultar ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () => setState(() => ocultar = !ocultar),
                        ),
                      ),
                      validator: (v) => (v ?? '').length < (registro ? 8 : 1)
                          ? traducir(
                              context,
                              registro
                                  ? 'Usa al menos 8 caracteres.'
                                  : 'Revisa la contraseña.')
                          : null,
                    ),
                  if (registro && !completar)
                    TextFormField(
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: traducir(context, 'Confirmar contraseña'),
                      ),
                      validator: (v) => v == clave.text
                          ? null
                          : traducir(context, 'Las contraseñas no coinciden.'),
                    ),
                  if (registro || completar)
                    FormField<bool>(
                      initialValue: acepta,
                      validator: (_) => acepta
                          ? null
                          : traducir(context,
                              'Acepta los términos para crear tu cuenta.'),
                      builder: (field) => Column(children: [
                        CheckboxListTile(
                          value: acepta,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Etiqueta('Acepto los términos de uso'),
                          subtitle: const Etiqueta(
                              'La tienda utiliza mis datos de contacto para atender mis solicitudes de pedido.'),
                          onChanged: ocupado
                              ? null
                              : (v) {
                                  setState(() => acepta = v == true);
                                  field.didChange(acepta);
                                },
                        ),
                        if (field.hasError)
                          Text(field.errorText!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                      ]),
                    ),
                  if (mensaje.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Etiqueta(mensaje),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: ocupado ? null : () => enviar(),
                    child: Etiqueta(completar
                        ? 'Guardar perfil'
                        : recuperar
                            ? 'Enviar enlace'
                            : widget.modo),
                  ),
                  if (!recuperar && !registro && !completar)
                    OutlinedButton(
                      onPressed: ocupado ? null : () => enviar(google: true),
                      child: const Etiqueta('Continuar con Google'),
                    ),
                  if (!recuperar && !registro && !completar)
                    TextButton(
                      onPressed: () => context.push('/recuperarContrasena'),
                      child: const Etiqueta('Olvidé mi contraseña'),
                    ),
                  if (!completar)
                    TextButton(
                      onPressed: () => context.go(
                        registro || recuperar ? '/iniciarSesion' : '/registro',
                      ),
                      child: Etiqueta(
                        registro || recuperar
                            ? 'Iniciar sesión'
                            : 'Crear cuenta',
                      ),
                    ),
                  TextButton(
                    onPressed: ocupado
                        ? null
                        : () async {
                            if (completar)
                              await FirebaseAuth.instance.signOut();
                            if (context.mounted) context.go('/catLogo');
                          },
                    child: const Etiqueta('Explorar como invitado'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
