#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autora: Vania Pasapera Rebaza.
# Descripción: Script para revisar cinco secuencias y contar cuántas inician con ATG.

IDS=(s1 s2 s3 s4 s5)
SECUENCIAS=(ATGAAA GGCTTA ATGCCC TTAGCA ATGGGG)
ATG=0

for I in "${!SECUENCIAS[@]}"
do
    if [ "${SECUENCIAS[$I]:0:3}" = ATG ]
    then
        echo "${IDS[$I]}: inicia con ATG"
        ((ATG+=1))
    else
        echo "${IDS[$I]}: no inicia con ATG"
    fi
done
echo "Secuencias con ATG: $ATG"
