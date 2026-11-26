#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autora: Vania Pasapera Rebaza.
# Descripción: Script para revisar tres archivos y clasificarlos como OK, VACÍO o FALTA.

ARCHIVOS=("muestras.fasta" "vacio.fasta" "faltante.fasta")
touch vacio.fasta

for A in "${ARCHIVOS[@]}"
do
    if [ -f  "$A" ] && [ -s "$A" ]
    then
         echo "$A: OK"
    elif [ -f "$A" ]
    then
         echo "$A: VACÍO"
    else
         echo "$A: FALTA"
    fi
done

