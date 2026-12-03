sap.ui.define([
  "sap/ui/core/mvc/ControllerExtension",
  "sap/ui/core/Fragment",
  "sap/ui/model/json/JSONModel",
  "sap/m/MessageBox",
  "sap/m/MessageToast"
], function (ControllerExtension, Fragment, JSONModel, MessageBox, MessageToast) {
  "use strict";

  const EXPECTED_HEADERS = [
    "ExternalID", "EquipmentName", "EquipmentCategory", "MaintenancePlant",
    "PlanningPlant", "PlantSection", "FunctionalLocation", "CostCenter",
    "Manufacturer", "ManufacturerModel", "ManufacturerSerialNumber",
    "ConstructionYear", "ConstructionMonth", "StartupDate"
  ];
  const REQUIRED_FIELDS = ["EquipmentName", "EquipmentCategory", "MaintenancePlant"];

  function parseSemicolonCsv(text) {
    const rows = [];
    let row = [];
    let value = "";
    let quoted = false;

    for (let index = 0; index < text.length; index += 1) {
      const character = text[index];
      const next = text[index + 1];

      if (character === '"' && quoted && next === '"') {
        value += '"';
        index += 1;
      } else if (character === '"') {
        quoted = !quoted;
      } else if (character === ";" && !quoted) {
        row.push(value.trim());
        value = "";
      } else if ((character === "\n" || character === "\r") && !quoted) {
        if (character === "\r" && next === "\n") {
          index += 1;
        }
        row.push(value.trim());
        if (row.some(function (cell) { return cell !== ""; })) {
          rows.push(row);
        }
        row = [];
        value = "";
      } else {
        value += character;
      }
    }

    row.push(value.trim());
    if (row.some(function (cell) { return cell !== ""; })) {
      rows.push(row);
    }
    return rows;
  }

  function normalizeDate(value) {
    if (!value) {
      return null;
    }
    if (/^\d{8}$/.test(value)) {
      return value.slice(0, 4) + "-" + value.slice(4, 6) + "-" + value.slice(6, 8);
    }
    if (/^\d{4}-\d{2}-\d{2}$/.test(value)) {
      return value;
    }
    return value;
  }

  function validateAndMap(csvRows) {
    const errors = [];
    const mappedRows = [];
    const externalIds = new Set();

    if (csvRows.length < 2) {
      return { rows: [], errors: ["El fichero no contiene registros"] };
    }

    const headers = csvRows[0].map(function (header, index) {
      return index === 0 ? header.replace(/^\uFEFF/, "") : header;
    });
    if (headers.length !== EXPECTED_HEADERS.length ||
        EXPECTED_HEADERS.some(function (header, index) { return headers[index] !== header; })) {
      return {
        rows: [],
        errors: ["La cabecera no coincide con la plantilla. Se esperan: " + EXPECTED_HEADERS.join(";")]
      };
    }

    csvRows.slice(1).forEach(function (values, rowIndex) {
      const line = rowIndex + 2;
      if (values.length !== EXPECTED_HEADERS.length) {
        errors.push("Línea " + line + ": contiene " + values.length + " columnas; se esperan " + EXPECTED_HEADERS.length);
        return;
      }

      const row = {};
      EXPECTED_HEADERS.forEach(function (header, index) {
        row[header] = values[index];
      });

      REQUIRED_FIELDS.forEach(function (field) {
        if (!row[field]) {
          errors.push("Línea " + line + ": " + field + " es obligatorio");
        }
      });
      if (row.ExternalID && externalIds.has(row.ExternalID)) {
        errors.push("Línea " + line + ": ExternalID duplicado " + row.ExternalID);
      }
      if (row.ExternalID) {
        externalIds.add(row.ExternalID);
      }
      if (row.ConstructionMonth && !/^(0[1-9]|1[0-2])$/.test(row.ConstructionMonth)) {
        errors.push("Línea " + line + ": ConstructionMonth debe estar entre 01 y 12");
      }
      if (row.ConstructionMonth && !row.ConstructionYear) {
        errors.push("Línea " + line + ": ConstructionYear es obligatorio cuando se informa el mes");
      }
      if (row.ConstructionYear && !/^\d{4}$/.test(row.ConstructionYear)) {
        errors.push("Línea " + line + ": ConstructionYear debe tener cuatro dígitos");
      }
      if (row.StartupDate && !/^\d{8}$|^\d{4}-\d{2}-\d{2}$/.test(row.StartupDate)) {
        errors.push("Línea " + line + ": StartupDate debe usar YYYYMMDD o YYYY-MM-DD");
      }

      row.StartupDate = normalizeDate(row.StartupDate);
      mappedRows.push(row);
    });
    return { rows: mappedRows, errors: errors };
  }

  return ControllerExtension.extend("zrepsol.pm.equipment.ext.controller.ListReportExt", {
    onImportCsv: function () {
      const view = this.base.getView();
      if (!view.getModel("csvImport")) {
        view.setModel(new JSONModel({
          rows: [], rowsCount: 0, errorsCount: 0, preview: "", message: "", messageType: "Information"
        }), "csvImport");
      }

      if (!this.importDialogPromise) {
        this.importDialogPromise = Fragment.load({
          id: view.getId(),
          name: "zrepsol.pm.equipment.ext.fragment.ImportCsv",
          controller: this
        }).then(function (dialog) {
          view.addDependent(dialog);
          return dialog;
        });
      }
      this.importDialogPromise.then(function (dialog) { dialog.open(); });
    },

    onCsvFileSelected: function (event) {
      const file = event.getParameter("files") && event.getParameter("files")[0];
      const state = this.base.getView().getModel("csvImport");
      if (!file) {
        state.setData({ rows: [], rowsCount: 0, errorsCount: 1, preview: "", message: "Selecciona un fichero CSV", messageType: "Error" });
        return;
      }
      if (!/\.csv$/i.test(file.name)) {
        state.setData({ rows: [], rowsCount: 0, errorsCount: 1, preview: "", message: "El fichero debe tener extensión .csv", messageType: "Error" });
        return;
      }

      const reader = new FileReader();
      reader.onload = function (loadEvent) {
        const result = validateAndMap(parseSemicolonCsv(loadEvent.target.result));
        const previewRows = result.rows.slice(0, 8).map(function (row) {
          return [row.ExternalID, row.EquipmentName, row.EquipmentCategory, row.MaintenancePlant, row.PlanningPlant].join(" | ");
        });
        state.setData({
          rows: result.rows,
          rowsCount: result.rows.length,
          errorsCount: result.errors.length,
          preview: previewRows.join("\n") + (result.rows.length > 8 ? "\n…" : ""),
          message: result.errors.length ? result.errors.join("\n") : result.rows.length + " registros válidos preparados para importar",
          messageType: result.errors.length ? "Error" : "Success"
        });
      };
      reader.onerror = function () {
        state.setData({ rows: [], rowsCount: 0, errorsCount: 1, preview: "", message: "No se pudo leer el fichero", messageType: "Error" });
      };
      reader.readAsText(file, "UTF-8");
    },

    onConfirmCsvImport: async function () {
      const view = this.base.getView();
      const state = view.getModel("csvImport");
      const rows = state.getProperty("/rows") || [];
      if (!rows.length || state.getProperty("/errorsCount")) {
        MessageBox.error("Corrige los errores del CSV antes de importar");
        return;
      }

      const model = view.getModel();
      const listBinding = model.bindList("/EquipmentUploads", null, null, null, { $$updateGroupId: "csvImport" });
      const contexts = rows.map(function (row) { return listBinding.create(row); });
      try {
        await model.submitBatch("csvImport");
        const results = await Promise.allSettled(contexts.map(function (context) { return context.created(); }));
        const failures = results.filter(function (result) { return result.status === "rejected"; });
        if (failures.length) {
          MessageBox.error((rows.length - failures.length) + " filas creadas y " + failures.length + " filas con error. Revisa los mensajes del servicio.");
          return;
        }
        const dialog = await this.importDialogPromise;
        dialog.close();
        state.setData({ rows: [], rowsCount: 0, errorsCount: 0, preview: "", message: "", messageType: "Information" });
        await this.base.getExtensionAPI().refresh();
        MessageToast.show(rows.length + " equipos cargados en staging");
      } catch (error) {
        MessageBox.error("No se pudo crear el staging: " + (error.message || error));
      }
    },

    onCancelCsvImport: async function () {
      const dialog = await this.importDialogPromise;
      dialog.close();
    }
  });
});
