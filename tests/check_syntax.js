// Lua 5.1 syntax check for the addon's Lua files.
// Usage: npm install luaparse && node tests/check_syntax.js
const fs = require("fs");
const path = require("path");
const luaparse = require("luaparse");

const root = path.resolve(__dirname, "..");
const files = ["Core.lua", "Locales.lua", "Breakpoints.lua"];
let ok = true;
for (const file of files) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  try {
    luaparse.parse(source, { luaVersion: "5.1", comments: false });
    console.log("OK   " + file);
  } catch (e) {
    ok = false;
    console.log("FAIL " + file + ": " + e.message);
  }
}
process.exit(ok ? 0 : 1);
