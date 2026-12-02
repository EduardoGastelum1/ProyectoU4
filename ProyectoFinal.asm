INCLUDE Irvine32.inc

TAM_SITIO           EQU 64
TAM_LINEA           EQU 128
TAM_FILA_CSV        EQU 256
TAM_BUFFER_CSV      EQU 8192
INTERVALO_DEFECTO   EQU 2000
PAUSA_SONDEO_MS     EQU 300
PAUSA_ESTADO_MS     EQU 1000

FILA_TITULO         EQU 2
FILA_ESTADO         EQU 5
FILA_LECTURA        EQU 7
COL_BASE            EQU 4
ANCHO_LIMPIEZA      EQU 100

ACCESO_LECTURA      EQU 80000000h
ACCESO_ESCRITURA    EQU 40000000h
COMPARTIR_LECTURA   EQU 1
ABRIR_EXISTENTE     EQU 3
CREAR_SIEMPRE       EQU 2
ATRIBUTO_NORMAL     EQU 80h
MANEJADOR_INVALIDO  EQU -1

CLR_ESPERA          EQU lightGray + (black * 16)
CLR_DETECTADA       EQU lightCyan + (black * 16)
CLR_LEYENDO         EQU white + (blue * 16)
CLR_LECTURA         EQU lightGreen + (black * 16)
CLR_FINAL           EQU lightGreen + (black * 16)
CLR_ERROR           EQU lightRed + (black * 16)
CLR_ENCABEZADO      EQU white + (black * 16)
CLR_SUBTITULO       EQU gray + (black * 16)

; Prototipos de funciones de Windows (Kernel32)
GetLogicalDrives PROTO
CloseHandle PROTO,
    hObject:DWORD
GetPrivateProfileStringA PROTO,
    lpAppName:PTR BYTE,
    lpKeyName:PTR BYTE,
    lpDefault:PTR BYTE,
    lpReturnedString:PTR BYTE,
    nSize:DWORD,
    lpFileName:PTR BYTE
GetPrivateProfileIntA PROTO,
    lpAppName:PTR BYTE,
    lpKeyName:PTR BYTE,
    nDefault:DWORD,
    lpFileName:PTR BYTE
Sleep PROTO,
    dwMilliseconds:DWORD

.data
    txtTitulo           BYTE "=== ESTACION DE MONITOREO (SIMULADO CON USB) ===", 0
    txtSubtitulo        BYTE " Lenguajes de Interfaz 10:00-11:00 ", 0
    msgEsperando        BYTE "Esperando memoria USB...", 0
    msgDetectada        BYTE "USB detectada: ", 0
    msgLeyendo          BYTE "Leyendo archivo...", 0
    msgLectura1         BYTE "Lectura ", 0
    msgLectura2         BYTE ": ", 0
    msgLectura3         BYTE " C", 0
    msgTerminado        BYTE "Proceso terminado. Puede retirar la USB.", 0
    msgErrLecturas      BYTE "Error al abrir lecturas.csv", 0
    msgErrEscritura     BYTE "Error al escribir resultados.csv", 0
    msgErrCrearSalida   BYTE "Error al crear resultados.csv", 0

    secSensor           BYTE "sensor", 0
    claveSitio          BYTE "SITIO", 0
    claveIntervalo      BYTE "INTERVALO_MS", 0
    sitioPorDefecto     BYTE "SIN_SITIO", 0

    rutaIni             BYTE "X:\sensor.ini", 0
    rutaLecturas        BYTE "X:\lecturas.csv", 0
    rutaResultados      BYTE "X:\resultados.csv", 0
    encabezadoSalida    BYTE "sitio,numero,temperatura_c", 13, 10, 0

    mascaraInicial      DWORD 0
    mascaraActual       DWORD 0
    bitUnidadActiva     DWORD 0
    letraUnidad         BYTE 0
    sitioActual         BYTE TAM_SITIO DUP(0)
    intervaloMs         DWORD INTERVALO_DEFECTO
    numeroLectura       DWORD 0

    manejadorEntrada    DWORD MANEJADOR_INVALIDO
    manejadorSalida     DWORD MANEJADOR_INVALIDO
    bytesLeidos         DWORD 0
    bytesEscritos       DWORD 0
    datosCSV            BYTE TAM_BUFFER_CSV DUP(0)
    lineaTemp           BYTE TAM_LINEA DUP(0)
    filaSalidaCSV       BYTE TAM_FILA_CSV DUP(0)

.code
main PROC
    call MostrarEncabezado
    INVOKE GetLogicalDrives
    mov mascaraInicial, eax

ciclo_principal:
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_ESPERA
    mov esi, OFFSET msgEsperando
    call ImprimirEnPosicion

    mov dh, FILA_LECTURA
    mov dl, COL_BASE
    call LimpiarLinea

    call EsperarInsercionUSB

    call LeerPerfilSensor
    cmp eax, 0
    je unidad_sin_perfil

    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    call LimpiarLinea
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    call Gotoxy
    mov eax, CLR_DETECTADA
    call SetTextColor
    mov edx, OFFSET msgDetectada
    call WriteString
    mov edx, OFFSET sitioActual
    call WriteString

    INVOKE Sleep, PAUSA_ESTADO_MS

    call ProcesarSesionUSB

    mov eax, bitUnidadActiva
    or mascaraInicial, eax

    call EsperarRetiroUSB
    jmp ciclo_principal

unidad_sin_perfil:
    mov eax, bitUnidadActiva
    or mascaraInicial, eax
    call EsperarRetiroUSB
    jmp ciclo_principal

    exit
main ENDP

MostrarEncabezado PROC
    pushad
    call Clrscr

    mov dh, FILA_TITULO
    mov dl, COL_BASE
    mov eax, CLR_ENCABEZADO
    mov esi, OFFSET txtTitulo
    call ImprimirEnPosicion

    mov dh, FILA_TITULO + 1
    mov dl, COL_BASE
    mov eax, CLR_SUBTITULO
    mov esi, OFFSET txtSubtitulo
    call ImprimirEnPosicion
    popad
    ret
MostrarEncabezado ENDP

LimpiarLinea PROC
    pushad
    call Gotoxy
    mov eax, CLR_ESPERA
    call SetTextColor
    mov ecx, ANCHO_LIMPIEZA
    mov al, ' '
ciclo_espacios:
    call WriteChar
    loop ciclo_espacios
    popad
    ret
LimpiarLinea ENDP

ImprimirEnPosicion PROC
    push ebx
    push edi
    mov ebx, eax
    mov edi, esi

    call LimpiarLinea
    call Gotoxy
    mov eax, ebx
    call SetTextColor
    mov edx, edi
    call WriteString

    pop edi
    pop ebx
    ret
ImprimirEnPosicion ENDP

MostrarLecturaActual PROC
    pushad
    mov dh, FILA_LECTURA
    mov dl, COL_BASE
    call LimpiarLinea

    mov dh, FILA_LECTURA
    mov dl, COL_BASE
    call Gotoxy
    mov eax, CLR_LECTURA
    call SetTextColor

    mov edx, OFFSET msgLectura1
    call WriteString
    mov eax, numeroLectura
    call WriteDec
    mov edx, OFFSET msgLectura2
    call WriteString
    mov edx, OFFSET lineaTemp
    call WriteString
    mov edx, OFFSET msgLectura3
    call WriteString

    popad
    ret
MostrarLecturaActual ENDP

EsperarInsercionUSB PROC
    push eax
    push ebx
    push ecx
    push edx

sondear_conexion:
    INVOKE Sleep, PAUSA_SONDEO_MS
    INVOKE GetLogicalDrives
    mov mascaraActual, eax

    mov ebx, mascaraInicial
    and ebx, eax
    mov mascaraInicial, ebx

    mov eax, mascaraActual
    xor eax, mascaraInicial
    and eax, mascaraActual
    jz sondear_conexion

    mov ecx, 2
buscar_bit:
    cmp ecx, 26
    jge sondear_conexion

    mov edx, 1
    shl edx, cl
    test eax, edx
    jnz bit_hallado

    inc ecx
    jmp buscar_bit

bit_hallado:
    mov bitUnidadActiva, edx
    mov eax, ecx
    add al, 'A'
    mov letraUnidad, al

    mov rutaIni[0], al
    mov rutaLecturas[0], al
    mov rutaResultados[0], al

    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
EsperarInsercionUSB ENDP

EsperarRetiroUSB PROC
    push eax
sondear_desconexion:
    INVOKE Sleep, PAUSA_SONDEO_MS
    INVOKE GetLogicalDrives
    test eax, bitUnidadActiva
    jnz sondear_desconexion

    mov eax, bitUnidadActiva
    not eax
    and mascaraInicial, eax
    pop eax
    ret
EsperarRetiroUSB ENDP

LeerPerfilSensor PROC
    push ebx
    push ecx
    push edx

    INVOKE CreateFileA, ADDR rutaIni, ACCESO_LECTURA, COMPARTIR_LECTURA, 0, \
                        ABRIR_EXISTENTE, ATRIBUTO_NORMAL, 0
    cmp eax, MANEJADOR_INVALIDO
    je sin_perfil

    INVOKE CloseHandle, eax

    INVOKE GetPrivateProfileStringA, ADDR secSensor, ADDR claveSitio, \
                                     ADDR sitioPorDefecto, ADDR sitioActual, \
                                     TAM_SITIO, ADDR rutaIni
    INVOKE GetPrivateProfileIntA, ADDR secSensor, ADDR claveIntervalo, \
                                  INTERVALO_DEFECTO, ADDR rutaIni
    mov intervaloMs, eax

    mov eax, 1
    pop edx
    pop ecx
    pop ebx
    ret

sin_perfil:
    xor eax, eax
    pop edx
    pop ecx
    pop ebx
    ret
LeerPerfilSensor ENDP

ProcesarSesionUSB PROC
    pushad

    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_LEYENDO
    mov esi, OFFSET msgLeyendo
    call ImprimirEnPosicion
    INVOKE Sleep, PAUSA_ESTADO_MS

    INVOKE CreateFileA, ADDR rutaLecturas, ACCESO_LECTURA, COMPARTIR_LECTURA, 0, \
                        ABRIR_EXISTENTE, ATRIBUTO_NORMAL, 0
    cmp eax, MANEJADOR_INVALIDO
    je err_abrir_csv
    mov manejadorEntrada, eax

    mov bytesLeidos, 0
    INVOKE ReadFile, manejadorEntrada, ADDR datosCSV, TAM_BUFFER_CSV - 1, \
                     ADDR bytesLeidos, 0
    push eax
    INVOKE CloseHandle, manejadorEntrada
    mov manejadorEntrada, MANEJADOR_INVALIDO
    pop eax

    test eax, eax
    jz err_abrir_csv
    cmp bytesLeidos, 0
    je err_abrir_csv

    mov esi, bytesLeidos
    mov datosCSV[esi], 0

    mov edx, OFFSET rutaResultados
    call CreateOutputFile
    cmp eax, MANEJADOR_INVALIDO
    je err_crear_salida
    mov manejadorSalida, eax

    mov edx, OFFSET encabezadoSalida
    call StrLength
    mov ecx, eax
    mov bytesEscritos, ecx
    mov eax, manejadorSalida
    mov edx, OFFSET encabezadoSalida
    call WriteToFile
    cmp eax, 0
    je err_escribir_csv

    mov esi, OFFSET datosCSV
    mov numeroLectura, 0

saltar_encabezado:
    mov al, [esi]
    cmp al, 0
    je sesion_completada
    inc esi
    cmp al, 10
    jne saltar_encabezado

ciclo_filas:
    mov al, [esi]
    cmp al, 0
    je sesion_completada

    mov edi, OFFSET lineaTemp
leer_linea:
    mov al, [esi]
    cmp al, 0
    je fin_linea
    inc esi
    cmp al, 13
    je leer_linea
    cmp al, 10
    je fin_linea
    cmp al, 32
    je leer_linea
    mov [edi], al
    inc edi
    jmp leer_linea

fin_linea:
    mov BYTE PTR [edi], 0
    cmp lineaTemp[0], 0
    je ciclo_filas

    inc numeroLectura
    call MostrarLecturaActual
    call ConstruirFilaSalida

    mov edx, OFFSET filaSalidaCSV
    call StrLength
    mov ecx, eax
    mov bytesEscritos, ecx
    mov eax, manejadorSalida
    mov edx, OFFSET filaSalidaCSV
    call WriteToFile
    cmp eax, 0
    je err_escribir_csv

    INVOKE Sleep, intervaloMs
    jmp ciclo_filas

sesion_completada:
    cmp manejadorSalida, MANEJADOR_INVALIDO
    je mostrar_fin
    INVOKE CloseHandle, manejadorSalida
    mov manejadorSalida, MANEJADOR_INVALIDO

mostrar_fin:
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_FINAL
    mov esi, OFFSET msgTerminado
    call ImprimirEnPosicion
    popad
    ret

err_abrir_csv:
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_ERROR
    mov esi, OFFSET msgErrLecturas
    call ImprimirEnPosicion
    popad
    ret

err_crear_salida:
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_ERROR
    mov esi, OFFSET msgErrCrearSalida
    call ImprimirEnPosicion
    popad
    ret

err_escribir_csv:
    cmp manejadorSalida, MANEJADOR_INVALIDO
    je mostrar_err_esc
    INVOKE CloseHandle, manejadorSalida
    mov manejadorSalida, MANEJADOR_INVALIDO

mostrar_err_esc:
    mov dh, FILA_ESTADO
    mov dl, COL_BASE
    mov eax, CLR_ERROR
    mov esi, OFFSET msgErrEscritura
    call ImprimirEnPosicion
    popad
    ret
ProcesarSesionUSB ENDP

ConstruirFilaSalida PROC
    pushad
    mov edi, OFFSET filaSalidaCSV

    mov esi, OFFSET sitioActual
cop_sitio:
    mov al, [esi]
    cmp al, 0
    je fin_sitio
    mov [edi], al
    inc esi
    inc edi
    jmp cop_sitio
fin_sitio:
    mov BYTE PTR [edi], ','
    inc edi

    mov eax, numeroLectura
    mov ebx, 10
    xor ecx, ecx
apilar_dig:
    xor edx, edx
    div ebx
    add dl, '0'
    push edx
    inc ecx
    test eax, eax
    jnz apilar_dig

sacar_dig:
    pop edx
    mov [edi], dl
    inc edi
    loop sacar_dig

    mov BYTE PTR [edi], ','
    inc edi

    mov esi, OFFSET lineaTemp
cop_temp:
    mov al, [esi]
    cmp al, 0
    je fin_temp
    mov [edi], al
    inc esi
    inc edi
    jmp cop_temp
fin_temp:
    mov BYTE PTR [edi], 13
    inc edi
    mov BYTE PTR [edi], 10
    inc edi
    mov BYTE PTR [edi], 0

    popad
    ret
ConstruirFilaSalida ENDP

END main