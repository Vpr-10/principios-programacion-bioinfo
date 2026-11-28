# SCRIPT I: `reportero_genbank.sh`

Script para la caracterización génica y funcional e identificación de candidatos asociados a virulencia y resistencia microbiana a partir de un archivo `.gbk` / `.gb`.

La identificación de candidatos se realiza mediante patrones de búsqueda en las anotaciones del archivo GenBank. Los resultados representan asociaciones potenciales que requieren una evaluación individual; no constituyen una confirmación experimental de virulencia o resistencia.

## Requisitos

- Bash 4.0 o superior.
- `grep` (GNU): búsqueda de patrones y validación de la estructura del archivo GenBank.
- `sed`: delimitación de la sección de anotaciones del archivo GenBank.
- `awk`: procesamiento de anotaciones, extracción de información y generación de tablas.
- Utilidades estándar de Linux: `ls`, `du`, `df`, `mkdir`, `date`, `wc` y `tee`.

## Uso

```bash
bash reportero_genbank.sh <ruta/al/archivo.gbk>
```

Se admite un único archivo con extensión `.gbk` o `.gb`.

## Entrada

- Un único archivo en formato GenBank (`.gbk` / `.gb`).
- El archivo debe existir, no estar vacío y contener los marcadores estructurales `LOCUS`, `FEATURES`, `ORIGIN` y `//`.

## Salida
- Un reporte integral `.txt`
- Tres archivos `.tsv`, cada uno correspondiente al resultado de un análisis.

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

Con `bash reportero_genbank.sh INPUT/Cellvibrio_japonicus_Ueda107.gbk `:

```text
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
total 40K
drwxrwxr-x 2 vnpr101107 vnpr101107 4.0K Nov 27 00:24 INPUT
-rw-rw-r-- 1 vnpr101107 vnpr101107 3.7K Nov 27 23:33 README.md
-rwxr-xr-x 1 vnpr101107 vnpr101107  32K Nov 27 22:25 reportero_genbank.sh

Tamaño del archivo: 9.3M

Espacio disponible en disco:
Filesystem                         Size  Used Avail Use% Mounted on
/dev/disk/by-id/google-home-part1  4.8G  436M  4.1G  10% /home

================== PREPARACIÓN DEL ENTORNO ====================
ÉXITO: Directorio de resultados preparado.


============= ANÁLISIS 01: CARACTERIZACIÓN DE CDS =============
Total de CDS caracterizados: 3754
CDS con traducción proteica: 3754
CDS pseudogénicos: 0
CDS parciales: 0
CDS anotados como hipotéticos: 940
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/01_caracterizacion_CDS.tsv

============= ANÁLISIS 02: CANDIDATOS DE VIRULENCIA =============
Registros candidatos de virulencia: 44
Genes únicos asociados a virulencia: 44
  Cápsula: 4 registros; 4 genes únicos
  Patogenicidad: 1 registros; 1 genes únicos
  Adhesión: 21 registros; 21 genes únicos
  Biofilm: 2 registros; 2 genes únicos
  Toxinas: 10 registros; 10 genes únicos
  Sideróforos y captación de hierro: 6 registros; 6 genes únicos
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/02_candidatos_virulencia.tsv

============= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =============
Registros candidatos de resistencia: 17
Genes únicos asociados a resistencia: 17
  Biocidas y amonios cuaternarios: 1 registros; 1 genes únicos
  Macrólidos y lincosamidas: 1 registros; 1 genes únicos
  Multirresistencia y eflujo: 5 registros; 5 genes únicos
  Sulfonamidas: 1 registros; 1 genes únicos
  Betalactámicos: 9 registros; 9 genes únicos
Archivo TSV generado correctamente: resultados/Cellvibrio_japonicus_Ueda107/03_candidatos_resistencia.tsv
```

## Autores

- Vania Pasapera Rebaza · Clave de agente: u202510742
- Rodolfo Nuñez Romani · Clave de agente: u20251b289
