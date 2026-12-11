import assert from 'node:assert/strict';
import {test} from 'node:test';
import {readFile} from 'node:fs/promises';
import worker from './dist/server/index.js';

const origin = 'https://staging.example.org';
const db = {prepare:()=>({bind:()=>({})}), batch:async()=>[{}, {meta:{changes:1}}]};
const env = {DB:db, LOCAL_AUTH_PEPPER:'test-only', DEEPSEEK_API_KEY:'test-only'};
async function request(path, body, config=env) {
  return worker.fetch(new Request(origin + path, body && {
    method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify(body)
  }), config);
}
function mockProvider(t, reply) {
  return t.mock.method(globalThis, 'fetch', async (url, init) => {
    assert.equal(url,'https://api.deepseek.com/chat/completions');
    const payload = JSON.parse(init.body);
    const data = JSON.parse(payload.messages[1].content);
    return Response.json({choices:[{finish_reason:'stop', message:{content:JSON.stringify(reply(data))}}]});
  });
}
const direct = '/api/food-search/direct';
const question = '有没有清淡一点的？';

test('the experimental UI and the original chat open on the compiled worker', async () => {
  const page = await request('/direct');
  assert.equal(page.status, 200);
  const html = await page.text();
  assert.ok(html.includes("const endpoint = '/api/food-search/direct'"));
  assert.ok(html.includes(question));
  assert.ok(html.includes('href="/#ai"'));
  assert.equal((await request('/')).status, 200);
});

test('a soft taste request sends every source row and nested menu to one model call in source order', async t => {
  const sources = {};
  for (const [group,file] of Object.entries({catalog:'catalog', places:'places', raffles:'raffles', verified:'verified-food'})) {
    sources[group] = JSON.parse(await readFile('v2/data/'+file+'.json','utf8')).map(row=>row.id);
  }
  let chosen;
  const history = [{role:'user',content:'在望江找早餐'}];
  const provider = mockProvider(t, data => {
    for (const [group,ids] of Object.entries(sources)) assert.deepEqual(data.records[group].map(row=>row.id), ids);
    assert.ok(data.records.places.some(row=>row.menuRecords.length));
    assert.deepEqual(data.history, history);
    assert.equal(data.question, question);
    const dish = data.records.catalog.find(row=>row.name==='白馒头');
    const mall = data.records.raffles.at(-1);
    chosen = [mall.id, dish.id];
    return {picks:[{group:'raffles',id:mall.id,reason:'顺序验证'}, {group:'catalog',id:dish.id,reason:'从菜名看是较简单的蒸点。'}]};
  });
  const response = await request(direct,{prompt:question,history});
  assert.equal(response.status,200);
  const result = await response.json();
  assert.deepEqual(result.items.map(item=>item.id),chosen);
  assert.equal(result.items[1].price,0.2);
  assert.ok(result.answer.includes('从菜名看'));
  assert.equal(result.sources[1].url,origin+'/evidence/menu?id='+chosen[1]);
  assert.equal(result.engineVersion,'direct-catalog-v1');
  assert.equal(provider.mock.callCount(),1);
});

test('unrecognized ids cause a provider error and unknown dishes cannot leak into results', async t => {
  mockProvider(t,()=>({picks:[{group:'verified',id:'imaginary',reason:'虚构'}]}));
  assert.equal((await request(direct,{prompt:question})).status,502);
});

test('a real nested menu can be selected and a duplicate is shown once', async t => {
  let selectedName;
  mockProvider(t,data=>{
    const row=data.records.verified.find(item=>item.dishes?.length);
    selectedName=row.dishes[0].name;
    const pick={group:'verified',id:row.id,dishIndex:0,reason:'资料里收录了这道菜。'};
    return {picks:[pick,pick]};
  });
  const result=await (await request(direct,{prompt:'推荐一道菜'})).json();
  assert.equal(result.items.length,1);
  assert.equal(result.items[0].name,selectedName);
  assert.equal(result.items[0].type,'dish');
});

test('clarification, absent key and the original recommendation path retain distinct behavior', async t => {
  const provider=mockProvider(t,data=>data.records ? {picks:[],reply:'你想找哪家食堂？'} : {mode:'welcome'});
  const clarification=await (await request(direct,{prompt:'那家呢？'})).json();
  assert.equal(clarification.total,0);
  assert.equal(clarification.answer,'你想找哪家食堂？');
  assert.equal((await request(direct,{prompt:question},{...env,DEEPSEEK_API_KEY:''})).status,503);
  const original=await (await request('/api/food-search',{prompt:'你好'})).json();
  assert.equal(original.provider,'deepseek');
  assert.notEqual(original.engineVersion,'direct-catalog-v1');
  assert.equal(provider.mock.callCount(),2);
});
