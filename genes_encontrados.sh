#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autora: Vania Pasapera Rebaza.
# Descripción: Script para recorrer una lista de datos, buscar genes e imprimir
# si se encontraron o no.

GEN=(mecA vanA tetM)

for I in "${!GEN[@]}"
do
    if grep -q "${GEN[$I]}" resistencias.txt
    then
         echo "${GEN[$I]}: encontrado."
    else
         echo "${GEN[$I]}: no encontrado."
    fi
done
