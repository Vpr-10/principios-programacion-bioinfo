#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autora: Vania Pasapera Rebaza.
# Descripción: Script para clasificar cinco muestras y contar cuántas hay en cada
# categoría.

MUESTRAS=(P01 P02 P03 P04 P05)
CONC=(12 25 50 51 8)


for I in "${!MUESTRAS[@]}"
do
    if [ ${CONC[$I]} -lt 20 ]
    then
        echo "${MUESTRAS[$I]}: ${CONC[$I]} ng/µL -> baja"
        ((BAJA+=1))

    elif [ ${CONC[$I]} -le 50 ]
    then
        echo "${MUESTRAS[$I]}: ${CONC[$I]} ng/µL -> media"
        ((MEDIA+=1))
    else
        echo "${MUESTRAS[$I]}: ${CONC[$I]} ng/µL -> alta"
        ((ALTA+=1))
    fi
done

echo "Baja -> $BAJA | Media -> $MEDIA | Alta -> $ALTA"
