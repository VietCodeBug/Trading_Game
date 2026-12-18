const fs = require('node:fs');
const path = require('node:path');
const manifests = {};
for (const id of ['cutout','sheets']) {
  manifests[id] = JSON.parse(fs.readFileSync(path.join(__dirname, id+'_manifest.json'), 'utf8'));
}
fs.writeFileSync(path.join(__dirname, 'offline.js'), 'window.MARINA_DATA='+JSON.stringify(manifests)+';\n');
