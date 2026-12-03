# Carga masiva de equipos PM

Aplicación RAP para preparar, validar y crear equipos PM en SAP S/4HANA 2023 on-premise. El repositorio debe instalarse con abapGit en el paquete raíz transportable `ZREPSOLPM`, configurado con language version **Standard ABAP**.

## Funcionalidad

- Staging editable de equipos con numeración interna SAP.
- Validación de nombre, categoría, centro y fecha de construcción.
- Acción `Process` para crear el equipo mediante `BAPI_EQUI_CREATE`.
- Instalación opcional en ubicación técnica.
- Estado y mensaje individual por registro; una fila procesada correctamente no puede reprocesarse.
- Plantilla de intercambio en `template/equipos_pm.csv`.

La tabla de staging no almacena credenciales ni llama al propio sistema por HTTP. La acción RAP marca las filas para procesar y `BAPI_EQUI_CREATE` se ejecuta mediante `with additional save` en la fase tardía `save_modified`; el framework realiza el commit al finalizar la petición.

## Instalación

1. Crea o selecciona el paquete transportable `ZREPSOLPM` con language version **Standard ABAP**.
2. En abapGit crea un repositorio online para `https://github.com/aancos/demorepsolpm.git` asociado a `ZREPSOLPM`.
3. Ejecuta `Pull`, asigna una orden Workbench y activa todos los objetos.
   Si existió un Pull previo con objetos inactivos, abre `ZBP_I_PMEQUIPLOAD` en ADT, ejecuta **Activate** y comprueba que la vista Problems no contenga errores antes de probar la aplicación.
4. Ejecuta ATC con la variante acordada para el sistema.
5. Crea en ADT el service binding **OData V4 - UI** `ZCARGAPM` para la service definition `ZUI_PM_EQUIPMENT`, actívalo y publícalo.
6. Prueba `EquipmentUploads` en Fiori Elements Preview.

## Aplicación SAPUI5 para BAS

El directorio `ui/` contiene una aplicación Fiori Elements OData V4 con una extensión de List Report. El botón **Importar CSV** lee el fichero en el navegador, valida su estructura y crea las filas de staging mediante un batch OData. No se persiste el fichero original.

Configuración incluida:

- Destino BAS: `S4D_Antonio`.
- Mandante: `100`.
- Repositorio UI5 ABAP: `ZPMEQUIPLOAD`.
- Paquete: `ZREPSOLPM`.
- Orden: `S4DK900499`.
- Binding esperado: `ZCARGAPM`, versión `0001`.

Antes de ejecutar la interfaz, comprueba en `ui/webapp/manifest.json` que la URI coincide exactamente con la URL mostrada por el service binding publicado. Si el binding tiene otro nombre o versión, actualiza solamente `sap.app/dataSources/mainService/uri`.

En el terminal de BAS:

```bash
cd ui
npm install
npm start
```

Para desplegarla en el repositorio UI5 de S/4HANA:

```bash
npm run deploy
```

El despliegue usa el destino `S4D_Antonio`; no almacena usuario ni contraseña. El fichero de ejemplo está en `template/equipos_pm.csv`.

Después de importar, selecciona las filas de staging y ejecuta **Crear equipo SAP**. La importación CSV no ejecuta automáticamente `BAPI_EQUI_CREATE`.

## Comprobaciones obligatorias en SAP

- Confirmar las categorías de equipo configuradas en el cliente.
- Confirmar que centros, secciones, centros de coste y ubicaciones técnicas existen.
- Probar `BAPI_EQUI_CREATE` con el usuario final y sus autorizaciones.
- Activar el service binding y verificar `$metadata`, creación, modificación y la acción `Process`.
- Revisar `/IWFND/ERROR_LOG` y `/IWBEP/ERROR_LOG` ante errores OData.
