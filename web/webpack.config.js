// The configuration the document apps share; here is only what this app adds.
module.exports = require("@abap-documents/tools/tools/app/webpack.cjs")(__dirname, {
  copy: [
    { from: "./tools", to: "./" },
    { from: "./node_modules/fflate/umd/index.js", to: "fflate.js" },
    { from: "./node_modules/fflate/LICENSE", to: "fflate-license.txt" },
  ],
});
