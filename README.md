# Carga masiva de equipos PM

Aplicación RAP para preparar, validar y crear equipos PM en SAP S/4HANA 2023 on-premise. El repositorio debe instalarse con abapGit en el paquete raíz transportable `ZREPSOLPM`, configurado con language version **Standard ABAP**.

## Funcionalidad

- Staging editable de equipos con numeración interna SAP.
- Validación de nombre, categoría, centro y fecha de construcción.
- Acción `Process` para crear el equipo mediante `BAPI_EQUI_CREATE`.
- Instalación opcional en ubicación técnica.
- Estado y mensaje individual por registro; una fila procesada correctamente no puede reprocesarse.
- Plantilla de intercambio en `template/equipos_pm.csv`.

La tabla de staging no almacena credenciales ni llama al propio sistema por HTTP. La BAPI se ejecuta en la misma LUW de la acción RAP y el framework realiza el commit al finalizar correctamente la petición.

## Instalación

1. Crea o selecciona el paquete transportable `ZREPSOLPM` con language version **Standard ABAP**.
2. En abapGit crea un repositorio online para `https://github.com/aancos/demorepsolpm.git` asociado a `ZREPSOLPM`.
3. Ejecuta `Pull`, asigna una orden Workbench y activa todos los objetos.
4. Ejecuta ATC con la variante acordada para el sistema.
5. Crea en ADT un service binding **OData V4 - UI** para `ZUI_PM_EQUIPMENT`, actívalo y publícalo.
6. Prueba `EquipmentUploads` en Fiori Elements Preview.

## Carga de datos

La entidad expone altas múltiples de staging y la acción de creación por selección. La plantilla CSV fija el contrato de integración para una extensión de interfaz o una carga OData. Fiori Elements estándar no incorpora un selector/importador CSV; para una experiencia de fichero en Launchpad será necesaria una pequeña extensión SAPUI5 que convierta el CSV en operaciones `POST` sobre `EquipmentUploads`.

## Comprobaciones obligatorias en SAP

- Confirmar las categorías de equipo configuradas en el cliente.
- Confirmar que centros, secciones, centros de coste y ubicaciones técnicas existen.
- Probar `BAPI_EQUI_CREATE` con el usuario final y sus autorizaciones.
- Activar el service binding y verificar `$metadata`, creación, modificación y la acción `Process`.
- Revisar `/IWFND/ERROR_LOG` y `/IWBEP/ERROR_LOG` ante errores OData.
