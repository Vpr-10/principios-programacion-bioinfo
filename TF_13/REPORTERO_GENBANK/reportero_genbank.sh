#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autora: Vania Pasapera Rebaza y Rodolfo Nuñez Romani.
# Descripción: Script para la caracterización génica y funcional e identificación de
# candidatos asociados a virulencia y resistencia microbiana a partir de un archivo
# .gbk / .gb.

echo ""

echo "                     REPORTERO GENBANK                         "
echo "             Caracterización y análisis genómico               "

echo ""
printf "\r¡Bienvenid@! 👋   "
sleep 0.3
printf "\r¡Bienvenid@! 🖐️  "
sleep 0.3
printf "\r¡Bienvenid@! 👋   "
sleep 0.3
printf "\n"

echo "Hoy facilitaré la caracterización génica y funcional de tu genoma,"
echo "así como la identificación de candidatos asociados mecanismos de virulencia"
echo "y resistencia microbiana."

sleep 3.5

echo ""
echo "============== RECEPCIÓN Y VALIDACIÓN DEL INPUT ==============="

# Verificar que se haya proporcionado un único archivo.

if [ "$#" -ne 1 ]
then
    echo "ERROR: Debe proporcionarse un único archivo .gbk / .gb"
    exit 1
else
    echo "ÉXITO: Un único archivo .gbk / .gb"
fi

# Almacenar la ruta del archivo recibido.

INPUT="$1"

# Verificar que el archivo exista.

if [ -f "$INPUT" ] && [ -s "$INPUT" ]
then
    echo "ÉXITO: El archivo existe."
else
    echo "ERROR: El archivo no existe o existe y está vacío."
    exit 1
fi

# Comprobar que la extensión sea .gbk o .gb.

EXTENSION="${INPUT##*.}"
EXTENSION="${EXTENSION,,}"

if [[ "$EXTENSION" != "gbk" && "$EXTENSION" != "gb" ]]
then
    echo "ERROR: Revisar formato de entrada .gbk / .gb"
    exit 1
else
    echo "ÉXITO: Formato .gbk / .gb"
fi

# Identificar el nombre de la muestra.

ARCHIVO="${INPUT##*/}"
MUESTRA="${ARCHIVO%.*}"

echo "Archivo de entrada: $ARCHIVO"
echo "Muestra: $MUESTRA"


echo ""
echo "=============== VALIDACIÓN DEL CONTENIDO GENBANK =============="

# Verificar la presencia de los marcadores estructurales en un formato .gbk / .gb.

MARCADORES=("LOCUS" "FEATURES" "ORIGIN" "//")

PATRONES=('^LOCUS[[:space:]]+' '^FEATURES[[:space:]]+' '^ORIGIN[[:space:]]*$' '^//[[:space:]]*$')

ERROR_ESTRUCTURA=0

for ((I=0; I<${#MARCADORES[@]}; I++))
do
   if grep -qE "${PATRONES[$I]}" "$INPUT"
   then
       echo "ÉXITO: Marcador ${MARCADORES[$I]} encontrado."
   else
       echo "ERROR: No se encontró el marcador ${MARCADORES[$I]}."
       ERROR_ESTRUCTURA=1
   fi
done

# Evaluar el resultado de la validación estructural.

if [ "$ERROR_ESTRUCTURA" -ne 0 ]
then
    echo "ERROR: No se identificaron todos los marcadores estructurales."
    exit 1
else
    echo "ÉXITO: Se identificaron todos los marcadores estructurales."
fi

echo ""
echo "============= EVALUACIÓN DE RECURSOS DEL SISTEMA =============="

echo "Directorio actual: $(pwd)"
echo ""

# Mostrar el contenido del directorio.

echo "Contenido del directorio:"
ls -lh
echo ""

# Calcular el tamaño del archivo de entrada.

TAMANO=$(du -sh -- "$INPUT" | awk '{print $1}')

echo "Tamaño del archivo: $TAMANO"
echo ""

# Evaluar el espacio disponible en disco.

echo "Espacio disponible en disco:"
df -h .
echo ""

echo "================== PREPARACIÓN DEL ENTORNO ===================="

# Establecer la ruta y crear el directorio de resultados.

RESULTADOS="resultados/$MUESTRA"

# Crear el directorio de resultados.

mkdir -p "$RESULTADOS"

# Definir las rutas de los archivos de salida.

REPORTE="$RESULTADOS/reporte_integral.txt"

CDS="$RESULTADOS/01_caracterizacion_CDS.tsv"

VIRULENCIA="$RESULTADOS/02_candidatos_virulencia.tsv"

RESISTENCIA="$RESULTADOS/03_candidatos_resistencia.tsv"

# Crear los encabezados de los archivos TSV.

printf 'registro\tlocus_tag\tgene\tgene_synonym\tproduct\tprotein_id\tlocation\tEC_number\tanotacion\tphenotype\testado_CDS\n' > "$CDS"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$VIRULENCIA"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$RESISTENCIA"

echo "ÉXITO: Se ha establecido el entorno de trabajo:"

# Inicializar el reporte integral.

echo ""
echo "===============================================================" > "$REPORTE"
echo "             REPORTE INTEGRAL - ANÁLISIS GENBANK               " >> "$REPORTE"
echo "===============================================================" >> "$REPORTE"
echo "Archivo de entrada: $ARCHIVO" >> "$REPORTE"
echo "Muestra: $MUESTRA" >> "$REPORTE"
echo "Fecha de ejecución: $(date)" >> "$REPORTE"

echo ""
echo "============= ANÁLISIS 01: CARACTERIZACIÓN DE CDS =============" | tee -a "$REPORTE"

# Extraer las anotaciones GenBank y procesar los CDS.

if ! sed -n '/^LOCUS/,/^ORIGIN/p' "$INPUT" |
awk '

BEGIN {
    FS = " "
    EN_CDS = 0
}

{
    # Eliminar posibles retornos de línea.

    sub(/\r$/, "", $0)

    # Identificar el registro del genoma.

    if ($1 == "LOCUS")
    {
        REGISTRO = $2
    }

    # Reiniciar los indicadores de identificación.

    NUEVO_FEATURE = 0
    FEATURE = ""

    # Identificar el final de la sección FEATURES.

    if ($1 == "ORIGIN")
    {
        NUEVO_FEATURE = 1
        FEATURE = "FIN"
    }

    # Identificar el inicio de un nuevo feature.

    else if (substr($0,1,5) == "     " && substr($0,6,1) != " ")
    {
        NUEVO_FEATURE = 1
        FEATURE = $1
    }

    # Procesar el CDS anterior al encontrar otro feature.

    if (NUEVO_FEATURE == 1)
    {
        if (EN_CDS == 1)
        {
            # Asignar ND a los campos ausentes.

            if (LOCUS_TAG == "") LOCUS_TAG = "ND"
            if (GENE == "") GENE = "ND"
            if (SYNONYM == "") SYNONYM = "ND"
            if (PRODUCT == "") PRODUCT = "ND"
            if (PROTEIN_ID == "") PROTEIN_ID = "ND"
            if (EC_NUMBER == "") EC_NUMBER = "ND"
            if (PHENOTYPE == "") PHENOTYPE = "ND"

           # Recuperar y limpiar la ubicación.

            UBICACION = LOCATION
            gsub(/[[:space:]]/, "", UBICACION)

            if (UBICACION == "")
                UBICACION = "ND"

            # Combinar las anotaciones funcionales.

            ANOTACION = ""

            if (FUNCTION != "")
                ANOTACION = "function=" FUNCTION

            if (NOTE != "")
            {
                if (ANOTACION != "")
                    ANOTACION = ANOTACION "; "

                ANOTACION = ANOTACION "note=" NOTE
            }

            if (ANOTACION == "")
                ANOTACION = "ND"

            # Clasificar el estado del CDS.

            ESTADO_CDS = "Completo"

            if (PSEUDOGENICO == 1 && (PARCIAL == 1 || UBICACION ~ /[<>]/))
                ESTADO_CDS = "Parcial; Pseudogénico"

            else if (PSEUDOGENICO == 1)
                ESTADO_CDS = "Pseudogénico"

            else if (PARCIAL == 1 || UBICACION ~ /[<>]/)
                ESTADO_CDS = "Parcial"

            # Generar la fila correspondiente en el TSV.

            printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
            REGISTRO, LOCUS_TAG, GENE, SYNONYM, PRODUCT, PROTEIN_ID, \
            UBICACION, EC_NUMBER, ANOTACION, PHENOTYPE, ESTADO_CDS
        }

        # Reiniciar el indicador de procesamiento.

        EN_CDS = 0

        # Identificar e iniciar un nuevo CDS.

        if (FEATURE == "CDS")
        {
            EN_CDS = 1

            # Recuperar la ubicación.

            LOCATION = substr($0,22)

            # Inicializar las anotaciones.

            LOCUS_TAG = ""
            GENE = ""
            SYNONYM = ""
            PRODUCT = ""
            PROTEIN_ID = ""
            EC_NUMBER = ""
            FUNCTION = ""
            NOTE = ""
            PHENOTYPE = ""

            # Inicializar los indicadores.

            QNAME = ""
            QVALUE = ""
            QUALIFIER_INICIADO = 0

            PSEUDOGENICO = 0
            PARCIAL = 0
        }

        next
    }

    # Recuperar las anotaciones del CDS actual.

    if (EN_CDS == 1)
    {
        GUARDAR = 0

        # Detectar el inicio de un nuevo qualifier.

        if (substr($0,22,1) == "/")
        {
            QUALIFIER_INICIADO = 1

            QLINE = substr($0,23)
            POSICION = index(QLINE,"=")

            if (POSICION > 0)
            {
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

            # Identificar pseudogenes y CDS parciales.

            if (QNAME == "pseudo" || QNAME == "pseudogene")
                PSEUDOGENICO = 1

            if (QNAME == "partial")
                PARCIAL = 1

            # Comprobar si la anotación está completa.

            if (QVALUE == "" ||
                substr(QVALUE,1,1) != "\"" ||
                substr(QVALUE,length(QVALUE),1) == "\"")
                GUARDAR = 1
        }

        # Recuperar la continuación de una anotación multilínea.

        else if (QNAME != "")
        {
            PIEZA = substr($0,22)
            sub(/[[:space:]]+$/,"",PIEZA)

            if (QNAME == "translation")
            {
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

        # Recuperar posibles continuaciones de la ubicación.

        else if (QUALIFIER_INICIADO == 0)
        {
            LOCATION = LOCATION substr($0,22)
        }

        # Almacenar la anotación una vez completada.

        if (GUARDAR == 1)
        {
            VALOR = QVALUE

            sub(/^"/,"",VALOR)
            sub(/"$/,"",VALOR)

            gsub(/[[:space:]]+/," ",VALOR)

            # Almacenar las anotaciones correspondientes.

            if (QNAME == "locus_tag" && LOCUS_TAG == "")
                LOCUS_TAG = VALOR

            if (QNAME == "gene" && GENE == "")
                GENE = VALOR

            if (QNAME == "gene_synonym")
            {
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

            if (QNAME == "function")
            {
                if (FUNCTION == "")
                    FUNCTION = VALOR
                else
                    FUNCTION = FUNCTION "; " VALOR
            }

            if (QNAME == "note")
            {
                if (NOTE == "")
                    NOTE = VALOR
                else
                    NOTE = NOTE "; " VALOR
            }

            if (QNAME == "phenotype")
            {
                if (PHENOTYPE == "")
                    PHENOTYPE = VALOR
                else
                    PHENOTYPE = PHENOTYPE "; " VALOR
            }

            QNAME = ""
            QVALUE = ""
        }
    }
}

' >> "$CDS"
then
    echo "ERROR: Falló el procesamiento de las regiones CDS." | tee -a "$REPORTE"
    exit 1
fi


# Generar el resumen estadístico y guardarlo en el reporte.

if ! awk -F '\t' '
NR > 1 {
    TOTAL++

    if (index($11, "Pseudogénico") > 0)
        PSEUDOGENES++

    if (index($11, "Parcial") > 0)
        PARCIALES++

    if ($5 ~ /[Hh]ypothetical/)
        HIPOTETICOS++
}
END {
    printf "Total de CDS caracterizados: %d\n", TOTAL
    printf "CDS pseudogénicos: %d\n", PSEUDOGENES
    printf "CDS parciales: %d\n", PARCIALES
    printf "CDS anotados como hipotéticos: %d\n", HIPOTETICOS
}' "$CDS" | tee -a "$REPORTE"
then
    echo "ERROR: No se pudo generar el resumen estadístico." | tee -a "$REPORTE"
    exit 1
fi


# Comprobar que el TSV contenga registros CDS.

if [ -s "$CDS" ] && [ "$(wc -l < "$CDS")" -gt 1 ]
then

    # Incorporar la tabla completa al reporte.

    if {
        echo ""
        echo "=============== TABLA 01: CARACTERIZACIÓN DE CDS =============="
        cat "$CDS"
    } >> "$REPORTE"
    then
        echo "Archivo TSV generado correctamente: $CDS" | tee -a "$REPORTE"
    else
        echo "ERROR: No se pudo incorporar la tabla al reporte integral." >&2
        exit 1
    fi

else
    echo "ERROR: El TSV no contiene registros CDS." | tee -a "$REPORTE"
    exit 1
fi

echo ""
echo "============= ANÁLISIS 02: CANDIDATOS DE VIRULENCIA =============" | tee -a "$REPORTE"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$VIRULENCIA"

if ! awk -F '\t' '
NR > 1 {
    TEXTO = tolower($3 " " $4 " " $5 " " $9 " " $10)
    GENE_ALL = tolower($3 " " $4)
    EVIDENCIA = "gene=" $3 "; gene_synonym=" $4 "; product=" $5 "; anotacion=" $9 "; phenotype=" $10

    # 1. Patogenicidad.
    if (TEXTO ~ /virulence|pathogenicity|pathogenic/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /virulence factor|pathogenicity|pathogenic/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Patogenicidad",ASOCIACION,EVIDENCIA
    }

    # 2. Toxinas.
    if (TEXTO ~ /toxin|hemolysin|hemolytic|cytotoxin|exotoxin/ && TEXTO !~ /toxin-antitoxin|toxin antitoxin/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Toxinas","Directa",EVIDENCIA

    # 3. Adhesión.
    if (TEXTO ~ /adhesin|fimbr|pilus|pilin|invasin|adhesion/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /adhesin|invasin/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Adhesión",ASOCIACION,EVIDENCIA
    }

    # 4. Formación de biofilm.
    if (TEXTO ~ /biofilm|alginate|exopolysaccharide/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /biofilm formation|biofilm-associated/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Biofilm",ASOCIACION,EVIDENCIA
    }

    # 5. Sistemas de secreción.
    if (TEXTO ~ /type iii secretion|type 3 secretion|t3ss|t4ss|t6ss|secretion system/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Sistemas de secreción","Directa",EVIDENCIA

    # 6. Sideróforos y captación de hierro.
    if (TEXTO ~ /siderophore|enterobactin|pyoverdine|iron uptake/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /siderophore|enterobactin|pyoverdine/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Sideróforos y captación de hierro",ASOCIACION,EVIDENCIA
    }

    # 7. Cianogénesis.
    if (TEXTO ~ /hydrogen cyanide|cyanide synthase/ || GENE_ALL ~ /(^|[^[:alnum:]_])hcn[abc]([^[:alnum:]_]|$)/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Cianogénesis","Directa",EVIDENCIA

    # 8. Quorum sensing.
    if (TEXTO ~ /quorum sensing|autoinducer/ || GENE_ALL ~ /(^|[^[:alnum:]_])lux[ir]([^[:alnum:]_]|$)/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /quorum sensing/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Quorum sensing",ASOCIACION,EVIDENCIA
    }

    # 9. Cápsula.
    if (TEXTO ~ /capsule|capsular polysaccharide/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /capsule biosynthesis|capsular polysaccharide/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Cápsula",ASOCIACION,EVIDENCIA
    }

    # 10. Enzimas extracelulares.
    if (TEXTO ~ /(extracellular|secreted).*(protease|lipase|amylase|cellulase|pectinase|chitinase)|(protease|lipase|amylase|cellulase|pectinase|chitinase).*(extracellular|secreted)/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Enzimas extracelulares","Potencial",EVIDENCIA
}' "$CDS" >> "$VIRULENCIA"
then
    echo "ERROR: Falló el análisis de candidatos de virulencia." | tee -a "$REPORTE"
    exit 1
fi

# Contar los registros encontrados, sin incluir el encabezado.

TOTAL=$(($(wc -l < "$VIRULENCIA") - 1))

echo "Registros candidatos de virulencia: $TOTAL" | tee -a "$REPORTE"

if {
    echo ""
    echo "========== TABLA 02: CANDIDATOS ASOCIADOS A VIRULENCIA =========="
    cat "$VIRULENCIA"
} >> "$REPORTE"
then
    echo "Archivo TSV generado correctamente: $VIRULENCIA" | tee -a "$REPORTE"
else
    echo "ERROR: No se pudo incorporar la tabla de virulencia." >&2
    exit 1
fi

echo ""
echo "============= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =============" | tee -a "$REPORTE"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$RESISTENCIA"

if ! awk -F '\t' '
NR > 1 {
    TEXTO = tolower($3 " " $4 " " $5 " " $9 " " $10)
    GENE_ALL = tolower($3 " " $4)
    EVIDENCIA = "gene=" $3 "; gene_synonym=" $4 "; product=" $5 "; anotacion=" $9 "; phenotype=" $10

    # 1. Betalactámicos.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])(bla[a-z0-9_-]*|ampc)([^[:alnum:]_]|$)/ || TEXTO ~ /beta-lactamase|beta lactamase|carbapenemase/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Betalactámicos","Directa",EVIDENCIA

    # 2. Aminoglucósidos.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])(aac|aph|aad|ant)[a-z0-9_]*/ || TEXTO ~ /aminoglycoside.*(acetyl|phospho|adenyl)transferase|aminoglycoside resistance/) {
        ASOCIACION = "Potencial"
        if (GENE_ALL ~ /(^|[^[:alnum:]_])(aac|aph|aad|ant)[a-z0-9_]*/ || TEXTO ~ /aminoglycoside resistance/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Aminoglucósidos",ASOCIACION,EVIDENCIA
    }

    # 3. Tetraciclinas.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])tet[a-z0-9_-]*/ || TEXTO ~ /tetracycline resistance|tetracycline efflux|tetracycline resistance protein/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Tetraciclinas","Directa",EVIDENCIA

    # 4. Macrólidos y lincosamidas.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])(erm|mph|mef|msr)[a-z0-9_-]*/ || TEXTO ~ /macrolide resistance|macrolide efflux|lincosamide resistance/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Macrólidos y lincosamidas","Directa",EVIDENCIA

    # 5. Quinolonas.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])qnr[a-z0-9_-]*/ || TEXTO ~ /quinolone resistance|quinolone-resistant/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Quinolonas","Directa",EVIDENCIA

    # 6. Fenicoles.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])(cat[a-z0-9_-]*|flor|fexa|cfr)([^[:alnum:]_]|$)/ || TEXTO ~ /chloramphenicol acetyltransferase|phenicol resistance|chloramphenicol resistance/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Fenicoles","Directa",EVIDENCIA

    # 7. Sulfonamidas.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])sul[0-9a-z_-]*/ || TEXTO ~ /sulfonamide resistance|sulfonamide-resistant/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Sulfonamidas","Directa",EVIDENCIA

    # 8. Trimetoprim.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])dfr[a-z0-9_-]*/ || TEXTO ~ /trimethoprim resistance|dihydrofolate reductase.*resistance/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Trimetoprim","Directa",EVIDENCIA

    # 9. Glucopéptidos.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])van[a-z0-9_-]*/ || TEXTO ~ /vancomycin resistance|glycopeptide resistance/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Glucopéptidos","Directa",EVIDENCIA

    # 10. Polimixinas y colistina.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])mcr-[0-9a-z_-]*/ || TEXTO ~ /colistin resistance|polymyxin resistance/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Polimixinas y colistina","Directa",EVIDENCIA

    # 11. Fosfomicina.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])fos[a-z0-9_-]*/ || TEXTO ~ /fosfomycin resistance|fosfomycin-inactivating/)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Fosfomicina","Directa",EVIDENCIA

    # 12. Multirresistencia y sistemas de eflujo.
    if (TEXTO ~ /multidrug resistance|multidrug efflux|antibiotic efflux|drug efflux pump/ || GENE_ALL ~ /(^|[^[:alnum:]_])(acr[a-z0-9_-]*|mex[a-z0-9_-]*)([^[:alnum:]_]|$)/) {
        ASOCIACION = "Potencial"
        if (TEXTO ~ /multidrug resistance|antibiotic efflux/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Multirresistencia y eflujo",ASOCIACION,EVIDENCIA
    }

    # 13. Biocidas y amonios cuaternarios.
    if (GENE_ALL ~ /(^|[^[:alnum:]_])qac[a-z0-9_-]*/ || TEXTO ~ /quaternary ammonium|biocide resistance|disinfectant resistance/) {
        ASOCIACION = "Potencial"
        if (GENE_ALL ~ /(^|[^[:alnum:]_])qac[a-z0-9_-]*/ || TEXTO ~ /biocide resistance|disinfectant resistance/)
            ASOCIACION = "Directa"
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$5,$6,$7,"Biocidas y amonios cuaternarios",ASOCIACION,EVIDENCIA
    }
}' "$CDS" >> "$RESISTENCIA"
then
    echo "ERROR: Falló el análisis de candidatos de resistencia." | tee -a "$REPORTE"
    exit 1
fi

# Contar los registros encontrados, sin incluir el encabezado.

TOTAL=$(($(wc -l < "$RESISTENCIA") - 1))

echo "Registros candidatos de resistencia: $TOTAL" | tee -a "$REPORTE"

if {
    echo ""
    echo "========== TABLA 03: CANDIDATOS ASOCIADOS A RESISTENCIA =========="
    cat "$RESISTENCIA"
} >> "$REPORTE"
then
    echo "Archivo TSV generado correctamente: $RESISTENCIA" | tee -a "$REPORTE"
else
    echo "ERROR: No se pudo incorporar la tabla de resistencia." >&2
    exit 1
fi

echo ""
echo "¡El reporte ha culminado! Se despide Reportero Geenbank."
echo ""

printf "\r¡Bye, bye! 👋   "
sleep 0.3
printf "\r¡Bye, bye! 🖐️  "
sleep 0.3
printf "\r¡Bye, bye! 👋   " 
sleep 0.3
printf "\r¡Bye, bye!🖐  "
printf "\n"
