const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const {signAsync}=require('@electron/osx-sign');
async function main() {
  const app=process.argv[2];
  const work=fs.mkdtempSync(path.join(os.tmpdir(),'manual-sign-'));
  const plist=path.join(work,'entitlements.plist');
  const grants=['com.apple.security.cs.allow-jit','com.apple.security.cs.allow-unsigned-executable-memory','com.apple.security.device.audio-input','com.apple.security.network.client'];
  fs.writeFileSync(plist,'<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'+grants.map(key=>'<key>'+key+'</key><true/>').join('')+'</dict></plist>');
  try {
    await signAsync({
      app,platform:'darwin',type:'distribution',identity:'-',identityValidation:false,
      ignore:file=>file.endsWith('.kext')||file.startsWith(app+'/Contents/PlugIns/')||/\/node_modules\/(puppeteer\/\.local-chromium|playwright(-firefox)?\/\.local-browsers)\//.test(file),
      // An ad hoc app has no Apple Team ID for Hardened Runtime library validation.
      optionsForFile:()=>({hardenedRuntime:false,entitlements:plist}),
    });
  } finally { fs.rmSync(work,{recursive:true,force:true}); }
}
main().catch(error=>{console.error(error);process.exitCode=1;});
