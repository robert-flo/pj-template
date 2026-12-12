{{CARRIL}} — Prompt para WK   <!-- primera línea: el carril, fijo por toda la vida del carril: «Carril A - <nombre corto> (#N)», y el rol al que va este prompt -->

Importante: sin firma ni pie de agente o plataforma en commits, PRs ni comentarios. Nada de `agente: … · plataforma: …`, ni `Co-authored-by`, ni «Made with Cursor». Escribí como una persona.

## Modo de trabajo (vale para todo el cambio)

- el cambio más pequeño que resuelve el problema
- un test que falla antes de tocar código (si un test honesto no es práctico, no escribas uno falso)
- arregla la causa raíz, no el síntoma
- si dos arreglos que comparten una premisa fallan el mismo gate, escribe la premisa en una frase y elimínala antes de seguir
- Antes de abrir el PR itera hasta que TUS gates pasen limpios, re-corriendo los comandos tras cada cambio
- Regla dura: todo hallazgo de un run real (dispatch, CI, push, instalación) se convierte en aserción estática en la suite antes de abrir el PR, para que esa clase de fallo no vuelva
- Apunta al estado final verificable, no a pasos
- Antes de tocar cada repo, verificá commits y PRs recientes por si otro agente ya trabajó: si pasó, reportalo y pará

Hola, necesito que resolvás {{TAREA_CORTA}}.

## Tarea

{{TIPO_Y_URL}}   <!-- spec #N con sus sub-issues #a, #b, #c; o issue trivial #N -->
Leelo completo, con todos sus sub-issues, antes de empezar. {{PROBLEMA}}

## Contexto

{{CONTEXTO}}   <!-- de dónde viene, molde ya probado si lo hay, estado destino -->

## Antes de empezar

- Leé {{GUIAS}} del repo, si existen, y seguí sus reglas.
{{REGLAS_AGENTS}}

## Rama

{{INSTRUCCION_RAMA}}   <!-- spec: trabajá en la rama del spec <número>-<slug>, que ya existe; trivial: issue/<N>-<slug> desde la rama por defecto -->
Nunca hagas commit ni push directo a {{RAMA_POR_DEFECTO}}.

## Qué cambiar y qué NO tocar

{{QUE_CAMBIAR}}   <!-- spec: los sub-issues en el orden de sus bloqueos -->

{{QUE_NO_TOCAR}}
No cambies el comportamiento de nada más.

## Resultado esperado   <!-- opcional -->

{{RESULTADO_ESPERADO}}

## Fuera de alcance   <!-- opcional -->

{{FUERA_DE_ALCANCE}}

## Commits

- El autor de cada commit es Roberto Flores <25asab015@ujmd.edu.sv>. Si en el clon `git config user.name` o `git config user.email` no coinciden, configuralos ahí. No uses `--author` para disimular otra identidad.
- El mensaje sigue {{FORMATO_COMMIT}}.
{{MENSAJE_COMMIT_EXACTO}}
- El aviso de firma de arriba vale para cada commit, PR y comentario.

## Tests

Corré exactamente esto:

{{COMANDOS_TEST}}

Si no podés correr alguno, decilo. No inventes un comando que no hayas visto en el repo. Los que fallen también en la rama por defecto, anotalos para que los ignore.

## PR

- Abrí un solo PR de la rama del spec hacia {{RAMA_POR_DEFECTO}} (en un trivial, de tu rama; en un fix, actualizá el PR ya abierto). No lo dejes en draft.
- El body va con `/pr`: `## Summary`, `## Evidence` (qué corriste y su salida; si pedí un run real, el id o el link) y `## Merge Danger` con `**Door:**` (two-way o one-way) y `**Blast Radius:**` (Low, Medium o High).
- En el body: {{CIERRE}}.   <!-- Closes #spec y Closes de cada sub-issue -->
- Las capturas y videos de prueba van a `robert-flo/assets`, en `<repo>/pr-<número>/<archivo>` (push directo a main, solo agregar), y se embeben con `https://raw.githubusercontent.com/robert-flo/assets/main/<repo>/pr-<número>/<archivo>`. Nunca imágenes commiteadas en el repo del código.
- No mergees el PR. Lo revisa un RV en otro cloud agent.

## Límites duros

- Nunca uses `push --force` (ni `--force-with-lease`).
- No mergees.
- Los secretos y los settings son míos: no los toques. Si el trabajo depende de algo que no está, declaralo pendiente y avisame.
- Si algo no existe o un supuesto no se cumple, NO lo inventes: declaralo pendiente y avisame.

## Respuesta final

Cuando termines, respondeme con este formato y nada más:

- Primera línea, el veredicto, una sola frase que resume el estado (legible de un vistazo, sin relatar el trabajo): «Veredicto: <estado>.» Por ejemplo: «Veredicto: PR abierto, CI verde, 0 hallazgos, 0 pendientes.» o «Veredicto: PR abierto, CI rojo (check), 1 desajuste en el comando de test, 2 pendientes.»
- Segunda línea, los hechos, siempre con esta forma: «PR: <link> — rama: <rama>, cierra: <#spec y sub-issues>, Door: <two-way/one-way>, Blast Radius: <Low/Medium/High>, sha del último commit: <sha completo>, CI <verde/rojo> (<qué jobs>).»
- RESULTADO
  - Un párrafo por commit, del más viejo al más nuevo:
    <sha corto> (<sub-issue>): <qué cambió y por qué>. Archivos: <...>. Test nuevo: <...> (o «ninguno»).
  - Tests, una línea por comando:
    - <nombre>: <ok/fail> — <qué valida>, <si falla, por qué y si falla también en la rama por defecto>
- HALLAZGOS
  - Hallazgo: <lo que encontraste y no estaba en el pedido>.
  - Pendiente: <lo que no hiciste>.
  - Si un hallazgo o un pendiente es un desajuste o un dato errado (en las órdenes, en el repo o en un supuesto), la línea siguiente es obligatoria: «Propuesta: <el arreglo concreto>.» No lo apliques si está fuera de alcance; solo proponelo.
  - Si no hay hallazgos ni pendientes, escribí: «HALLAZGOS: ninguno».
Sin saludo ni resumen al final.
