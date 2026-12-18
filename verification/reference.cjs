const fs=require('fs');
const {DefaultRubyVM}=require('@ruby/wasm-wasi/dist/node');
(async()=>{
 const module=new WebAssembly.Module(fs.readFileSync(require.resolve('@ruby/3.3-wasm-wasi/dist/ruby+stdlib.wasm')));
 const {vm}=await DefaultRubyVM(module);
 const result=vm.eval(fs.readFileSync(0,'utf8')).toString();
 if(process.argv[2]==='--stdout')process.stdout.write(result);else fs.writeFileSync('verification/reference.json',result);
})().catch(e=>{console.error(e);process.exitCode=1});
