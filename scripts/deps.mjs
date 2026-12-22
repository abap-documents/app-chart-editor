import fs from "node:fs";
import {execFileSync} from "node:child_process";
const pins = JSON.parse(fs.readFileSync(".github/upstream.json", "utf8"));
const run = (cmd, args, cwd = ".") => execFileSync(cmd, args, {cwd, stdio: "inherit"});
const unit = process.argv.includes("--unit");
const classes = ".deps/classes";
if (unit) {
  fs.rmSync(classes, {recursive:true, force:true});
  fs.mkdirSync(classes, {recursive:true});
}
for (const [name, {url, commit}] of Object.entries(pins)) {
  const dir = ".deps/" + name;
  if (!fs.existsSync(dir + "/.git")) {
    fs.mkdirSync(dir, {recursive:true});
    run("git", ["init","-q"],dir);
  }
  if (!fs.existsSync(dir+"/src") || execFileSync("git", ["rev-parse","HEAD"],{cwd:dir,encoding:"utf8"}).trim() !== commit) {
    run("git", ["fetch","--depth=1",url,commit],dir);
    run("git", ["checkout","--detach","FETCH_HEAD"],dir);
  }
  if (!unit || name === "sap" || name === "abap2UI5") continue;
  const src = dir + (name === "ui-toolkit" ? "/src/00" : "/src");
  for (const file of fs.readdirSync(src, {recursive:true})) {
    const base = file.split("/").pop();
    if (!/^z.*\.(abap|xml)$/.test(base) || base.endsWith(".testclasses.abap")) continue;
    if (/^z2ui5_cl_utk_util_(ai|db|http|xlsx)\.|^z2ui5_utk4/.test(base)) continue;
    const data = fs.readFileSync(src+"/"+file,"utf8");
    fs.writeFileSync(classes+"/"+base, data.replace(/^[ \t]*<WITH_UNIT_TESTS>X<\/WITH_UNIT_TESTS>\r?\n/m,""));
  }
}
if (unit) {
  const home = ".deps/abap2UI5";
  if (!fs.existsSync(home+"/node/output/init.mjs")) {
    run("npm", ["ci","--no-audit","--no-fund"],home);
    run("npm", ["run","downport"],home);
    run("npm", ["run","auto_transpile"],home);
  }
  run("npx", ["--yes","-p","@abap2ui5/mcp-server@1.6.1","abap2ui5-unit","src",classes,"--home",home]);
}
