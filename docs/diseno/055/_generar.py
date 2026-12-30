# Genera las maquetas de la app de residentes (spec 055, T-1). Datos ficticios: Demo Norte, hoy lun 21 dic 2026.
# Uso: python3 -I _generar.py && swift _capturar.swift $PWD/*.html  (desde esta carpeta; captura con WebKit, sin instalar nada)
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
P = {
    "check": "M16.59 7.58 10 14.17l-3.59-3.58L5 12l5 5 8-8zM12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2m0 18c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8",
    "palomita": "M9 16.17 4.83 12l-1.42 1.41L9 19 21 7l-1.41-1.41z",
    "nomolestar": "M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2m5 11H7v-2h10z",
    "circulo": "M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2m0 18c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8",
    "reloj": "M11.99 2C6.47 2 2 6.48 2 12s4.47 10 9.99 10C17.52 22 22 17.52 22 12S17.52 2 11.99 2M12 20c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8m.5-13H11v6l5.25 3.15.75-1.23-4.5-2.67z",
    "inicio": "M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z",
    "ticket": "M18 17H6v-2h12zm0-4H6v-2h12zm0-4H6V7h12zM3 22l1.5-1.5L6 22l1.5-1.5L9 22l1.5-1.5L12 22l1.5-1.5L15 22l1.5-1.5L18 22l1.5-1.5L21 22V2l-1.5 1.5L18 2l-1.5 1.5L15 2l-1.5 1.5L12 2l-1.5 1.5L9 2 7.5 3.5 6 2 4.5 3.5 3 2z",
    "auto": "M18.92 6.01C18.72 5.42 18.16 5 17.5 5h-11c-.66 0-1.21.42-1.42 1.01L3 12v8c0 .55.45 1 1 1h1c.55 0 1-.45 1-1v-1h12v1c0 .55.45 1 1 1h1c.55 0 1-.45 1-1v-8zM6.5 16c-.83 0-1.5-.67-1.5-1.5S5.67 13 6.5 13s1.5.67 1.5 1.5S7.33 16 6.5 16m11 0c-.83 0-1.5-.67-1.5-1.5s.67-1.5 1.5-1.5 1.5.67 1.5 1.5-.67 1.5-1.5 1.5M5 11l1.5-4.5h11L19 11z",
    "persona": "M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4m0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4",
    "atras": "M20 11H7.83l5.59-5.59L12 4l-8 8 8 8 1.41-1.41L7.83 13H20z",
    "chev": "M10 6 8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z",
    "alerta": "M1 21h22L12 2zm12-3h-2v-2h2zm0-4h-2v-4h2z",
    "banco": "M4 10h3v7H4zm6.5 0h3v7h-3zM2 19h20v3H2zm15-9h3v7h-3zm-5-9L2 6v2h20V6z",
    "copiar": "M16 1H4c-1.1 0-2 .9-2 2v14h2V3h12zm3 4H8c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h11c1.1 0 2-.9 2-2V7c0-1.1-.9-2-2-2m0 16H8V7h11z",
    "regalo": "M20 6h-2.18c.11-.31.18-.65.18-1 0-1.66-1.34-3-3-3-1.05 0-1.96.54-2.5 1.35l-.5.67-.5-.68C10.96 2.54 10.05 2 9 2 7.34 2 6 3.34 6 5c0 .35.07.69.18 1H4c-1.11 0-1.99.89-1.99 2L2 19c0 1.11.89 2 2 2h16c1.11 0 2-.89 2-2V8c0-1.11-.89-2-2-2m-5-2c.55 0 1 .45 1 1s-.45 1-1 1-1-.45-1-1 .45-1 1-1M9 4c.55 0 1 .45 1 1s-.45 1-1 1-1-.45-1-1 .45-1 1-1m11 15H4v-2h16zm0-5H4V8h5.08L7 10.83 8.62 12 11 8.76l1-1.36 1 1.36L15.38 12 17 10.83 14.92 8H20z",
    "atras_ios": "M17.77 3.77 16 2 6 12l10 10 1.77-1.77L9.54 12z",
    "ojo": "M12 4.5C7 4.5 2.73 7.61 1 12c1.73 4.39 6 7.5 11 7.5s9.27-3.11 11-7.5c-1.73-4.39-6-7.5-11-7.5M12 17c-2.76 0-5-2.24-5-5s2.24-5 5-5 5 2.24 5 5-2.24 5-5 5m0-8c-1.66 0-3 1.34-3 3s1.34 3 3 3 3-1.34 3-3-1.34-3-3-3",
    "comp_ios": "m16 5-1.42 1.42-1.59-1.59V16h-1.98V4.83L9.42 6.42 8 5l4-4zm4 5v11c0 1.1-.9 2-2 2H6c-1.11 0-2-.9-2-2V10c0-1.11.89-2 2-2h3v2H6v11h12V10h-3V8h3c1.1 0 2 .89 2 2",
    "comp_and": "M18 16.08c-.76 0-1.44.3-1.96.77L8.91 12.7c.05-.23.09-.46.09-.7s-.04-.47-.09-.7l7.05-4.11c.54.5 1.25.81 2.04.81 1.66 0 3-1.34 3-3s-1.34-3-3-3-3 1.34-3 3c0 .24.04.47.09.7L8.04 9.81C7.5 9.31 6.79 9 6 9c-1.66 0-3 1.34-3 3s1.34 3 3 3c.79 0 1.5-.31 2.04-.81l7.12 4.16c-.05.21-.08.43-.08.65 0 1.61 1.31 2.92 2.92 2.92s2.92-1.31 2.92-2.92-1.31-2.92-2.92-2.92",
    "salir": "m17 7-1.41 1.41L18.17 11H8v2h10.17l-2.58 2.58L17 17l5-5zM4 5h8V3H4c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h8v-2H4z",
    "borrar": "M22 3H7c-.69 0-1.23.35-1.59.88L0 12l5.41 8.11c.36.53.9.89 1.59.89h15c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2m-3 12.59L17.59 17 14 13.41 10.41 17 9 15.59 12.59 12 9 8.41 10.41 7 14 10.59 17.59 7 19 8.41 15.41 12z",
    "sinred": "M19.35 10.04C18.67 6.59 15.64 4 12 4c-1.48 0-2.85.43-4.01 1.17l1.46 1.46C10.21 6.23 11.08 6 12 6c3.04 0 5.5 2.46 5.5 5.5v.5H19c1.66 0 3 1.34 3 3 0 1.13-.64 2.11-1.56 2.62l1.45 1.45C23.16 18.16 24 16.68 24 15c0-2.64-2.05-4.78-4.65-4.96M3 5.27l2.75 2.74C2.56 8.15 0 10.77 0 14c0 3.31 2.69 6 6 6h11.73l2 2L21 20.73 4.27 4zM7.73 10l8 8H6c-2.21 0-4-1.79-4-4s1.79-4 4-4z",
    "lupa": "M15.5 14h-.79l-.28-.27C15.41 12.59 16 11.11 16 9.5 16 5.91 13.09 3 9.5 3S3 5.91 3 9.5 5.91 16 9.5 16c1.61 0 3.09-.59 4.23-1.57l.27.28v.79l5 4.99L20.49 19zm-6 0C7.01 14 5 11.99 5 9.5S7.01 5 9.5 5 14 7.01 14 9.5 11.99 14 9.5 14",
}


def i(n, cls=""):
    return f'<svg class="i {cls}" aria-hidden="true" viewBox="0 0 24 24"><path fill="currentColor" d="{P[n]}"/></svg>'


GIRO = '<svg class="i i20" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="3" stroke-dasharray="20 60"/></svg>'
SENAL = '<svg viewBox="0 0 62 16"><g fill="currentColor"><rect x="0" y="9" width="3" height="5" rx="1"/><rect x="5" y="6" width="3" height="8" rx="1"/><rect x="10" y="3" width="3" height="11" rx="1"/><rect x="15" y="0" width="3" height="14" rx="1"/><rect x="36" y="3" width="20" height="10" rx="2"/><rect x="58" y="6" width="2" height="4" rx="1"/></g></svg>'
TABS = [("inicio", "Inicio"), ("ticket", "Tickets"), ("auto", "Vehículos"), ("persona", "Perfil")]


def tel(cuerpo, so="ios", tab=None, titulo=None, ent=False, abajo="", velo="", corte=False, e2=False, hora="9:41"):
    """Un teléfono. tab: raíz de pestaña (barra de marca y pestañas). titulo: pantalla encima (volver y título)."""
    w, h = (390, 844) if so == "ios" else (360, 800)
    est = f'<div class="est"><span>{hora}</span><span class="isla"></span>{SENAL}</div>'
    if titulo is None:
        donde = '<div class="donde"><b>Demo Norte</b>Unidad CN-031</div>' if tab else ""
        cab = f'<div class="cab marca">{est}<div class="barra"><span class="logo"><img src="logo.png" alt="InnovAccess"></span>{donde}</div></div>'
    else:
        ic = "atras_ios" if so == "ios" else "atras"
        cab = f'<div class="cab">{est}<div class="barra nav"><span class="ib">{i(ic)}</span><span class="tt">{titulo}</span></div></div>'
    tabs = ""
    if tab:
        tabs = '<div class="tabs">' + "".join(f'<span class="{"on" if t == tab else ""}"><em>{i(ic)}</em>{t}</span>' for ic, t in TABS) + "</div>"
    vis = h - (34 if so == "ios" else 24) - (80 if tab else 0)
    pl = "" if corte or abajo else f'<span class="pliegue" style="top:{vis}px"></span><span class="pliegue d" style="top:{vis}px"></span>'
    est2 = " style=\"--e:2\"" if e2 else ""
    return (f'<div class="marco {"and" if so == "and" else "ios"}" style="--w:{w}px;--h:{h}px"><div class="tel {"corte" if corte else ""} {"e2" if e2 else ""}">{cab}'
            f'<div class="cuerpo {"ent" if ent else ""}"{est2}>{cuerpo}</div>{abajo}{tabs}<div class="pie"><i></i></div>{velo}</div>{pl}</div>')


def fig(cap, sub, t, nota, so="ios"):
    return f'<div class="fig" style="--w:{390 if so == "ios" else 360}px"><p class="cap">{cap}</p><p class="sub">{sub}</p>{t}<div class="nota">{nota}</div></div>'


def d(x, cls=""):
    return f'<span class="d {cls}">{x}</span>'


def m(x):
    return f'<span class="m">{x}</span>'


def caja(ic, tit, txt="", cls="", extra=""):
    return f'<div class="caja {cls}">{ic if ic.startswith("<") else i(ic, "i20")}<div class="c4"><b>{tit}</b>{f"<span>{txt}</span>" if txt else ""}{extra}</div></div>'


OK = f'<span class="pil p-ok">{i("check", "i16")}Al corriente</span>'
MOR = f'<span class="pil p-mor">{i("nomolestar", "i16")}Moroso</span>'
REV = f'<span class="pil p-rev">{i("lupa", "i16")}En revisión</span>'


def tag(num, pil, veh, frase, debe=None, meses="", pie=""):
    linea = f'<div class="lin">{d("Debes " + debe, "rojo")}<span class="ap">{meses}</span></div>' if debe else f'<span class="ap">{pie or "No debes nada"}</span>'
    return f'<div class="t" style="display:flex;align-items:center;padding:14px 8px 14px 16px;gap:4px"><div class="c8" style="flex:1;min-width:0"><div class="lin"><span class="num">{num}</span>{pil}</div><span class="ap">{veh}</span><span>{frase}</span>{linea}</div><span style="color:var(--tenue)">{i("chev")}</span></div>'


T1 = tag("0002 7781", MOR, "Honda Fit · " + m("HFT-005"), "No abre la pluma. Paga para reactivarlo.", "$1,500.00", "oct, nov y dic 2026")
T2 = tag("0004 2210", OK, "Chevrolet Aveo · " + m("XYZ-456"), "Abre la pluma. Paga dic 2026 a más tardar el 25 dic.", "$500.00", "dic 2026")
T3 = tag("0005 1290", OK, "Nissan Versa · " + m("ABC-123"), "Abre la pluma. Paga dic 2026 a más tardar el 25 dic.", "$500.00", "dic 2026")
HOLA = '<div class="c4"><h1>Hola, Ana</h1><span class="ap">Demo Norte · Unidad CN-031</span></div>'


def fila(a, b, monto, cls=""):
    return f'<div class="fila {cls}"><span>{a}</span>{d(monto)}{f"<span class=ap>{b}</span>" if b else ""}</div>'


DESG = ('<div>' + fila("TAG " + m("0002 7781") + " · Honda Fit", "oct, nov y dic 2026", "$1,500.00") + fila("TAG " + m("0004 2210") + " · Chevrolet Aveo", "dic 2026", "$500.00")
        + fila("TAG " + m("0005 1290") + " · Nissan Versa", "dic 2026", "$500.00") + fila("Total", "", "$2,500.00", "tot") + "</div>")
PAGAR = f'<div class="c8"><div class="b con">{i("banco", "i20")}Pagar en línea</div><p class="ap" style="text-align:center">Por transferencia SPEI desde tu banco. Mensualidad o anualidad, tú eliges.<br>Cargo por servicio en línea: $6.00 por pago. En la caja no se cobra.</p></div>'


def debes(total, sub, pagar, desg):
    return f'<div class="t debe p col"><div class="c4"><h2>Lo que debes hoy</h2><span class="g">{total}</span><span class="ap">{sub}</span></div>{pagar}{desg}</div>'


def tus(n, *ts):
    return f'<div class="lin" style="margin-top:8px"><h2>Tus TAGs</h2><span class="ap">{n}</span></div>' + "".join(ts)


INICIO = HOLA + debes("$2,500.00", "Al lun 21 dic 2026 · 3 TAGs", PAGAR, DESG) + tus(3, T1, T2, T3)
ESPERA = caja("reloj", "Esperando tu transferencia de $2,506.00", "Vence el mar 22 dic a las 18:40. Cuando llegue, lo aplicamos y te damos tu ticket.", "proc", '<div class="b con" style="margin-top:8px">Ver datos para transferir</div>')
ENREV = caja("lupa", "TAG " + m("0002 7781") + " en revisión", "La caja revisa la anulación de un ticket. Mientras, no se puede pagar.", "proc")
TREV = tag("0002 7781", MOR + REV, "Honda Fit · " + m("HFT-005"), "No abre la pluma. La caja revisa la anulación de un ticket.", pie="Por ahora no se puede pagar.")

# --- Entrada y documentos ---
LEGAL = '<div class="legal"><span class="b txt">Aviso de privacidad</span><span class="b txt">Términos y condiciones</span></div>'
ENTRAR = ('<div class="c8"><h1>Entrar</h1><p style="color:var(--tenue)">Usa el celular que registraste en la caja de tu privada.</p></div>'
          f'<div class="campo"><label>Celular</label><div class="in foco"><span><span class="m" style="color:var(--tenue)">+52</span>&nbsp; {m("55 1234 5678")}<i class="cur"></i></span></div><p class="ap" style="margin-top:6px">10 dígitos</p></div>'
          '<div class="b con">Continuar</div>' + LEGAL)
TECL = '<div class="teclado">' + "".join(f"<b>{n}</b>" for n in "123456789") + f'<b class="z"></b><b>0</b><b class="z">{i("borrar")}</b></div>'


def clave(et, val, foco=False):
    return f'<div class="campo"><label>{et}</label><div class="in {"foco" if foco else ""}"><span>{val}</span><span class="ver">{i("ojo", "i20")}Mostrar</span></div></div>'


def cas(on, et, ayuda, leer="", filete=True):
    mk = i("palomita", "i16") if on else ""
    return f'<div class="cas"><span class="cj"><i class="{"on" if on else ""}">{mk}</i></span><div><div class="et">{et}</div><div class="ap {"filete" if filete else ""}" style="{"" if filete else "margin-top:4px"}">{ayuda}</div>{leer}</div></div>'


def leer(t, v="2026-12-21"):
    return f'<div class="leer">{t}{i("chev", "i20")}</div>'


C_AVISO = cas(True, "He leído y acepto el aviso de privacidad", "InnovAccess usa tu nombre, celular y pagos para darte acceso al portal y mostrarte lo que debes. El aviso completo explica tus derechos y cómo ejercerlos.<br>Versión " + m("2026-12-20"), leer("Leer el aviso"))
C_TERM = cas(True, "Acepto los términos y condiciones", "Cómo funciona el portal y el pago en línea por SPEI, con su cargo por servicio.<br>Versión " + m("2026-12-21"), leer("Leer los términos"))
CREAR = ('<div class="c8"><h1>Crea tu contraseña</h1><p style="color:var(--tenue)">Es tu primera vez aquí. Con ella entrarás la próxima vez.</p></div>'
         f'<div class="t" style="display:flex;justify-content:space-between;align-items:center;padding:4px 16px"><span>Celular <b class="m" style="font-weight:600">55 1234 5678</b></span><span class="b txt">Cambiar</span></div>'
         + '<div class="c8">' + clave("Contraseña", "••••••••••") + f'<div class="regla">{i("check", "i20")}8 caracteres o más</div><div class="regla">{i("check", "i20")}Al menos un número</div></div>' + clave("Repite la contraseña", "••••••••••")
         + '<div style="border-top:1px solid var(--linea);padding-top:8px" class="c8">' + C_AVISO + C_TERM
         + cas(False, "Acepto recibir notificaciones vía WhatsApp", "Opcional. Te escribimos antes de que venza tu pago. Lo quitas cuando quieras en Perfil.", filete=False) + '</div><div class="b con">Crear contraseña y entrar</div>')
DOC = (f'<div class="lin" style="justify-content:flex-start;gap:12px"><span class="ap">Versión {m("2026-12-20")}</span><span class="borr">Borrador</span></div><div class="doc"><h1 style="font-size:20px">Título del documento</h1>'
       '<p>Texto de ejemplo. Aquí se muestra el documento completo que manda la API, tal como está publicado, en una sola columna.</p><h3>Primera sección</h3><p>Texto de ejemplo con <b>negritas</b> y una liga: <span style="color:var(--primary);text-decoration:underline">correo@ejemplo.com</span>.</p>'
       '<div style="display:grid;gap:8px"><div style="padding-left:18px;text-indent:-14px">•&nbsp; Primer punto de una lista.</div><div style="padding-left:18px;text-indent:-14px">•&nbsp; Segundo punto de una lista, que puede ocupar dos renglones.</div></div><h3>Segunda sección</h3><p>Más texto de ejemplo. La lectura se desplaza con el dedo y el título se queda arriba.</p><p>Un párrafo más para mostrar el interlineado de lectura y el ancho del renglón en un celular.</p></div>')
REACEPTAR = ('<div class="c4"><h1>Actualizamos nuestros documentos</h1><p class="ap">Para seguir usando la app, lee y acepta las versiones vigentes.</p></div><div class="t" style="padding:8px 16px 0">' + C_AVISO + '</div><div class="t" style="padding:8px 16px 0">'
             + C_TERM.replace('<i class="on">' + i("palomita", "i16"), '<i class="">') + '</div><div class="b no">Continuar</div><div class="legal"><span class="b txt">Salir</span><span class="b txt" style="color:var(--tenue);font-weight:400;text-decoration:underline">Eliminar mi cuenta</span></div>')

# --- Pagar ---
def op(on, tit, det, monto):
    return f'<div class="op {"on" if on else ""}"><span class="r"></span><span><b>{tit}</b><br><span class="ap">{det}</span></span>{d(monto)}</div>'


def bloque(num, marca, pil, venc="", primero=False):
    b = "" if primero else "border-top:1px solid var(--linea);"
    return (f'<div class="c8" style="{b}padding:14px 0"><div class="lin"><b>TAG {m(num)} · {marca}</b>{pil}</div>{venc}' + op(True, "Mensualidad", "dic 2026 · a más tardar el 25 dic", "$500.00")
            + op(False, "Anualidad", "Cubre dic 2026 – nov 2027 · 12 meses", "$6,000.00") + "</div>")


VENC = f'<div class="venc"><span><b>Debes oct y nov 2026</b><br><span class="ap">2 × $500.00 · va en las dos opciones</span></span>{d("$1,000.00")}</div>'
RES = ('<div>' + fila("Mensualidades", "5 meses · 3 TAGs", "$2,500.00", "u") + fila("Cargo por servicio en línea", "IVA incluido · en la caja no se cobra", "$6.00", "cg")
       + '<div class="fila tot"><span>Total a transferir</span><span class="d" style="font-size:24px">$2,506.00</span></div></div>')
COM = '<p class="ap" style="border-top:1px solid var(--linea);padding-top:12px"><b style="color:var(--ink)">InnovAccess</b> (razón social de ejemplo) · Calle Ejemplo 100, Col. Demo. Aclaraciones las 24 horas: <u>55 0000 0000</u> · <u>pagos@ejemplo.com</u></p>'
C_PAGO = ('<div><p class="ap">Usamos tus datos para aplicar tu pago.</p>' + leer("Leer el aviso de privacidad")
          + '<p class="ap" style="min-height:48px;padding:4px 0;color:var(--ink)">Al generar la referencia aplican los <span style="color:var(--primary);font-weight:600;text-decoration:underline">términos y condiciones</span> que ya aceptaste.</p></div>')
APOYO = '<p class="ap">Elige qué pagas. Después te damos los datos para transferir desde tu banco.</p>'
TARJ1 = '<div class="t"><div class="th"><h2>Elige qué pagas de cada TAG</h2><span class="ap">3 TAGs</span></div><div style="padding:0 16px">' + bloque("0002 7781", "Honda Fit", MOR, VENC, True) + bloque("0004 2210", "Chevrolet Aveo", OK) + bloque("0005 1290", "Nissan Versa", OK) + "</div></div>"
TARJ2 = ('<div class="t p col"><h2>Resumen y pago</h2>' + RES + caja("regalo", "Las promociones aplican solo en caja.", '<span class="ap">En línea, la anualidad cobra los 12 meses.</span>')
         + f'<div style="display:flex;gap:10px"><span style="color:var(--primary)">{i("banco", "i20")}</span><div><b>Pagas por transferencia (SPEI)</b><br><span class="ap">Te damos CLABE y referencia, válidas 24 horas.</span></div></div>' + C_PAGO
         + f'<div class="b con">{i("banco", "i20")}Generar referencia de pago</div>' + COM + "</div>")
PAGARP = APOYO + TARJ1 + TARJ2


# --- Referencia SPEI ---
def cop(et, val, hecho=None, ult=False, mono=True):
    b = f'<div class="b listo">{i("palomita", "i20")}{hecho}</div>' if hecho else f'<div class="b out">{i("copiar", "i20")}Copiar</div>'
    return f'<div class="cop" style="{"border-bottom:0" if ult else ""}"><span class="ap" style="font-weight:600">{et}</span>{b}<span class="v {"m" if mono else ""}">{val}</span></div>'


def ref(estado, copiada=None):
    return (estado + '<div class="t"><div class="th"><h2>Datos para tu transferencia</h2></div><div style="padding:0 16px 16px" class="col"><div>' + cop("CLABE", "0121 8000 0012 3456 78", copiada) + cop("Banco", "BBVA", mono=False)
            + cop("Referencia (escríbela en el concepto)", "0000 1234 5678 9012 3456") + cop("Monto exacto", "$2,506.00", ult=True) + '</div>'
            + f'<div style="display:flex;gap:8px;align-items:center;font-weight:600"><span style="color:var(--primary)">{i("reloj", "i20")}</span>Vence el mar 22 dic 2026 a las 18:40</div>'
            + caja("alerta", "Transfiere el monto exacto: $2,506.00", "En una sola transferencia y con la referencia en el concepto. Si llega otro monto, no podemos aplicarlo y te lo devolvemos.", "aviso")
            + caja("banco", "¿Tu banco es BBVA?", f'Paga en «Pago de servicios» con el convenio {m("1234567")} y la referencia de arriba, en lugar de transferir a la CLABE.') + "</div></div>"
            + '<div class="t p col"><h2>Qué pagas</h2>' + RES + '<div class="c8"><div>1. Abre la app de tu banco y elige transferir (SPEI).</div><div>2. Agrega la CLABE. Pon el monto exacto y la referencia en el concepto.</div><div>3. Listo: cuando llegue, lo aplicamos y aquí verás tu ticket.</div></div>'
            + '<p class="ap">Esta pantalla se actualiza sola. Puedes cerrarla: tu referencia sigue en Inicio.</p><div class="b pel">Cancelar referencia</div></div>')


E_ESP = caja(GIRO, "Esperando tu transferencia", '<span class="ap">Revisado a las 18:42.</span>', "proc")
E_REV = caja(GIRO, "Revisando tu pago…", "", "proc")
E_RED = f'<div class="caja aviso">{i("sinred", "i20")}<div class="c4"><b>Sin conexión. Reintenta cuando tengas señal.</b><span class="ap" style="color:var(--ink)">Los datos de abajo siguen sirviendo. Revisado a las 18:42.</span><div class="b out" style="margin-top:4px">Reintentar</div></div></div>'
REF = '<p class="ap">Desde la app o la banca en línea de tu banco, antes de que venza la referencia.</p>'
DLG = ('<div class="velo"><div class="dlg"><h1 style="font-size:20px">El total cambió</h1><p>Lo que debes cambió mientras elegías. Revisa el total antes de transferir. Si ya transferiste, no lo canceles.</p>'
       '<div><div class="fila"><span>Antes</span><span class="d">$2,506.00</span></div><div class="fila u"><b>Ahora</b><span class="d" style="font-size:24px">$2,006.00</span></div></div>'
       '<p class="ap">Incluye el cargo por servicio en línea de $6.00.</p><div class="c8"><div class="b con">Seguir con $2,006.00</div><div class="b out">Cancelar este pago</div></div></div></div>')


def res(c, f, ic, tit, monto, cuerpo):
    return f'<div class="t res" style="--c:{c};--f:{f}"><span class="cir">{i(ic)}</span><h1>{tit}</h1><span class="g">{monto}</span>{cuerpo}</div>'


def dl(*xs):
    return '<div class="dl">' + "".join(f"<div><span>{a}</span><span>{b}</span></div>" for a, b in xs) + "</div>"


APL = res("var(--okInk)", "var(--okBg)", "palomita", "Pago aplicado", "$2,506.00", "<p>Recibimos tu transferencia. Tu pago ya está en tu cuenta y el ticket en Mis tickets.</p>"
          + dl(("Ticket", m("1351") + " · 21 dic 2026, 19:20"), ("Pagaste", "Mensualidades oct, nov y dic 2026 · 3 TAGs"), ("Total del ticket", d("$2,500.00")), ("Cargo por servicio en línea", d("$6.00")), ("<b style='color:var(--ink)'>Total pagado</b>", d("$2,506.00")),
               ("Tus TAGs", OK + '<br><span class="ap">' + m("0002 7781") + ", " + m("0004 2210") + ", " + m("0005 1290") + " · pagados hasta dic 2026</span>"), ("Método", "En línea · transferencia SPEI"))
          + '<div class="b con an">Ir a Inicio</div><div class="b out an">Ver el ticket</div>')
VEN = res("#4A4A4A", "#ECECEC", "reloj", "Tu referencia venció", "$2,506.00", "<p>No recibimos tu transferencia antes del mar 22 dic a las 18:40. No se aplicó ningún pago a tu cuenta.</p>"
          '<div class="caja an" style="text-align:left;display:block"><b>¿Ya transferiste?</b> No transfieras otra vez. Si el dinero llega, lo aplicamos si todavía corresponde; si no, te contactamos para devolverlo.</div>'
          '<div class="b con an">Generar otra referencia</div><div class="b out an">Ir a Inicio</div><p class="ap">También puedes pagar en la caja de tu privada, sin cargo por servicio.</p>')


# --- Tickets y Perfil ---
def tk(folio, fecha, met, monto, det="", anul=False, so="ios"):
    mt = f'<span class="d" style="{"text-decoration:line-through;color:var(--tenue)" if anul else ""}">{monto}</span>'
    an = ' <span class="rect">Anulado</span>' if anul else ""
    return (f'<div class="t" style="padding:14px 16px 10px"><div class="lin"><span>Ticket <b class="m" style="font-weight:600">{folio}</b>{an}</span><span class="ap">{fecha}</span></div><div class="lin" style="margin-top:4px"><span>{met}</span>{mt}</div>'
            + (f'<p class="ap" style="text-align:right">{det}</p>' if det else "") + f'<div style="display:flex;gap:8px;margin-top:8px"><div class="b out" style="flex:1">Ver PDF</div><div class="b out" style="flex:1">{i("comp_ios" if so == "ios" else "comp_and", "i20")}Compartir</div></div></div>')


def tickets(so):
    return ('<div class="c4"><h1>Mis tickets</h1><span class="ap">Tus pagos en la caja y en línea. Abre o comparte el PDF de cada uno.</span></div>' + tk("1351", "21 dic 2026", "En línea · SPEI", "$2,506.00", "$2,500.00 + $6.00 de cargo por servicio", so=so)
            + tk("1342", "15 nov 2026", "Efectivo", "$500.00", so=so) + tk("1318", "3 nov 2026", "Tarjeta", "$500.00", anul=True, so=so) + '<div class="b out">Ver más</div>')


def dato(a, b):
    return f'<div class="dato"><span>{a}</span><span>{b}</span></div>'


def acc(a, ic="chev", cls=""):
    return f'<div class="acc"><span style="{cls}">{a}</span>{i(ic) if ic else ""}</div>'


PERFIL = ('<h1>Perfil</h1><div class="t"><div class="th"><h2>Tus datos</h2></div>' + dato("Nombre", "Ana López Ruiz") + dato("Celular", m("55 1234 5678") + '<br><span class="ap">Para cambiarlo, acércate a la caja.</span>') + dato("Unidad", "CN-031")
          + '<div class="dato"><span>Tenencia</span><span class="lin" style="justify-content:flex-end"><b style="color:#7A4F00;font-weight:600">Falta dato</b><span class="b out">Completar</span></span></div><div class="dato"><span>Privada</span><span class="lin" style="justify-content:flex-end">Demo Norte<span class="b out">Cambiar</span></span></div></div>'
          + '<div class="t"><div class="th"><h2>Avisos</h2></div><div class="p" style="display:flex;gap:12px;align-items:center"><div class="c4" style="flex:1"><span>Recibir avisos de pago por WhatsApp</span><span class="ap">Te escribimos al 55 •••• 5678 antes de que venza tu pago.</span></div><span class="sw"></span></div></div>'
          + '<div class="t"><div class="th"><h2>Tu cuenta</h2></div>' + acc("Cambiar contraseña") + acc("Salir", "salir") + acc("Eliminar mi cuenta", "", "color:var(--error);font-weight:600") + "</div>"
          + '<div class="t"><div class="th"><h2>Legal</h2></div>' + acc("Aviso de privacidad") + acc("Términos y condiciones") + '</div><p class="ap" style="text-align:center">InnovAccess · Versión 1.0.0</p>')

MARCA = " Las marcas rojas de los lados dicen hasta dónde se ve sin desplazar."
I, A = "iPhone, 390 × 844", "Android, 360 × 800"
F = {
    "01-inicio": [fig("Inicio con adeudo", I, tel(INICIO, tab="Inicio"), "<b>Base:</b> 025, frame 01. <b>Cambia:</b> la barra azul cubre la zona de la hora, el pie legal pasa a Perfil y se jala hacia abajo para actualizar." + MARCA),
                  fig("Inicio con adeudo", A, tel(INICIO, "and", tab="Inicio", hora="9:41"), "<b>Android:</b> igual a 360. Solo cambian las zonas del sistema arriba y abajo.", "and")],
    "02-inicio-estados": [fig("Esperando la transferencia", I, tel(HOLA + debes("$2,500.00", "Al lun 21 dic 2026 · 3 TAGs", ESPERA, DESG) + tus(3, T1, T2, T3), tab="Inicio"), "<b>Base:</b> 025, frame 09, sin cambios de contenido."),
                          fig("Un TAG en revisión", I, tel(HOLA + debes("$500.00", "Al lun 21 dic 2026 · 1 TAG", PAGAR, "<div>" + fila("TAG " + m("0004 2210") + " · Chevrolet Aveo", "dic 2026", "$500.00") + fila("Total", "", "$500.00", "tot") + "</div>" + ENREV) + tus(2, TREV, T2), tab="Inicio"),
                              "<b>Nuevo:</b> el portal no muestra el caso «en revisión» que ya manda la API. Sin este bloque, el TAG diría «No debes nada».")],
    "03-entrar": [fig("Entrar con el teclado abierto", I, tel(ENTRAR, ent=True, abajo=TECL), "<b>Base:</b> 031, frame 01. «Continuar» queda arriba del teclado. Los documentos legales van aquí porque la app no tiene pie de página."),
                  fig("Entrar", A, tel(ENTRAR.replace('foco', '').replace('<i class="cur"></i>', ''), "and", ent=True, corte=True), "<b>Android:</b> al cerrar el teclado, los enlaces siguen en su lugar.", "and")],
    "04-crear-cuenta": [fig("Crea tu contraseña", I, tel(CREAR, ent=True), "<b>Base:</b> 031, frame 11, y 025, frame 15. <b>Cambia:</b> el enlace dentro de la casilla pasa a un botón propio («Leer el aviso»): con el dedo era fácil marcar la casilla sin querer." + MARCA)],
    "05-documento": [fig("Documento legal", I, tel(DOC, titulo="Aviso de privacidad"), "<b>Base:</b> 023, frame 03. Se abre encima y al volver lo escrito sigue ahí. El texto llega de la API; este es de relleno. «Borrador» sale solo si la API lo marca."),
                     fig("Documento legal", A, tel(DOC, "and", titulo="Aviso de privacidad"), "<b>Android:</b> flecha y título a la izquierda. También se vuelve con el gesto o el botón del sistema.", "and")],
    "06-reaceptar": [fig("Volver a aceptar", I, tel(REACEPTAR, ent=True), "<b>Base:</b> 025, frame 16, y 023, frame 04. Una tarjeta por documento pendiente. Sin la lista «Qué cambió»: la API no la manda y la app no guarda copias.")],
    "07-pagar": [fig("Pagar en línea", I, tel(PAGARP, titulo="Pagar en línea"), "<b>Base:</b> 025, frame 02. <b>Cambia:</b> sin casilla; los términos ya se aceptaron en la cuenta y solo se vuelven a pedir si cambian. Toda la frase abre el documento. El título sube a la barra y no hay pestañas abajo." + MARCA),
                 fig("El total cambió", I, tel(PAGARP, titulo="Pagar en línea", corte=True, velo=DLG), "<b>Nuevo:</b> lo pide el AC-7. Sale antes de mostrar la CLABE, si el total creado no es el que se vio.")],
    "08-referencia-spei": [fig("Datos para transferir", I, tel(REF + ref(E_ESP, "Copiada"), titulo="Transfiere $2,506.00", hora="18:42"), "<b>Base:</b> 025, frame 07. <b>Cambia:</b> el estado sube al principio, porque es lo que se busca al volver del banco; y se invierte el orden del aviso de monto exacto y el de BBVA. Al copiar, vibra y el botón dice «Copiada» 3 s." + MARCA),
                           fig("Al volver del banco", I, tel(REF + ref(E_REV), titulo="Transfiere $2,506.00", corte=True, hora="18:45"), "Al regresar a la app se consulta de inmediato. Si ya llegó, esta pantalla cambia sola a «Pago aplicado»."),
                           fig("Sin conexión", A, tel(REF + ref(E_RED), "and", titulo="Transfiere $2,506.00", corte=True, hora="18:45"), "Los datos no se borran: se pueden seguir copiando.", "and")],
    "09-desenlace": [fig("Pago aplicado", I, tel(APL, titulo="Tu pago"), "<b>Base:</b> 025, frame 10. Volver lleva a Inicio, nunca a la referencia ya usada."),
                     fig("Referencia vencida", I, tel(VEN, titulo="Tu pago"), "<b>Base:</b> 025, frame 12. Cancelada, devolución y rechazada usan esta misma tarjeta con su color, ícono y texto (ver el spec).")],
    "10-tickets": [fig("Mis tickets", I, tel(tickets("ios"), tab="Tickets"), "<b>Base:</b> 025, frame 17, y 020, frame 15. <b>Cambia:</b> «PDF» se vuelve «Ver PDF» y «Compartir»."),
                   fig("Mis tickets", A, tel(tickets("and"), "and", tab="Tickets"), "<b>Android:</b> su propio ícono de compartir. «Ver PDF» abre la app de PDF del teléfono.", "and")],
    "11-perfil": [fig("Perfil", I, tel(PERFIL, tab="Perfil"), "<b>Base:</b> 021, frame 13, y 020, frame 17. <b>Cambia:</b> tarjeta «Legal» en lugar del pie, y la versión de la app al final." + MARCA)],
    "12-texto-grande": [fig("Inicio con el texto al 200 %", A, tel(HOLA + debes("$2,500.00", "Al lun 21 dic 2026 · 3 TAGs", PAGAR, DESG) + tus(3, T1), "and", tab="Inicio", e2=True), "Desde 130 % los renglones de dos columnas pasan a una: el monto baja. La píldora baja de renglón. El total grande se ajusta al ancho. La barra y las pestañas crecen solo hasta 130 %.", "and")],
}


def pagina(titulo, cuerpo, cls=""):
    return f'<!doctype html>\n<html lang="es-MX"><head><meta charset="utf-8"><title>{titulo}</title><link rel="stylesheet" href="app.css"></head><body><main id="lienzo" class="{cls}">{cuerpo}</main></body></html>\n'


def guarda(n, s):
    with open(os.path.join(AQUI, n), "w", encoding="utf-8", newline="\n") as f:
        f.write(s)


for n, figs in F.items():
    guarda(n + ".html", pagina(n, "".join(figs)))

# Hoja resumen para aprobar desde un celular.
H = [("1. Inicio", "Lo que debes, cómo pagarlo y si cada TAG abre la pluma.", tel(INICIO, tab="Inicio", corte=True)),
     ("2. Crear cuenta", "Contraseña y documentos en una sola pantalla.", tel(CREAR, ent=True, corte=True)),
     ("3. Aviso y términos", "Se leen dentro de la app, con o sin sesión.", tel(DOC, titulo="Aviso de privacidad", corte=True)),
     ("4. Pagar", "Eliges por TAG. El cargo y el total se ven antes de pagar.", tel(PAGARP, titulo="Pagar en línea", corte=True)),
     ("5. Transferir", "Se copia cada dato. Al volver del banco, la app revisa sola.", tel(REF + ref(E_ESP, "Copiada"), titulo="Transfiere $2,506.00", corte=True, hora="18:42")),
     ("6. Pago aplicado", "El desglose completo y el ticket.", tel(APL, titulo="Tu pago", corte=True)),
     ("7. Tickets", "Ver o compartir el PDF.", tel(tickets("ios"), tab="Tickets", corte=True)),
     ("8. Perfil", "Datos, avisos, contraseña, salir y documentos legales.", tel(PERFIL, tab="Perfil", corte=True))]
rej = "".join(f'<div><p class="n">{a}</p><p class="x">{b}</p><div class="z">{t}</div></div>' for a, b, t in H)
guarda("00-resumen.html", pagina("Resumen", '<p class="ht">App de residentes</p><p class="hs">Los diseños del portal, llevados a iPhone y Android. Datos de ejemplo.</p><div class="rej">' + rej + "</div>"
       '<div class="dec"><b>Qué cambia contra el portal</b><ul><li>El aviso y los términos pasan del pie de página a Entrar y a Perfil.</li><li>Colores y logo de InnovAccess; hoy la app es verde y dice Keyloop.</li><li>Al pagar, el estado va arriba, para verlo al volver del banco.</li>'
       '<li>Un TAG «en revisión» se avisa. El portal hoy no lo dice.</li><li>Al pagar no hay casilla: los términos se aceptan una vez y solo se piden otra vez si cambian.</li><li>Si el total cambia mientras pagas, la app pregunta antes de seguir.</li></ul></div>', "hoja"))
guarda("mockups.html", pagina("Índice", '<div style="font-size:18px;line-height:2"><h1>App de residentes · spec 055</h1>' + "".join(f'<a href="{n}.html">{n}</a><br>' for n in ["00-resumen", *F]) + "</div>"))
