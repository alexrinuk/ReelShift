const assert=require('node:assert/strict');
require('../H3-Director/director-engine.js');
require('../H3-Director/director-help-data.js');
const E=globalThis.ReelShiftDirectorEngine,H=globalThis.ReelShiftDirectorHelp;
let count=0;
function verify(key,values){
  for(const value of values){
    const item=H.get(key,value);
    assert.ok(item,key+': missing '+value);
    assert.ok(item.meaning.length>25,key+' '+value+' meaning');
    assert.ok(item.sample.length>15,key+' '+value+' example');
    count++;
  }
}
verify('role',['',...E.roles]);
verify('move',Object.keys(E.moveLabels));
verify('speed',Object.keys(E.speedLabels));
verify('elevation',Object.keys(E.elevationLabels));
verify('rotation',Object.keys(E.rotationLabels));
verify('preset',['','static','fpv','three','two']);
verify('ref-beat',['','arbitrary-beat-id']);
verify('fps',['16','24','25','30','60']);
verify('format',['text','full']);
verify('outcome',['Not evaluated','Successful','Needs work']);
for(const i of E.issueLabels)verify('issue:'+i,['']);
for(const p of ['Identity and facial features','Wardrobe and accessories','Body proportions and anatomy','Environment geometry and layout','Natural lighting and color','Existing objects and their appearance'])verify('preserve:'+p,['']);
for(const field of ['style','lockCamera','lockLens','lockHeight','lockHorizon','preservation','sound'])verify('global:'+field,['']);
for(const field of ['detail','keep'])verify('ref:'+field,['']);
for(const field of ['seconds','path','action'])verify('beat:'+field,['']);
verify('notes',['']);
assert.match(H.get('move','forward').sample,/physically forward/);
assert.match(H.get('move','zoomIn').meaning,/Disable the fixed-focal-length/);
assert.match(H.get('rotation','bankLeft').meaning,/level-horizon/);
assert.match(H.get('elevation','level').sample,/without ascending or descending/);
assert.match(H.get('role','Final frame').sample,/<Picture 3>/);
assert.match(H.get('fps','25').sample,/75 frames/);
assert.equal(H.get('move','bad-option'),null);
console.log('Help examples verified for '+count+' selectable choices and fields.');
