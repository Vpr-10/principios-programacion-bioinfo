# SCRIPT I: `reportero_genbank.sh`

Script en Bash que realiza la caracterización génica y funcional de las regiones codificantes (CDS) de un archivo GenBank (`.gbk` o `.gb`). Además, identifica candidatos potencialmente asociados con virulencia y resistencia microbiana a partir de las anotaciones contenidas en el archivo.

## Requisitos

- Sistema operativo GNU/Linux.
- Bash 4.3 o superior.
- Utilidades de línea de comandos: `awk`, `cat`, `date`, `df`, `du`, `grep`, `ls`, `mkdir`, `rm`, `sed`, `tee` y `wc`.
- Un archivo GenBank (`.gbk` o `.gb`) que exista, no esté vacío y contenga los marcadores estructurales `LOCUS`, `FEATURES`, `ORIGIN` y `//`.

## Uso

```bash
bash reportero_genbank.sh <ruta/al/archivo.gbk>
```

Se admite un único archivo con extensión `.gbk` o `.gb`.

## Entrada

- Un único archivo en formato GenBank (`.gbk` / `.gb`).
- El archivo debe existir, no estar vacío y contener los marcadores estructurales `LOCUS`, `FEATURES`, `ORIGIN` y `//`.

## Salida

- `reporte_integral.txt`
- `02_candidatos_virulencia.tsv`
- `03_candidatos_resistencia.tsv`

## Estructura

```text
TF_13/
└── REPORTERO_GENBANK/
    ├── INPUT/
    │   └── Cellvibrio japonicus Ueda107.gbk
    ├── README.md
    ├── reportero_genbank.sh
    └── resultados/
        └── Cellvibrio japonicus Ueda107/
            ├── 02_candidatos_virulencia.tsv
            ├── 03_candidatos_resistencia.tsv
            └── reporte_integral.txt
```

*La estructura presentada corresponde a la organización utilizada durante el desarrollo del proyecto*

## Ejemplo de ejecución

Con `bash reportero_genbank.sh INPUT/Cellvibrio\ japonicus\ Ueda107.gbk` desde `~/TF_13/REPORTERO_GENBANK$`:

```text
                        REPORTERO GENBANK
                Caracterización génica y funcional

============ RECEPCIÓN Y VALIDACIÓN DEL INPUT ============
ÉXITO: Un único archivo .gbk / .gb
ÉXITO: El archivo existe.
ÉXITO: Formato .gbk / .gb
Archivo de entrada: Cellvibrio japonicus Ueda107.gbk
Muestra: Cellvibrio japonicus Ueda107

========== VALIDACIÓN DEL CONTENIDO GENBANK ==============
ÉXITO: Marcador LOCUS encontrado.
ÉXITO: Marcador FEATURES encontrado.
ÉXITO: Marcador ORIGIN encontrado.
ÉXITO: Marcador // encontrado.
ÉXITO: Se identificaron todos los marcadores estructurales.

=========== EVALUACIÓN DE RECURSOS DEL SISTEMA ===========
Directorio actual: /home/vnpr101107/TF_13/REPORTERO_GENBANK

Contenido del directorio:
total 24K
drwxrwxr-x 2 vnpr101107 vnpr101107 4.0K Nov 30 01:49 INPUT
-rw-rw-r-- 1 vnpr101107 vnpr101107    1 Dec  6 21:54 README.md
-rwxrwxr-x 1 vnpr101107 vnpr101107   14K Dec  6 21:53 reportero_genbank.sh

Tamaño del archivo: 9.3M

Espacio disponible en disco:
Filesystem                         Size  Used Avail Use% Mounted on
/dev/disk/by-id/google-home-part1  4.8G  448M  4.1G  10% /home

================ PREPARACIÓN DEL ENTORNO =================
ÉXITO: Se ha establecido el entorno de trabajo:

============ ANÁLISIS 01: RECUPERACIÓN DE CDS ============
ÉXITO: Se recuperaron las regiones CDS.
Total de CDS identificados: 3754
1. CDS con producto funcional: 2814 (75.0%)
2. CDS hipotéticos: 940 (25.0%)
3. CDS con número EC: 778 (20.7%)
4. CDS parciales: 0 (0.0%)
5. CDS pseudogénicos: 0 (0.0%)
ÉXITO: Se generó el resumen estadístico de cinco categorías.

========= ANÁLISIS 02: CANDIDATOS DE VIRULENCIA ==========
ÉXITO: Se completó el análisis de candidatos de virulencia.
Registros candidatos de virulencia: 39
Archivo TSV generado correctamente: resultados/Cellvibrio japonicus Ueda107/02_candidatos_virulencia.tsv

========= ANÁLISIS 03: CANDIDATOS DE RESISTENCIA =========
ÉXITO: Se completó el análisis de candidatos de resistencia.
Registros candidatos de resistencia: 10
Archivo TSV generado correctamente: resultados/Cellvibrio japonicus Ueda107/03_candidatos_resistencia.tsv
```

## Autores

- Vania Pasapera Rebaza · Clave de agente: u202510742
- Rodolfo Nuñez Romani · Clave de agente: u20251b289
