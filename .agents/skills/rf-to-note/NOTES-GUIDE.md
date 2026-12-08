# Guía de notas customer-facing (`vault/notes/`)

Fuente de verdad para `/rf-to-note` en los vaults públicos de **kaku** (`kaku-app/vault`) y **haku** (`haku-os/haku`). Aplica solo a notas de cara al usuario final: las entradas de bitácora interna viven en `vault/memos/` y siguen `docs/memos.md`.

## Qué es una nota

Un memo explica a otro ingeniero qué entendiste y por qué cambiaste la arquitectura. Una nota habla directo al **usuario final** (alguien que puede no ser técnico o que llega a una PC limpia) y responde una sola pregunta:

> "Hay una nueva funcionalidad o herramienta: qué gano con ella y qué pasos exactos debo seguir para instalarla o aprovecharla hoy."

## La prueba del usuario final

Imaginá que le pasás el link a tu jefe o a un compañero con su propia PC. Sin preguntarte nada por chat, tiene que poder:

1. Entender en el primer párrafo qué problema resuelve y qué va a obtener al terminar.
2. Saber exactamente qué necesita antes de empezar (sistema operativo, cuenta, permisos o herramientas previas).
3. Seguir los pasos en orden copiando y pegando comandos o ajustes verificados, entendiendo en lenguaje humano qué hace cada bloque antes de correrlo.
4. Confirmar por sí mismo que cada paso funcionó antes de pasar al siguiente.

## Estructura

Organizá la nota por bloques lógicos del recorrido del usuario, nunca un bloque por commit ni por repositorio interno:

1. **Apertura directa:** un párrafo breve con qué vas a lograr y una lista corta de los resultados concretos (3 a 5 puntos).
2. **Requisitos (si aplica):** sistema operativo, privilegios o pasos previos mínimos.
3. **Pasos numerados por capacidad o fase:**
   - Explicación breve en lenguaje humano (con una analogía simple la primera vez que aparezca un concepto técnico como WAL, MCP, GPG o ACL).
   - Comandos o bloques de configuración listos para copiar y pegar, verificados contra la evidencia real de la sesión.
   - Recuadro **`Cómo comprobar que funcionó`** al cierre de cada paso con una señal observable (comando, salida esperada o cambio visible en pantalla).
4. **Actualizaciones, respaldo o cuidados clave (cuando aplique):** cómo mantenerlo al día y qué no hacer para evitar errores comunes.

## Voz y estilo

- Español claro, cercano y sin jerga innecesaria.
- Explicar el porqué en una frase antes de pedir un comando; evitar muros de teoría.
- Comandos, rutas, nombres de paquetes y salidas reales: verificar cada dato en el entorno o en el código, nunca adivinar.

## Privacidad (vaults públicos)

Tanto `kaku` como `haku` se publican en Internet:

- Enlazar solo repositorios, releases y recursos públicos.
- Omitir nombres, URLs, PRs e inventarios de repositorios privados (`HR-*`, repos de datos privados), secretos, tokens o rutas personales ajenas al procedimiento acordado.
- Cuando un paso involucre carpetas o repositorios privados del lector, usar placeholders claros (`/ruta/a/tu-repo-privado`, `TU_USUARIO`) o las rutas acordadas explícitamente con Roberto.

## Formato Daybook

- **Nombre de archivo:** título legible en `vault/notes/<Título>.md`, sin prefijo de fecha (las fechas son para `vault/memos/`).
- **Frontmatter estándar:**

```yaml
---
date: YYYY-MM-DD
summary: Resumen de una o dos líneas para el índice y la tarjeta social.
tags: [tema, guia]
draft: false
toc: true
lang: en_US
---
```

## Checklist final

- [ ] ¿Se eligió explícitamente el vault (`kaku` o `haku`)?
- [ ] ¿El primer párrafo deja claro qué obtiene el usuario final?
- [ ] ¿Cada paso tiene explicación humana, comandos reales verificados y «Cómo comprobar que funcionó»?
- [ ] ¿Se evitó cualquier enlace o nombre de repositorio privado o secreto?
- [ ] ¿El frontmatter tiene `date`, `summary`, `tags`, `draft: false`, `toc: true` y `lang: en_US`?
- [ ] ¿Pasó el build del sitio y se reportó el link clicable del navegador?
