#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autores: Vania Pasapera Rebaza y Rodolfo Nuñez Romani.
# Descripción: Script para la caracterización génica y funcional e identificación de
# candidatos potencialmente asociados a virulencia y resistencia microbiana a partir de
# un archivo .gbk / .gb.

echo ""
echo "			REPORTERO GENBANK			"
echo "		Caracterización génica y funcional		"

echo "								"
echo "============ RECEPCIÓN Y VALIDACIÓN DEL INPUT ============"

if [ "$#" -ne 1 ]; then
    echo "ERROR: Debe proporcionarse un único archivo.gbk / .gb"
    exit 1
else
    echo "ÉXITO: Un único archivo .gbk / .gb"
fi

INPUT="$1"

if [ -f "$INPUT" ] && [ -s "$INPUT" ]; then
    echo "ÉXITO: El archivo existe."
else
    echo "ERROR: El archivo no existe o existe y está vacío."
    exit 1
fi

EXTENSION="${INPUT##*.}"

if echo "$EXTENSION" | grep -qiE '^(gbk|gb)$'; then
   echo "ÉXITO: Formato .gbk / .gb"
else
   echo "ERROR: Revisar formato de entrada .gbk / .gb"
   exit 1
fi

ARCHIVO="${INPUT##*/}"
MUESTRA="${ARCHIVO%.*}"

echo "Archivo de entrada: $ARCHIVO"
echo "Muestra: $MUESTRA"

echo ""
echo "========== VALIDACIÓN DEL CONTENIDO GENBANK =============="

MARCADORES=("LOCUS" "FEATURES" "ORIGIN" "//")
PATRONES=('^LOCUS[[:space:]]+' '^FEATURES[[:space:]]+' '^ORIGIN[[:space:]]*$' '^//[[:space:]]*$')
ERROR_ESTRUCTURA=0

for ((I=0; I<${#MARCADORES[@]}; I++)); do
    if grep -qE "${PATRONES[$I]}" "$INPUT"; then
        echo "ÉXITO: Marcador ${MARCADORES[$I]} encontrado."
    else
        echo "ERROR: No se encontró el marcador ${MARCADORES[$I]}"
        ERROR_ESTRUCTURA=1
    fi
done

if [ "$ERROR_ESTRUCTURA" -ne 0 ]; then
    echo "ERROR: No se identificaron todos los marcadores estructurales"
    exit 1
else
   echo "ÉXITO: Se identificaron todos los marcadores estructurales."
fi

echo ""
echo "=========== EVALUACIÓN DE RECURSOS DEL SISTEMA ==========="

echo "Directorio actual: $(pwd)"
echo ""
echo "Contenido del directorio:"
ls -lh
echo ""
TAMANO=$(du -sh -- "$INPUT" | grep -o '^[^[:space:]]*')
echo "Tamaño del archivo: $TAMANO"
echo ""
echo "Espacio disponible en disco:"
df -h .

echo ""
echo "================ PREPARACIÓN DEL ENTORNO ================="

RESULTADOS="resultados/$MUESTRA"
mkdir -p "$RESULTADOS"

REPORTE="$RESULTADOS/reporte_integral.txt"
CDS="$RESULTADOS/.cds_intermedio.tsv"
VIRULENCIA="$RESULTADOS/02_candidatos_virulencia.tsv"
RESISTENCIA="$RESULTADOS/03_candidatos_resistencia.tsv"

printf 'registro\tlocus_tag\tgene\tgene_synonym\tproduct\tprotein_id\tlocation\tEC_number\tanotacion\tphenotype\testado_CDS\n' > "$CDS"
printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tevidencia\n' > "$VIRULENCIA"
printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tevidencia\n' > "$RESISTENCIA"
echo "ÉXITO: Se ha establecido el entorno de trabajo:"

echo ""
echo "==========================================================" > "$REPORTE"
echo "           REPORTE INTEGRAL - ANÁLISIS GENBANK            " >> "$REPORTE"
printf "=========================================================\nArchivo de entrada: %s\nMuestra: %s\nFecha de ejecución: %s\n" "$ARCHIVO" "$MUESTRA" "$(date)" >> "$REPORTE"

echo ""
echo "============ ANÁLISIS 01: RECUPERACIÓN DE CDS ============" | tee -a "$REPORTE"

if sed -n '/^LOCUS/,/^ORIGIN/p' "$INPUT" |
awk '
BEGIN {
    FS = " "; EN_CDS = 0
}
{
    sub(/\r$/, "", $0)
    if ($1 == "LOCUS") {
        REGISTRO = $2
    }
    NUEVO_FEATURE = 0; FEATURE = ""
    if ($1 == "ORIGIN") {
        NUEVO_FEATURE = 1
        FEATURE = "FIN"
    }
    else if (substr($0,1,5) == "     " && substr($0,6,1) != " ") {
        NUEVO_FEATURE = 1
        FEATURE = $1
    }
    if (NUEVO_FEATURE == 1) {
        if (EN_CDS == 1) {
            if (LOCUS_TAG == "") LOCUS_TAG = "ND"
            if (GENE == "") GENE = "ND"
            if (SYNONYM == "") SYNONYM = "ND"
            if (PRODUCT == "") PRODUCT = "ND"
            if (PROTEIN_ID == "") PROTEIN_ID = "ND"
            if (EC_NUMBER == "") EC_NUMBER = "ND"
            if (PHENOTYPE == "") PHENOTYPE = "ND"
            UBICACION = LOCATION
            gsub(/[[:space:]]/, "", UBICACION)
            if (UBICACION == "")
                UBICACION = "ND"
            ANOTACION = ""
            if (FUNCTION != "")
                ANOTACION = "function=" FUNCTION
            if (NOTE != "") {
                if (ANOTACION != "")
                    ANOTACION = ANOTACION "; "
                ANOTACION = ANOTACION "note=" NOTE
            }
            if (ANOTACION == "")
                ANOTACION = "ND"
            ESTADO_CDS = "Completo"
            if (PSEUDOGENICO == 1 && (PARCIAL == 1 || UBICACION ~ /[<>]/))
                ESTADO_CDS = "Parcial; Pseudogénico"
            else if (PSEUDOGENICO == 1)
                ESTADO_CDS = "Pseudogénico"
            else if (PARCIAL == 1 || UBICACION ~ /[<>]/)
                ESTADO_CDS = "Parcial"
            printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
            REGISTRO, LOCUS_TAG, GENE, SYNONYM, PRODUCT, PROTEIN_ID, \
            UBICACION, EC_NUMBER, ANOTACION, PHENOTYPE, ESTADO_CDS
        }
        EN_CDS = 0
        if (FEATURE == "CDS") {
            EN_CDS = 1
            LOCATION = substr($0,22)
            LOCUS_TAG = GENE = SYNONYM = PRODUCT = PROTEIN_ID = EC_NUMBER = FUNCTION = NOTE = PHENOTYPE = ""
            QNAME = ""; QVALUE = ""
            QUALIFIER_INICIADO = 0; PSEUDOGENICO = 0; PARCIAL = 0
        }
        next
    }
    if (EN_CDS == 1) {
        GUARDAR = 0
        if (substr($0,22,1) == "/") {
            QUALIFIER_INICIADO = 1
            QLINE = substr($0,23)
            POSICION = index(QLINE,"=")
            if (POSICION > 0) {
                QNAME = substr(QLINE,1,POSICION-1)
                QVALUE = substr(QLINE,POSICION+1)
            }
            else
            {
                QNAME = QLINE
                QVALUE = ""
            }
            gsub(/[ \t]/,"",QNAME)
            sub(/[[:space:]]+$/,"",QVALUE)
            if (QNAME == "pseudo" || QNAME == "pseudogene")
                PSEUDOGENICO = 1
            if (QNAME == "partial")
                PARCIAL = 1
            if (QVALUE == "" ||
                substr(QVALUE,1,1) != "\"" ||
                substr(QVALUE,length(QVALUE),1) == "\"")
                GUARDAR = 1
        }
        else if (QNAME != "") {
            PIEZA = substr($0,22)
            sub(/[[:space:]]+$/,"",PIEZA)
            if (QNAME == "translation") {
                if (PIEZA != "" && substr(PIEZA,length(PIEZA),1) == "\"")
                    GUARDAR = 1
            }
            else
            {
                QVALUE = QVALUE " " PIEZA
                if (substr(QVALUE,length(QVALUE),1) == "\"")
                    GUARDAR = 1
            }
        }
        else if (QUALIFIER_INICIADO == 0) {
            LOCATION = LOCATION substr($0,22)
        }
        if (GUARDAR == 1) {
            VALOR = QVALUE
            sub(/^"/,"",VALOR)
            sub(/"$/,"",VALOR)
            gsub(/[[:space:]]+/," ",VALOR)
            if (QNAME == "locus_tag" && LOCUS_TAG == "")
                LOCUS_TAG = VALOR
            if (QNAME == "gene" && GENE == "")
                GENE = VALOR
            if (QNAME == "gene_synonym") {
                if (SYNONYM == "")
                    SYNONYM = VALOR
                else
                    SYNONYM = SYNONYM "; " VALOR
            }
            if (QNAME == "product" && PRODUCT == "")
                PRODUCT = VALOR
            if (QNAME == "protein_id" && PROTEIN_ID == "")
                PROTEIN_ID = VALOR
            if (QNAME == "EC_number" && EC_NUMBER == "")
                EC_NUMBER = VALOR
            if (QNAME == "function") {
                if (FUNCTION == "")
                    FUNCTION = VALOR
                else
                    FUNCTION = FUNCTION "; " VALOR
            }
            if (QNAME == "note") {
                if (NOTE == "")
                    NOTE = VALOR
                else
                    NOTE = NOTE "; " VALOR
            }
            if (QNAME == "phenotype") {
                if (PHENOTYPE == "")
                    PHENOTYPE = VALOR
                else
                    PHENOTYPE = PHENOTYPE "; " VALOR
            }
            QNAME = ""; QVALUE = ""
        }
    }
}
' >> "$CDS"
then
    echo "ÉXITO: Se recuperaron las regiones CDS."
else
    echo "ERROR: Falló el procesamiento de las regiones CDS." | tee -a "$REPORTE"
    exit 1
fi

if [ -s "$CDS" ] && [ "$(wc -l < "$CDS")" -gt 1 ] && awk -F '\t' '
NR > 1 {
    TOTAL++
    if ($5 != "ND" && $5 !~ /[Hh]ypothetical/)
        FUNCIONALES++
    if ($5 ~ /[Hh]ypothetical/)
        HIPOTETICOS++
    if ($8 != "ND")
        EC++
    if (index($11, "Parcial") > 0)
        PARCIALES++
    if (index($11, "Pseudogénico") > 0)
        PSEUDOGENES++
}
END {
    printf "Total de CDS identificados: %d\n", TOTAL
    printf "1. CDS con producto funcional: %d (%.1f%%)\n", FUNCIONALES, 100*FUNCIONALES/TOTAL
    printf "2. CDS hipotéticos: %d (%.1f%%)\n", HIPOTETICOS, 100*HIPOTETICOS/TOTAL
    printf "3. CDS con número EC: %d (%.1f%%)\n", EC, 100*EC/TOTAL
    printf "4. CDS parciales: %d (%.1f%%)\n", PARCIALES, 100*PARCIALES/TOTAL
    printf "5. CDS pseudogénicos: %d (%.1f%%)\n", PSEUDOGENES, 100*PSEUDOGENES/TOTAL
}' "$CDS" | tee -a "$REPORTE"
then
    echo "ÉXITO: Se generó el resumen estadístico de cinco categorías." | tee -a "$REPORTE"
else
    echo "ERROR: No se pudo generar el resumen estadístico." | tee -a "$REPORTE"
    exit 1
fi

echo ""
echo "========= ANÁLISIS 02: CANDIDATOS DE VIRULENCIA ==========" | tee -a "$REPORTE"

if awk -F '\t' '
NR > 1 {
    TEXTO = tolower($3 " " $4 " " $5 " " $9 " " $10)
    EVIDENCIA = "gene=" $3 "; synonym=" $4 "; product=" $5 "; anotacion=" $9 "; phenotype=" $10
    SALIDA = "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n"
    if (TEXTO ~ /toxin|hemolysin|hemolytic|cytolysin|cytotoxic|leukocidin|enterotoxin|exotoxin/ && TEXTO !~ /toxin[- ]antitoxin/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Toxinas",EVIDENCIA
    if (TEXTO ~ /adhesin|fimbr|pilin|pilus|invasin|invasion|adhesion/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Adhesion e invasion",EVIDENCIA
    if (TEXTO ~ /type[[:space:]]*(ii|2|iii|3|iv|4|v|5|vi|6|vii|7)[[:space:]]+secretion|t[2-7]ss|secretion system|secretin/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Sistemas de secrecion",EVIDENCIA
    if (TEXTO ~ /siderophore|enterobactin|pyoverdine|yersiniabactin|aerobactin|iron uptake|ferric uptake/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Adquisicion de hierro",EVIDENCIA
    if (TEXTO ~ /biofilm|quorum sensing|autoinducer|exopolysaccharide|alginate biosynthesis|pel polysaccharide|psl polysaccharide/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Biofilm y quorum sensing",EVIDENCIA
}' "$CDS" >> "$VIRULENCIA"
then
    echo "ÉXITO: Se completó el análisis de candidatos de virulencia."
else
    echo "ERROR: Falló el análisis de candidatos de virulencia." | tee -a "$REPORTE"
    exit 1
fi

TOTAL=$(($(wc -l < "$VIRULENCIA") - 1))
echo "Registros candidatos de virulencia: $TOTAL" | tee -a "$REPORTE"
echo "" >> "$REPORTE"

echo "======= TABLA DE CANDIDATOS ASOCIADOS A VIRULENCIA =======" >> "$REPORTE"
cat "$VIRULENCIA" >> "$REPORTE"
echo "Archivo TSV generado correctamente: $VIRULENCIA" | tee -a "$REPORTE"

echo "========= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =========" | tee -a "$REPORTE"

if awk -F '\t' '
NR > 1 {
    TEXTO = tolower($3 " " $4 " " $5 " " $9 " " $10); GENES = tolower($3 " " $4)
    EVIDENCIA = "gene=" $3 "; synonym=" $4 "; product=" $5 "; anotacion=" $9 "; phenotype=" $10
    SALIDA = "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n"
    if (GENES ~ /(^|[^[:alnum:]_])(bla[a-z0-9_-]*|ampc)([^[:alnum:]_]|$)/ || TEXTO ~ /beta-lactamase|beta lactamase|carbapenemase|penicillinase/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Beta-lactamicos",EVIDENCIA
    if (GENES ~ /(^|[^[:alnum:]_])(aac|aph|aad|ant)[a-z0-9_-]*/ || TEXTO ~ /aminoglycoside.*(acetyl|phospho|adenyl|nucleotidyl)transferase|aminoglycoside resistance/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Aminoglucosidos",EVIDENCIA
    if (GENES ~ /(^|[^[:alnum:]_])tet[a-z0-9_-]*/ || TEXTO ~ /tetracycline resistance|tetracycline efflux|tetracycline ribosomal protection|tetracycline-inactivating/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Tetraciclinas",EVIDENCIA
    if (GENES ~ /(^|[^[:alnum:]_])(erm|mph|mef|msr|lnu|vga)[a-z0-9_-]*/ || TEXTO ~ /macrolide resistance|lincosamide resistance|streptogramin resistance|macrolide efflux/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Macrolidos, lincosamidas y estreptograminas",EVIDENCIA
    if (GENES ~ /(^|[^[:alnum:]_])(qnr[a-z0-9_-]*|qep[a-z0-9_-]*|oqx[ab][a-z0-9_-]*)([^[:alnum:]_]|$)/ || TEXTO ~ /quinolone resistance|fluoroquinolone resistance|quinolone efflux|aac\(6.?\)-ib-cr/)
        printf SALIDA,$1,$2,$3,$5,$6,$7,"Quinolonas",EVIDENCIA
}' "$CDS" >> "$RESISTENCIA"
then
    echo "ÉXITO: Se completó el análisis de candidatos de resistencia."
else
    echo "ERROR: Falló el análisis de candidatos de resistencia." | tee -a "$REPORTE"
    exit 1
fi

TOTAL=$(($(wc -l < "$RESISTENCIA") - 1))
echo "Registros candidatos de resistencia: $TOTAL" | tee -a "$REPORTE"
echo "" >> "$REPORTE"

echo "====== TABLA DE CANDIDATOS ASOCIADOS A RESISTENCIA =======" >> "$REPORTE"
cat "$RESISTENCIA" >> "$REPORTE"
echo "Archivo TSV generado correctamente: $RESISTENCIA" | tee -a "$REPORTE"

rm -f "$CDS"
