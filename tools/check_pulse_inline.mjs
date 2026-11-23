import fs from 'fs'; import vm from 'vm';
const s=fs.readFileSync('pulse.html','utf8');
const re=/<script(?![^>]*src)[^>]*>([\s\S]*?)<\/script>/g;let m;
while ((m=re.exec(s))) if (m[1].trim().length>50) {
  try { new vm.Script(m[1]); }
  catch(e) {
    const ln = Number((e.stack.match(/evalmachine[^:]*:(\d+)/)||[])[1]);
    const lines=m[1].split('\n');
    console.log('FAIL at line', ln);
    for (let i=Math.max(0,ln-3); i<ln+2; i++) console.log(i+1, JSON.stringify(lines[i]?.slice(0,140)));
  }
}
console.log('done');
