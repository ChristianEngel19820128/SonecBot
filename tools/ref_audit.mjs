#!/usr/bin/env node
// REF0: read-only static inventory of the active AGK include graph.
// Usage: node tools/ref_audit.mjs [entry.agc] [--json]
// No compiler or mutation analysis. Review aliases, writes and call sites before changing REF.
import {readFileSync} from 'node:fs';
import {dirname,relative,resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const args=process.argv.slice(2);
const entry=resolve(args.find(a=>!a.startsWith('--'))||resolve(root,'source/sonec/main.agc'));
const files=new Map();
const visited=new Set();
function visit(path) {
  path=resolve(path);
  if(visited.has(path))return;
  visited.add(path);
  const source=readFileSync(path,'utf8');
  files.set(relative(root,path).replaceAll('\\','/'),source);
  // Ignore commented directives. AGK include paths are relative to the declaring file.
  const clean=source.replace(/"(?:[^"\r\n]|"")*"|\/\*[\s\S]*?\*\/|\/\/[^\r\n]*|^[ \t]*rem(?:[ \t][^\r\n]*)?$/gmi, token=>token.startsWith('"')?token:token.replace(/[^\r\n]/g,' '));
  for(const m of clean.matchAll(/^\s*#(?:include|insert)[ \t]+"([^"]+)"/gmi))visit(resolve(dirname(path),m[1]));
}
function scanSources(files) {
  const clean = new Map();
  for (const [file, source] of files) {
    // Preserve newlines and string literals while ignoring line/block comments.
    const stripped = source.replace(/"(?:[^"\r\n]|"")*"|\/\*[\s\S]*?\*\/|\/\/[^\r\n]*|^[ \t]*rem(?:[ \t][^\r\n]*)?$/gmi, token => token.startsWith('"') ? token : token.replace(/[^\r\n]/g, ' '));
    clean.set(file, stripped);
  }
  const types = new Set();
  for (const source of clean.values()) {
    for (const m of source.matchAll(/^\s*type[ \t]+([a-z_]\w*)\b/gmi)) types.add(m[1].toLowerCase());
  }
  const rows = [], issues = [];
  let functions = 0, referenceParameters = 0, valueParameters = 0, arrayParameters = 0;
  for (const [file, source] of clean) {
    const lines = source.split(/\r?\n/);
    for (let i=0; i<lines.length; i++) {
      if (!/^\s*function\b/i.test(lines[i])) continue;
      functions++;
      const m = lines[i].match(/^\s*function[ \t]+([a-z_]\w*)[ \t]*\(([^)]*)\)[ \t]*$/i);
      if (!m) { issues.push({file,line:i+1,reason:'Unparsed function declaration',text:lines[i]}); continue; }
      // Split only top-level commas (multi-dimensional array bounds may contain commas).
      const args = []; let start=0, depth=0;
      for(let j=0;j<m[2].length;j++) {
        const c=m[2][j];
        if(c==='[')depth++;
        if(c===']')depth--;
        if(c===','&&depth===0){args.push(m[2].slice(start,j));start=j+1;}
      }
      args.push(m[2].slice(start));
      for(const raw of args) {
        const parameter=raw.trim(); if(!parameter)continue;
        const parsed=parameter.match(/^([a-z_]\w*[$#]?)(?:[ \t]+(ref))?(?:[ \t]+as[ \t]+([a-z_]\w*))?([ \t]*(?:\[[^\]]*\][ \t]*)*)$/i);
        if(!parsed){issues.push({file,line:i+1,reason:'Unparsed parameter',text:parameter});continue;}
        const type=(parsed[3]||'').toLowerCase();
        const array=parsed[4].includes('[');
        if(type&&!types.has(type)&&!['integer','float','string'].includes(type)){
          issues.push({file,line:i+1,reason:'Unknown type',text:parameter});continue;
        }
        if(!array&&!types.has(type))continue;
        const ref=Boolean(parsed[2]);
        if(array)arrayParameters++;
        if(ref)referenceParameters++; else valueParameters++;
        rows.push({file,line:i+1,function:m[1],parameter:parsed[1],type:parsed[3]||'implicit',array,ref});
      }
    }
  }
  return {files:files.size,functions,types:types.size,referenceParameters,valueParameters,arrayParameters,issues,rows};
}
visit(entry);
const report=scanSources(files);
if(args.includes('--json'))console.log(JSON.stringify(report,null,2));
else {
  console.log('AGK REF inventory: '+report.files+' files, '+report.functions+' functions, '+report.types+' declared types');
  console.log('REF parameters: '+report.referenceParameters+' | by value: '+report.valueParameters+' | arrays (both): '+report.arrayParameters);
  for(const r of report.rows.filter(r=>!r.ref))console.log(r.file+':'+r.line+' '+r.function+'('+r.parameter+' as '+r.type+(r.array?'[]':'')+')');
  for(const issue of report.issues)console.error(issue.file+':'+issue.line+' '+issue.reason+': '+issue.text);
}
if(report.issues.length)process.exitCode=2;
