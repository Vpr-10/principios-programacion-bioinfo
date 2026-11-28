#!/bin/bash
# Fecha de escritura: 26/11/2026
# Autores: Vania Pasapera Rebaza y Rodolfo Nuñez Romani.
# Descripción: Script para la caracterización génica y funcional e identificación de candidatos
# asociados a virulencia y resistencia microbiana a partir de un archivo .gbk / .gb.

echo "============== RECEPCIÓN Y VALIDACIÓN DEL INPUT ==============="

# Verificar que se haya proporcionado un único archivo.

if [ "$#" -ne 1 ]
then
    echo "ERROR: Debe proporcionarse un único archivo .gbk / .gb."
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
    echo "ERROR: El archivo no existe."
    exit 1
fi

# Comprobar que la extensión sea .gbk o .gb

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

# Verificar la presencia de los marcadores estructurales.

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

if mkdir -p "$RESULTADOS"
then
    echo "ÉXITO: Directorio de resultados preparado."
else
    echo "ERROR: No se pudo crear el directorio de resultados."
    exit 1
fi

# Definir las rutas de los archivos de salida.

REPORTE="$RESULTADOS/reporte_integral.txt"
CDS="$RESULTADOS/01_caracterizacion_CDS.tsv"
VIRULENCIA="$RESULTADOS/02_candidatos_virulencia.tsv"
RESISTENCIA="$RESULTADOS/03_candidatos_resistencia.tsv"

# Crear los encabezados de los archivos TSV.

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tlongitud_nt\tlongitud_aa\tEC_number\tanotacion\testado_CDS\n' > "$CDS"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$VIRULENCIA"

printf 'registro\tlocus_tag\tgene\tproduct\tprotein_id\tlocation\tcategoria\tasociacion\tevidencia\n' > "$RESISTENCIA"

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

# Extraer las anotaciones GenBank y procesar los CDS en un solo recorrido.

if ! sed -n '/^LOCUS/,/^ORIGIN/p' "$INPUT" |
awk '

BEGIN {
    FS = "[ \t]+"
}

# Identificar el registro del genoma.

/^LOCUS[ \t]+/ {
    REGISTRO = $2
}

{
    # Eliminar posibles retornos de carro.

    sub(/\r$/, "", $0)

    NUEVO_FEATURE = 0
    FEATURE = ""

    # Identificar el final de la sección FEATURES.

    if ($0 ~ /^ORIGIN[[:space:]]*$/)
    {
        NUEVO_FEATURE = 1
        FEATURE = "FIN"
    }

    # Identificar el inicio de un nuevo feature.

    else if (substr($0,1,5) == "     " && substr($0,6,1) != " ")
    {
        NUEVO_FEATURE = 1
        FEATURE = substr($0,6,15)
        gsub(/[ \t]/,"",FEATURE)
    }

    # Procesar el CDS anterior al encontrar otro feature.

    if (NUEVO_FEATURE == 1)
    {
        if (EN_CDS == 1)
        {
            # Recuperar las anotaciones almacenadas.

            LOCUS_TAG = DATOS["locus_tag"]
            GENE = DATOS["gene"]
            PRODUCT = DATOS["product"]
            PROTEIN_ID = DATOS["protein_id"]
            EC_NUMBER = DATOS["EC_number"]

            # Asignar ND a los campos ausentes.

            if (LOCUS_TAG == "") LOCUS_TAG = "ND"
            if (GENE == "") GENE = "ND"
            if (PRODUCT == "") PRODUCT = "ND"
            if (PROTEIN_ID == "") PROTEIN_ID = "ND"
            if (EC_NUMBER == "") EC_NUMBER = "ND"

            # Recuperar la ubicación del CDS.

            UBICACION = LOCATION
            gsub(/[[:space:]]/,"",UBICACION)

            if (UBICACION == "")
                UBICACION = "ND"

            # Calcular la longitud nucleotídica.

            LONGITUD_NT = "ND"
            TOTAL_NT = 0
            ERROR_LONGITUD = 0
            TEMPORAL = UBICACION

            if (UBICACION !~ /[<>]/ &&
                index(UBICACION,"one-of") == 0 &&
                index(UBICACION,"replace") == 0 &&
                index(UBICACION,"^") == 0 &&
                index(UBICACION,"?") == 0)
            {
                while (match(TEMPORAL,/[0-9]+[.][.][0-9]+/))
                {
                    RANGO = substr(TEMPORAL,RSTART,RLENGTH)

                    split(RANGO,COORDENADAS,/[.][.]/)

                    INICIO = COORDENADAS[1] + 0
                    FIN = COORDENADAS[2] + 0

                    if (FIN >= INICIO)
                        TOTAL_NT += FIN - INICIO + 1
                    else
                        ERROR_LONGITUD = 1

                    TEMPORAL = substr(TEMPORAL,RSTART+RLENGTH)
                }

                if (TOTAL_NT > 0 && ERROR_LONGITUD == 0)
                    LONGITUD_NT = TOTAL_NT
            }

            # Calcular la longitud de la traducción proteica.

            TRADUCCION = DATOS["translation"]

            LONGITUD_AA = "ND"

            if (TRADUCCION != "")
                LONGITUD_AA = length(TRADUCCION)

            # Combinar las anotaciones funcionales.

            ANOTACION = ""

            if (DATOS["function"] != "")
                ANOTACION = "function=" DATOS["function"]

            if (DATOS["note"] != "")
            {
                if (ANOTACION != "")
                    ANOTACION = ANOTACION "; "

                ANOTACION = ANOTACION "note=" DATOS["note"]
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
            REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
            LONGITUD_NT, LONGITUD_AA, EC_NUMBER, ANOTACION, ESTADO_CDS
        }

        # Reiniciar el estado para el siguiente feature.

        EN_CDS = 0

        if (FEATURE == "CDS")
        {
            for (CAMPO in DATOS)
                delete DATOS[CAMPO]

            LOCATION = substr($0,22)

            QNAME = ""
            QVALUE = ""

            QUALIFIER_INICIADO = 0
            PSEUDOGENICO = 0
            PARCIAL = 0

            EN_CDS = 1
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

            if (QNAME == "pseudo" || QNAME == "pseudogene")
                PSEUDOGENICO = 1

            if (QNAME == "partial")
                PARCIAL = 1

            # Determinar si la anotación ocupa varias líneas.

            if (QVALUE == "" || substr(QVALUE,1,1) != "\"" ||
                (length(QVALUE) >= 2 && substr(QVALUE,length(QVALUE),1) == "\""))
                GUARDAR = 1
        }

        # Recuperar la continuación de una anotación multilínea.

        else if (QNAME != "")
        {
            PIEZA = substr($0,22)

            if (QNAME == "translation")
                QVALUE = QVALUE PIEZA
            else
                QVALUE = QVALUE " " PIEZA

            sub(/[[:space:]]+$/,"",QVALUE)

            if (substr(QVALUE,length(QVALUE),1) == "\"")
                GUARDAR = 1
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

            if (QNAME == "translation")
                gsub(/[[:space:]]/,"",VALOR)
            else
                gsub(/[[:space:]]+/," ",VALOR)

            if (QNAME == "pseudo" || QNAME == "pseudogene")
                PSEUDOGENICO = 1

            if (QNAME == "partial")
                PARCIAL = 1

            # Conservar todas las anotaciones note y function.

            if (QNAME == "note" || QNAME == "function")
            {
                if (DATOS[QNAME] == "")
                    DATOS[QNAME] = VALOR
                else
                    DATOS[QNAME] = DATOS[QNAME] "; " VALOR
            }

            else if (DATOS[QNAME] == "")
                DATOS[QNAME] = VALOR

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

if ! {

    awk -F '\t' '
    NR > 1 {
        TOTAL++

        if ($8 != "ND")
            TRADUCIDOS++

        if (index($11, "Pseudogénico") > 0)
            PSEUDOGENES++

        if (index($11, "Parcial") > 0)
            PARCIALES++

        if ($4 ~ /[Hh]ypothetical/)
            HIPOTETICOS++
    }

    END {
        printf "Total de CDS caracterizados: %d\n", TOTAL
        printf "CDS con traducción proteica: %d\n", TRADUCIDOS
        printf "CDS pseudogénicos: %d\n", PSEUDOGENES
        printf "CDS parciales: %d\n", PARCIALES
        printf "CDS anotados como hipotéticos: %d\n", HIPOTETICOS
    }' "$CDS"

} | tee -a "$REPORTE"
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
        echo "========== TABLA 01: CARACTERIZACIÓN DE CDS =========="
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

# Buscar anotaciones relacionadas con mecanismos de virulencia y resistencia.

if ! sed -n '/^LOCUS/,/^ORIGIN/p' "$INPUT" |
awk -v VIRULENCIA="$VIRULENCIA" -v RESISTENCIA="$RESISTENCIA" '

BEGIN {
    FS = "[ \t]+"
}

/^LOCUS[ \t]+/ {
    REGISTRO = $2
}

{
    sub(/\r$/, "", $0)

    NUEVO_FEATURE = 0
    FEATURE = ""

    if ($0 ~ /^ORIGIN[[:space:]]*$/)
    {
        NUEVO_FEATURE = 1
        FEATURE = "FIN"
    }

    else if (substr($0,1,5) == "     " && substr($0,6,1) != " ")
    {
        NUEVO_FEATURE = 1
        FEATURE = substr($0,6,15)
        gsub(/[ \t]/,"",FEATURE)
    }

    if (NUEVO_FEATURE == 1)
    {
        if (EN_CDS == 1)
        {
            # Recuperar las anotaciones almacenadas.

            LOCUS_TAG = DATOS["locus_tag"]
            GENE = DATOS["gene"]
            SYNONYM = DATOS["gene_synonym"]
            PRODUCT = DATOS["product"]
            PROTEIN_ID = DATOS["protein_id"]
            FUNCTION = DATOS["function"]
            NOTE = DATOS["note"]
            PHENOTYPE = DATOS["phenotype"]

            # Asignar ND a los campos ausentes.

            if (LOCUS_TAG == "") LOCUS_TAG = "ND"
            if (GENE == "") GENE = "ND"
            if (PRODUCT == "") PRODUCT = "ND"
            if (PROTEIN_ID == "") PROTEIN_ID = "ND"

            # Recuperar la ubicación del CDS.

            UBICACION = LOCATION
            gsub(/[[:space:]]/,"",UBICACION)

            if (UBICACION == "")
                UBICACION = "ND"

            # Unificar las anotaciones para facilitar la búsqueda.

            GENE_ALL = tolower(GENE " " SYNONYM)

            TEXTO = tolower(GENE " " SYNONYM " " PRODUCT " " FUNCTION " " NOTE " " PHENOTYPE)

	    # Preparar la evidencia que se incorporará al TSV.

	    EVIDENCIA = ""

	    if (GENE != "ND")
	        EVIDENCIA = "gene=" GENE

	    if (SYNONYM != "")
                EVIDENCIA = EVIDENCIA "; gene_synonym=" SYNONYM

	    if (PRODUCT != "ND")
    	        EVIDENCIA = EVIDENCIA "; product=" PRODUCT

	    if (FUNCTION != "")
                EVIDENCIA = EVIDENCIA "; function=" FUNCTION

	    if (NOTE != "")
                EVIDENCIA = EVIDENCIA "; note=" NOTE

	    if (PHENOTYPE != "")
                EVIDENCIA = EVIDENCIA "; phenotype=" PHENOTYPE

	    sub(/^; /,"",EVIDENCIA)

	    gsub(/[\t\r\n]/," ",EVIDENCIA)
	    gsub(/[[:space:]]+/," ",EVIDENCIA)


            # Categorías de virulencia.

            # 1. Patogenicidad.

            if (TEXTO ~ /virulence|pathogenicity|pathogenic/)
            {
                if (TEXTO ~ /virulence factor|pathogenicity|pathogenic/)
                    ASOCIACION = "Directa"
                else
                    ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Patogenicidad", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 2. Toxinas.

            if (TEXTO ~ /toxin|hemolysin|hemolytic|cytotoxin|exotoxin/ && TEXTO !~ /toxin-antitoxin|toxin antitoxin/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Toxinas", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 3. Adhesión.

            if (TEXTO ~ /adhesin|fimbr|pilus|pilin|invasin|adhesion/)
            {
                if (TEXTO ~ /adhesin|invasin/)
                    ASOCIACION = "Directa"
                else
                    ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Adhesión", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 4. Formación de biofilm.

            if (TEXTO ~ /biofilm|alginate|exopolysaccharide/)
            {
                if (TEXTO ~ /biofilm formation|biofilm-associated/)
                    ASOCIACION = "Directa"
                else
                    ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Biofilm", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 5. Sistemas de secreción.

            if (TEXTO ~ /type iii secretion|type 3 secretion|t3ss|t4ss|t6ss|secretion system/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Sistemas de secreción", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 6. Sideróforos y captación de hierro.

            if (TEXTO ~ /siderophore|enterobactin|pyoverdine|iron uptake/)
            {
                if (TEXTO ~ /siderophore|enterobactin|pyoverdine/)
                    ASOCIACION = "Directa"
                else
                    ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Sideróforos y captación de hierro", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 7. Cianogénesis.

            if (TEXTO ~ /hydrogen cyanide|cyanide synthase/ || GENE_ALL ~ /(^|[^[:alnum:]_])hcn[abc]([^[:alnum:]_]|$)/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Cianogénesis", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 8. Quorum sensing.

            if (TEXTO ~ /quorum sensing|autoinducer/ || GENE_ALL ~ /(^|[^[:alnum:]_])lux[ir]([^[:alnum:]_]|$)/)
            {
                if (TEXTO ~ /quorum sensing/)
                    ASOCIACION = "Directa"
                else
                    ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Quorum sensing", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 9. Cápsula.

            if (TEXTO ~ /capsule|capsular polysaccharide/)
            {
                ASOCIACION = "Potencial"

                if (TEXTO ~ /capsule biosynthesis|capsular polysaccharide/)
                    ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Cápsula", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # 10. Enzimas extracelulares.

            if (TEXTO ~ /(extracellular|secreted).*(protease|lipase|amylase|cellulase|pectinase|chitinase)|(protease|lipase|amylase|cellulase|pectinase|chitinase).*(extracellular|secreted)/)
            {
                ASOCIACION = "Potencial"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Enzimas extracelulares", ASOCIACION, EVIDENCIA >> VIRULENCIA
            }

            # Categorías de resistencia a antimicrobianos y biocidas.

            # 1. Betalactámicos.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])(bla[a-z0-9_-]*|ampc)([^[:alnum:]_]|$)/ || TEXTO ~ /beta-lactamase|beta lactamase|carbapenemase/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Betalactámicos", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 2. Aminoglucósidos.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])(aac|aph|aad|ant)[a-z0-9_]*/ || TEXTO ~ /aminoglycoside.*(acetyl|phospho|adenyl)transferase|aminoglycoside resistance/)
            {
                ASOCIACION = "Potencial"

                if (GENE_ALL ~ /(^|[^[:alnum:]_])(aac|aph|aad|ant)[a-z0-9_]*/ || TEXTO ~ /aminoglycoside resistance/)
                    ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Aminoglucósidos", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 3. Tetraciclinas.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])tet[a-z0-9_-]*/ || TEXTO ~ /tetracycline resistance|tetracycline efflux|tetracycline resistance protein/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Tetraciclinas", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 4. Macrólidos y lincosamidas.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])(erm|mph|mef|msr)[a-z0-9_-]*/ || TEXTO ~ /macrolide resistance|macrolide efflux|lincosamide resistance/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Macrólidos y lincosamidas", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 5. Quinolonas.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])qnr[a-z0-9_-]*/ || TEXTO ~ /quinolone resistance|quinolone-resistant/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Quinolonas", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 6. Fenicoles.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])(cat[a-z0-9_-]*|flor|fexa|cfr)([^[:alnum:]_]|$)/ || TEXTO ~ /chloramphenicol acetyltransferase|phenicol resistance|chloramphenicol resistance/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Fenicoles", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 7. Sulfonamidas.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])sul[0-9a-z_-]*/ || TEXTO ~ /sulfonamide resistance|sulfonamide-resistant/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Sulfonamidas", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 8. Trimetoprim.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])dfr[a-z0-9_-]*/ || TEXTO ~ /trimethoprim resistance|dihydrofolate reductase.*resistance/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Trimetoprim", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 9. Glucopéptidos.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])van[a-z0-9_-]*/ || TEXTO ~ /vancomycin resistance|glycopeptide resistance/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Glucopéptidos", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 10. Polimixinas y colistina.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])mcr-[0-9a-z_-]*/ || TEXTO ~ /colistin resistance|polymyxin resistance/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Polimixinas y colistina", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 11. Fosfomicina.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])fos[a-z0-9_-]*/ || TEXTO ~ /fosfomycin resistance|fosfomycin-inactivating/)
            {
                ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Fosfomicina", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 12. Multirresistencia y sistemas de eflujo.

            if (TEXTO ~ /multidrug resistance|multidrug efflux|antibiotic efflux|drug efflux pump/ || GENE_ALL ~ /(^|[^[:alnum:]_])(acr[a-z0-9_-]*|mex[a-z0-9_-]*)([^[:alnum:]_]|$)/)
            {
                ASOCIACION = "Potencial"

                if (TEXTO ~ /multidrug resistance|antibiotic efflux/)
                    ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Multirresistencia y eflujo", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }

            # 13. Biocidas y amonios cuaternarios.

            if (GENE_ALL ~ /(^|[^[:alnum:]_])qac[a-z0-9_-]*/ || TEXTO ~ /quaternary ammonium|biocide resistance|disinfectant resistance/)
            {
                ASOCIACION = "Potencial"

                if (GENE_ALL ~ /(^|[^[:alnum:]_])qac[a-z0-9_-]*/ || TEXTO ~ /biocide resistance|disinfectant resistance/)
                    ASOCIACION = "Directa"

                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
                REGISTRO, LOCUS_TAG, GENE, PRODUCT, PROTEIN_ID, UBICACION, \
                "Biocidas y amonios cuaternarios", ASOCIACION, EVIDENCIA >> RESISTENCIA
            }
        }

        # Reiniciar el estado para el siguiente feature.

        EN_CDS = 0

        if (FEATURE == "CDS")
        {
            for (CAMPO in DATOS)
                delete DATOS[CAMPO]

            LOCATION = substr($0,22)

            QNAME = ""
            QVALUE = ""

            QUALIFIER_INICIADO = 0

            EN_CDS = 1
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

            # Determinar si la anotación ocupa varias líneas.

            if (QVALUE == "" || substr(QVALUE,1,1) != "\"" ||
                (length(QVALUE) >= 2 && substr(QVALUE,length(QVALUE),1) == "\""))
                GUARDAR = 1
        }

        # Recuperar la continuación de una anotación multilínea.

        else if (QNAME != "")
        {
            PIEZA = substr($0,22)

            if (QNAME == "translation")
                QVALUE = QVALUE PIEZA
            else
                QVALUE = QVALUE " " PIEZA

            sub(/[[:space:]]+$/,"",QVALUE)

            if (substr(QVALUE,length(QVALUE),1) == "\"")
                GUARDAR = 1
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

            if (QNAME == "note" || QNAME == "function" || QNAME == "gene_synonym" || QNAME == "phenotype")
            {
                if (DATOS[QNAME] == "")
                    DATOS[QNAME] = VALOR
                else
                    DATOS[QNAME] = DATOS[QNAME] "; " VALOR
            }

            else if (DATOS[QNAME] == "")
                DATOS[QNAME] = VALOR

            QNAME = ""
            QVALUE = ""
        }
    }
}

END {
    close(VIRULENCIA)
    close(RESISTENCIA)
}

'
then
    echo "ERROR: Falló la búsqueda de candidatos de virulencia y resistencia." | tee -a "$REPORTE"
    exit 1
fi

# Resumen estadístico del análisis 02.

if ! {

    awk -F '\t' '
    NR > 1 {
        TOTAL++

        ID = $2
        if (ID == "ND") ID = $5
        if (ID == "ND") ID = $3
        if (ID == "ND") ID = NR

        if (!GENES[ID]++)
            UNICOS++

        CATEGORIAS[$7]++

        if (!GENES_CATEGORIA[$7 SUBSEP ID]++)
            UNICOS_CATEGORIA[$7]++
    }

    END {
        printf "Registros candidatos de virulencia: %d\n", TOTAL
        printf "Genes únicos asociados a virulencia: %d\n", UNICOS

        for (CATEGORIA in CATEGORIAS)
            printf "  %s: %d registros; %d genes únicos\n", CATEGORIA, CATEGORIAS[CATEGORIA], UNICOS_CATEGORIA[CATEGORIA]
    }' "$VIRULENCIA"

} | tee -a "$REPORTE"
then
    echo "ERROR: No se pudo generar el resumen del análisis 02." | tee -a "$REPORTE"
    exit 1
fi

# Incorporar la tabla de virulencia al reporte integral.

if {
    echo ""
    echo "========== TABLA 02: CANDIDATOS ASOCIADOS A VIRULENCIA =========="
    cat "$VIRULENCIA"
} >> "$REPORTE"
then
    echo "Archivo TSV generado correctamente: $VIRULENCIA" | tee -a "$REPORTE"
else
    echo "ERROR: No se pudo incorporar la tabla de virulencia al reporte." >&2
    exit 1
fi

echo ""
echo "============= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =============" | tee -a "$REPORTE"

# Generar el resumen estadístico del análisis 03.

if ! {

    awk -F '\t' '
    NR > 1 {
        TOTAL++

        ID = $2
        if (ID == "ND") ID = $5
        if (ID == "ND") ID = $3
        if (ID == "ND") ID = NR

        if (!GENES[ID]++)
            UNICOS++

        CATEGORIAS[$7]++

        if (!GENES_CATEGORIA[$7 SUBSEP ID]++)
            UNICOS_CATEGORIA[$7]++
    }

    END {
        printf "Registros candidatos de resistencia: %d\n", TOTAL
        printf "Genes únicos asociados a resistencia: %d\n", UNICOS

        for (CATEGORIA in CATEGORIAS)
            printf "  %s: %d registros; %d genes únicos\n", CATEGORIA, CATEGORIAS[CATEGORIA], UNICOS_CATEGORIA[CATEGORIA]
    }' "$RESISTENCIA"

} | tee -a "$REPORTE"
then
    echo "ERROR: No se pudo generar el resumen del análisis 03." | tee -a "$REPORTE"
    exit 1
fi

# Incorporar la tabla de resistencia al reporte integral.

if {
    echo ""
    echo "========== TABLA 03: CANDIDATOS ASOCIADOS A RESISTENCIA =========="
    cat "$RESISTENCIA"
} >> "$REPORTE"
then
    echo "Archivo TSV generado correctamente: $RESISTENCIA" | tee -a "$REPORTE"
else
    echo "ERROR: No se pudo incorporar la tabla de resistencia al reporte." >&2
    exit 1
fi
