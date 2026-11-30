# SCRIPT I: `reportero_genbank.sh`

Script para la caracterización génica y funcional e identificación de candidatos asociados a virulencia y resistencia microbiana a partir de un archivo .gbk / .gb.

La identificación de candidatos se realiza mediante patrones de búsqueda en los campos gene, gene_synonym, product, function, note y phenotype de las anotaciones CDS del archivo GenBank. Los resultados representan asociaciones potenciales que requieren una evaluación individual; no constituyen una confirmación experimental de virulencia o resistencia.

## Requisitos

- Bash 4.0 o superior.
- grep: búsqueda de patrones y validación de la estructura del archivo GenBank.
- sed: delimitación de la sección de anotaciones del archivo GenBank.
- awk: procesamiento de anotaciones, extracción de información y generación de tablas.
- Utilidades estándar de Linux: ls, du, df, mkdir, date, sleep, wc, tee y cat.

## Uso

```bash
bash reportero_genbank.sh <ruta/al/archivo.gbk>
```

Se admite un único archivo con extensión `.gbk` o `.gb`.

## Entrada

- Un único archivo en formato GenBank (`.gbk` / `.gb`).
- El archivo debe existir, no estar vacío y contener los marcadores estructurales `LOCUS`, `FEATURES`, `ORIGIN` y `//`.

## Salida
- Reporte_integral.txt: reporte que incorpora los resúmenes estadísticos y las tres tablas generadas.
- 01_caracterizacion_CDS.tsv: caracterización de las regiones CDS.
- 02_candidatos_virulencia.tsv: identificación de candidatos asociados a virulencia.
- 03_candidatos_resistencia.tsv: identificación de candidatos asociados a resistencia microbiana.

## Estructura del proyecto

```text
TF_13/
└── REPORTERO_GENBANK/
    ├── INPUT/
    │   └── Cellvibrio_japonicus_Ueda107.gbk
    ├── README.md
    ├── reportero_genbank.sh
    └── resultados/
        └── Cellvibrio_japonicus_Ueda107/
            ├── 01_caracterizacion_CDS.tsv
            ├── 02_candidatos_virulencia.tsv
            ├── 03_candidatos_resistencia.tsv
            └── reporte_integral.txt
```

*La estructura presentada corresponde a la organización utilizada durante el desarrollo del proyecto*

## Ejemplo de ejecución

Con `bash reportero_genbank.sh INPUT/Cellvibrio_japonicus_Ueda107.gbk`:
```text

                     REPORTERO GENBANK                         
             Caracterización y análisis genómico               

¡Bienvenid@! 👋   
Hoy facilitaré la caracterización génica y funcional de tu genoma,
así como la identificación de candidatos asociados mecanismos de virulencia
y resistencia microbiana.

============== RECEPCIÓN Y VALIDACIÓN DEL INPUT ===============
ÉXITO: Un único archivo .gbk / .gb
ÉXITO: El archivo existe.
ÉXITO: Formato .gbk / .gb
Archivo de entrada: Cellvibrio_japonicus_Ueda107.gbk
Muestra: Cellvibrio_japonicus_Ueda107

=============== VALIDACIÓN DEL CONTENIDO GENBANK ==============
ÉXITO: Marcador LOCUS encontrado.
ÉXITO: Marcador FEATURES encontrado.
ÉXITO: Marcador ORIGIN encontrado.
ÉXITO: Marcador // encontrado.
ÉXITO: Se identificaron todos los marcadores estructurales.

============= EVALUACIÓN DE RECURSOS DEL SISTEMA ==============
Directorio actual: /home/vnpr101107/TF_13/REPORTERO_GENBANK

Contenido del directorio:
total 36K
drwxrwxr-x 2 vnpr101107 vnpr101107 4.0K Nov 30 00:16 INPUT
-rw-rw-r-- 1 vnpr101107 vnpr101107 4.6K Nov 28 00:20 README.md
-rwxr-xr-x 1 vnpr101107 vnpr101107  22K Nov 30 00:11 reportero_genbank.sh

Tamaño del archivo: 9.3M

Espacio disponible en disco:
Filesystem                         Size  Used Avail Use% Mounted on
/dev/disk/by-id/google-home-part1  4.8G  444M  4.1G  10% /home

================== PREPARACIÓN DEL ENTORNO ====================
ÉXITO: Se ha establecido el entorno de trabajo:


============= ANÁLISIS 01: CARACTERIZACIÓN DE CDS =============
Total de CDS caracterizados: 3754
CDS pseudogénicos: 0
CDS parciales: 0
CDS anotados como hipotéticos: 940
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/01_caracterizacion_CDS.tsv

============= ANÁLISIS 02: CANDIDATOS DE VIRULENCIA =============
Registros candidatos de virulencia: 43
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/02_candidatos_virulencia.tsv

============= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =============
Registros candidatos de resistencia: 16
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/03_candidatos_resistencia.tsv

¡El reporte ha culminado! Se despide Reportero Geenbank.

¡Bye, bye!🖐    

```

## Autores

- Vania Pasapera Rebaza · Clave de agente: u202510742
- Rodolfo Nuñez Romani · Clave de agente: u20251b289
