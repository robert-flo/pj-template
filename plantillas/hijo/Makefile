# Atajos del meta-repo hijo: cada target llama a ./pj. Lo manda robert-flo/pj-template
# (plantillas/hijo/Makefile); no lo edités en el hijo (./pj check lo compara).
# Targets propios del hijo: local.mk (no es parte del molde; make sync no lo pisa).
# Para actualizar antes de abrir un agente: make listo a-pm  /  make listo c-pm (o ac-pm / cc-pm)
# Argumentos extra: make a-pm ARGS="--print hola"  /  make c-pm ARGS="…"
.DEFAULT_GOAL := help
# Binario de pj-trio para fleet/resume/watch/publish-handoff; cambialo sin editar este archivo: make fleet PJ_TRIO=<ruta>
PJ_TRIO ?= pj-trio
.PHONY: help a-pm a-wk a-rv a-os ac-pm c-pm c-wk c-rv c-os cc-pm listo onboard sync check clean fleet resume watch publish-handoff

help:
	@awk 'BEGIN {FS = ":.*## "; first=ARGV[1]} \
		FNR==1 && FILENAME != first {pending=1} \
		FILENAME != first && pending && /^##@/ {pending=0} \
		FILENAME != first && pending && /^[a-z0-9-]+:.*## / {if (n++) printf "\n"; printf "Locales (%s)\n", FILENAME; pending=0} \
		/^##@/ {if (n++) printf "\n"; printf "%s\n", substr($$0, 5)} \
		/^[a-z0-9-]+:.*## / {printf "  %-9s %s\n", $$1, $$2}' \
		$(MAKEFILE_LIST)

##@ Agentes — agy
a-pm: ## Abre el PM en agy al instante (--solo, sin pull ni listo)
	@./pj agy pm --solo $(ARGS)
a-wk: ## Abre el WK en agy al instante (--solo, sin pull ni listo)
	@./pj agy wk --solo $(ARGS)
a-rv: ## Abre el RV en agy al instante (--solo, sin pull ni listo)
	@./pj agy rv --solo $(ARGS)
a-os: ## Abre el OS (oneshot) en agy al instante (--solo, sin pull ni listo)
	@./pj agy os --solo $(ARGS)

##@ Agentes — Cursor
c-pm: ## Abre el PM en Cursor al instante (--solo, sin pull ni listo)
	@./pj cursor pm --solo $(ARGS)
c-wk: ## Abre el WK en Cursor al instante (--solo, sin pull ni listo)
	@./pj cursor wk --solo $(ARGS)
c-rv: ## Abre el RV en Cursor al instante (--solo, sin pull ni listo)
	@./pj cursor rv --solo $(ARGS)
c-os: ## Abre el OS (oneshot) en Cursor al instante (--solo, sin pull ni listo)
	@./pj cursor os --solo $(ARGS)

##@ Agentes — handoff
ac-pm: ## Abre el PM Orquestador en agy en modo handoff (prompts cloud para WK/OS/RV)
	@./pj agy pm --solo --handoff $(ARGS)
cc-pm: ## Abre el PM Orquestador en Cursor en modo handoff (prompts cloud para WK/OS/RV)
	@./pj cursor pm --solo --handoff $(ARGS)

##@ Home Repo
listo: ## git pull + template + genera + hooks + enlaces de agy + clona + check
	@./pj listo $(ARGS)
onboard: ## Entrevista del PM (onboarding.yml); idempotente
	@./pj onboard $(ARGS)
sync: ## Actualiza template_ref al último main de pj-template, copia el molde y corre ./pj check
	@./pj sync $(ARGS)
check: ## Corre ./pj check sobre el meta-repo hijo
	@./pj check
clean: ## Deshace ./pj listo (ARGS=--onboarding: también el onboarding)
	@./pj clean $(ARGS)

##@ Flota (pj-trio)
fleet: ## Estado real de la flota pj-trio (ARGS="--activos --json --no-gh")
	@$(PJ_TRIO) fleet . $(ARGS)
resume: ## Releva agente caído/sin cuota (ARGS="<clave> --kind cursor")
	@$(PJ_TRIO) resume . $(ARGS)
watch: ## Observa .trio y alerta con notify-send (ARGS="--loop --ticket …")
	@$(PJ_TRIO) watch . $(ARGS)
publish-handoff: ## Publica .trio/<clave> vía PR (ARGS="<ticket> [--dry-run]")
	@$(PJ_TRIO) publish-handoff . $(ARGS)

# local.mk son los targets propios del repo. No forma parte del molde, así que
# make sync nunca lo pisa; se commitea en el hijo.
-include local.mk
